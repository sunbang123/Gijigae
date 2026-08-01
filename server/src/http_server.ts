import { randomUUID } from "node:crypto";
import {
  createServer,
  type IncomingMessage,
  type Server,
  type ServerResponse,
} from "node:http";

import type { AdminStretchDraftService } from "./admin_service.js";
import { adminStretchDraftRequestSchema } from "./admin_types.js";
import { BearerAuthenticator } from "./auth.js";
import { ApiError, GatewayError, mapGatewayError } from "./errors.js";
import type { SafeLogger } from "./logger.js";
import { FixedWindowRateLimiter } from "./rate_limiter.js";
import type { RoutineGenerationService } from "./service.js";
import { routineRequestSchema } from "./types.js";

type ServerDependencies = {
  service: RoutineGenerationService;
  authenticator: BearerAuthenticator;
  limiter: FixedWindowRateLimiter;
  adminDraftService: AdminStretchDraftService;
  adminAuthenticator: BearerAuthenticator;
  adminLimiter: FixedWindowRateLimiter;
  logger: SafeLogger;
  catalogSchemaVersion: number;
};

const MAX_BODY_BYTES = 8 * 1024;

export function createRoutineHttpServer(dependencies: ServerDependencies): Server {
  return createServer(async (request, response) => {
    setSecurityHeaders(response);
    if (request.method === "GET" && request.url === "/healthz") {
      sendJson(response, 200, {
        status: "ok",
        catalogSchemaVersion: dependencies.catalogSchemaVersion,
      });
      return;
    }
    const isRoutineRoute =
      request.method === "POST" && request.url === "/v1/routines:generate";
    const isAdminDraftRoute =
      request.method === "POST" &&
      request.url === "/v1/admin/stretch-drafts:generate";
    if (!isRoutineRoute && !isAdminDraftRoute) {
      sendError(
        response,
        new ApiError(404, "NOT_FOUND", "요청한 API를 찾을 수 없습니다.", false),
        randomUUID(),
      );
      return;
    }

    const requestId = requestIdFrom(request);
    const startedAt = Date.now();
    let clientId: string | undefined;
    try {
      const authenticator = isAdminDraftRoute
        ? dependencies.adminAuthenticator
        : dependencies.authenticator;
      const limiter = isAdminDraftRoute
        ? dependencies.adminLimiter
        : dependencies.limiter;
      clientId = authenticator.authenticate(
        firstHeader(request.headers.authorization),
      );
      if (!clientId) {
        throw new ApiError(
          401,
          "UNAUTHORIZED",
          "인증이 필요합니다.",
          false,
        );
      }

      const rate = limiter.consume(
        `${clientId}:${request.socket.remoteAddress ?? "unknown"}`,
      );
      response.setHeader("RateLimit-Limit", rate.limit);
      response.setHeader("RateLimit-Remaining", rate.remaining);
      response.setHeader("RateLimit-Reset", Math.ceil(rate.resetAt / 1000));
      if (!rate.allowed) {
        throw new ApiError(
          429,
          "RATE_LIMITED",
          "요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.",
          true,
        );
      }

      if (!request.headers["content-type"]?.includes("application/json")) {
        throw new ApiError(
          400,
          "INVALID_REQUEST",
          "JSON 형식의 요청이 필요합니다.",
          false,
        );
      }
      const body = await readJsonBody(request);
      if (isAdminDraftRoute) {
        const parsed = adminStretchDraftRequestSchema.safeParse(body);
        if (!parsed.success) {
          throw new ApiError(
            400,
            "INVALID_REQUEST",
            parsed.error.issues[0]?.message ?? "관리자 입력값을 확인해 주세요.",
            false,
          );
        }
        const result = await dependencies.adminDraftService.generate(parsed.data);
        sendJson(response, 200, result, requestId);
        dependencies.logger.write({
          event: "request_completed",
          requestId,
          clientId,
          status: 200,
          catalogSchemaVersion: dependencies.catalogSchemaVersion,
          elapsedMs: Date.now() - startedAt,
        });
        return;
      }
      const parsed = routineRequestSchema.safeParse(body);
      if (!parsed.success) {
        throw new ApiError(
          400,
          "INVALID_REQUEST",
          parsed.error.issues[0]?.message ?? "입력값을 확인해 주세요.",
          false,
        );
      }

      const result = await dependencies.service.generate(parsed.data);
      sendJson(response, 200, result, requestId);
      dependencies.logger.write({
        event: "request_completed",
        requestId,
        clientId,
        status: 200,
        catalogSchemaVersion: dependencies.catalogSchemaVersion,
        elapsedMs: Date.now() - startedAt,
      });
    } catch (error) {
      const apiError = normalizeError(error);
      sendError(response, apiError, requestId, !isAdminDraftRoute);
      dependencies.logger.write({
        event:
          apiError.status < 500 ? "request_rejected" : "request_failed",
        requestId,
        ...(clientId ? { clientId } : {}),
        status: apiError.status,
        errorCode: apiError.code,
        catalogSchemaVersion: dependencies.catalogSchemaVersion,
        elapsedMs: Date.now() - startedAt,
      });
    }
  });
}

function normalizeError(error: unknown): ApiError {
  if (error instanceof ApiError) {
    return error;
  }
  if (error instanceof GatewayError) {
    return mapGatewayError(error);
  }
  return new ApiError(
    500,
    "INTERNAL_ERROR",
    "요청을 처리하지 못했습니다. 잠시 후 다시 시도해 주세요.",
    true,
  );
}

async function readJsonBody(request: IncomingMessage): Promise<unknown> {
  let size = 0;
  const chunks: Buffer[] = [];
  for await (const chunk of request) {
    const buffer = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk);
    size += buffer.length;
    if (size > MAX_BODY_BYTES) {
      throw new ApiError(
        400,
        "INVALID_REQUEST",
        "요청 본문은 8KB 이하여야 합니다.",
        false,
      );
    }
    chunks.push(buffer);
  }
  try {
    return JSON.parse(Buffer.concat(chunks).toString("utf8")) as unknown;
  } catch {
    throw new ApiError(
      400,
      "INVALID_REQUEST",
      "올바른 JSON 요청이 아닙니다.",
      false,
    );
  }
}

function requestIdFrom(request: IncomingMessage): string {
  const candidate = firstHeader(request.headers["x-request-id"]);
  return candidate && /^[a-zA-Z0-9_-]{8,80}$/.test(candidate)
    ? candidate
    : randomUUID();
}

function firstHeader(value: string | string[] | undefined): string | undefined {
  return Array.isArray(value) ? value[0] : value;
}

function setSecurityHeaders(response: ServerResponse): void {
  response.setHeader("Cache-Control", "no-store");
  response.setHeader("Content-Security-Policy", "default-src 'none'");
  response.setHeader("X-Content-Type-Options", "nosniff");
}

function sendError(
  response: ServerResponse,
  error: ApiError,
  requestId: string,
  fallbackAvailable = true,
): void {
  if (error.status === 401) {
    response.setHeader("WWW-Authenticate", "Bearer");
  }
  sendJson(
    response,
    error.status,
    {
      error: {
        code: error.code,
        message: error.userMessage,
        retryable: error.retryable,
        fallbackAvailable,
        requestId,
      },
    },
    requestId,
  );
}

function sendJson(
  response: ServerResponse,
  status: number,
  body: unknown,
  requestId?: string,
): void {
  response.statusCode = status;
  response.setHeader("Content-Type", "application/json; charset=utf-8");
  if (requestId) {
    response.setHeader("X-Request-Id", requestId);
  }
  response.end(JSON.stringify(body));
}
