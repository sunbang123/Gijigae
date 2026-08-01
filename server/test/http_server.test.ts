import assert from "node:assert/strict";
import type { AddressInfo } from "node:net";
import { test } from "node:test";

import { AdminStretchDraftService } from "../src/admin_service.js";
import { BearerAuthenticator } from "../src/auth.js";
import type { CatalogIndex } from "../src/catalog.js";
import { createRoutineHttpServer } from "../src/http_server.js";
import type { LogEvent, SafeLogger } from "../src/logger.js";
import { FixedWindowRateLimiter } from "../src/rate_limiter.js";
import { RoutineGenerationService } from "../src/service.js";
import { loadTestCatalog, SequenceGateway } from "./helpers.js";

const clientToken = "test-client-token-at-least-32-characters";
const adminToken = "test-admin-token-at-least-32-characters";

class MemoryLogger implements SafeLogger {
  readonly events: LogEvent[] = [];
  write(event: LogEvent): void {
    this.events.push(event);
  }
}

async function withServer(
  gateway: SequenceGateway,
  run: (
    baseUrl: string,
    logger: MemoryLogger,
    catalog: CatalogIndex,
  ) => Promise<void>,
  rateLimit = 10,
): Promise<void> {
  const catalog = await loadTestCatalog();
  const logger = new MemoryLogger();
  const server = createRoutineHttpServer({
    service: new RoutineGenerationService(catalog),
    authenticator: new BearerAuthenticator([clientToken]),
    limiter: new FixedWindowRateLimiter(rateLimit, 60_000),
    adminDraftService: new AdminStretchDraftService(catalog, gateway),
    adminAuthenticator: new BearerAuthenticator([adminToken]),
    adminLimiter: new FixedWindowRateLimiter(3, 60_000),
    logger,
    catalogSchemaVersion: catalog.schemaVersion,
  });
  await new Promise<void>((resolve) => server.listen(0, "127.0.0.1", resolve));
  const address = server.address() as AddressInfo;
  try {
    await run(`http://127.0.0.1:${address.port}`, logger, catalog);
  } finally {
    await new Promise<void>((resolve, reject) =>
      server.close((error) => (error ? reject(error) : resolve())),
    );
  }
}

const routineRequest = {
  text: "어깨를 가볍게 풀고 싶어요.",
  bodyParts: ["어깨"],
  posture: "seated",
  targetDurationSeconds: 180,
};

const adminRequest = {
  prompt: "앉아서 손목을 부드럽게 움직이는 신규 동작을 만들어 주세요.",
  bodyPart: "손목",
  posture: "seated",
  targetDurationSeconds: 20,
};

function validAdminDraft() {
  return {
    id: "stretch_wrist_wave_seated",
    name: "앉아서 손목 물결 움직임",
    bodyPart: "손목",
    posture: "seated",
    difficulty: "gentle",
    defaultDurationSeconds: 20,
    minDurationSeconds: 10,
    maxDurationSeconds: 30,
    instructions: "팔을 편안히 두고 양쪽 손목을 천천히 위아래로 움직입니다.",
    safetyNote: "통증이나 불편함이 생기면 즉시 동작을 중단하세요.",
    accessibilityLabel: "앉은 자세에서 양쪽 손목을 천천히 위아래로 움직입니다.",
    contraindications: ["최근 손목 수술 또는 급성 손상"],
  };
}

function post(baseUrl: string, path: string, token: string, body: unknown) {
  return fetch(`${baseUrl}${path}`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      authorization: `Bearer ${token}`,
    },
    body: JSON.stringify(body),
  });
}

test("health is public and API routes require their own bearer credentials", async () => {
  await withServer(new SequenceGateway([]), async (baseUrl) => {
    assert.equal((await fetch(`${baseUrl}/healthz`)).status, 200);

    const adminWithClientToken = await post(
      baseUrl,
      "/v1/admin/stretch-drafts:generate",
      clientToken,
      adminRequest,
    );
    const consumerWithAdminToken = await post(
      baseUrl,
      "/v1/routines:generate",
      adminToken,
      routineRequest,
    );
    assert.equal(adminWithClientToken.status, 401);
    assert.equal(consumerWithAdminToken.status, 401);
    assert.equal(
      (await adminWithClientToken.json()).error.fallbackAvailable,
      false,
    );
  });
});

test("consumer generation is local and never reaches the Gemini gateway", async () => {
  const gateway = new SequenceGateway([new Error("must not be called")]);
  await withServer(gateway, async (baseUrl) => {
    const response = await post(
      baseUrl,
      "/v1/routines:generate",
      clientToken,
      routineRequest,
    );
    const body = await response.json();
    assert.equal(response.status, 200);
    assert.equal(body.status, "routine");
    assert.equal(body.source, "preset_fallback");
    assert.equal(gateway.calls.length, 0);
  });
});

test("admin generation returns a review-only draft without mutating catalog", async () => {
  const gateway = new SequenceGateway([validAdminDraft()]);
  await withServer(gateway, async (baseUrl, logger, catalog) => {
    const beforeCatalog = JSON.stringify({
      exercises: catalog.exercises,
      ids: [...catalog.byId.keys()],
    });
    const response = await post(
      baseUrl,
      "/v1/admin/stretch-drafts:generate",
      adminToken,
      adminRequest,
    );
    const body = await response.json();
    assert.equal(response.status, 200);
    assert.equal(body.draft.id, "stretch_wrist_wave_seated");
    assert.equal(body.draft.source, "admin-ai-draft");
    assert.equal(
      body.draft.assetPath,
      "assets/lottie/stretch_wrist_wave_seated.json",
    );
    assert.equal(gateway.calls.length, 1);
    assert.ok(!JSON.stringify(logger.events).includes(adminRequest.prompt));
    assert.equal(
      JSON.stringify({
        exercises: catalog.exercises,
        ids: [...catalog.byId.keys()],
      }),
      beforeCatalog,
    );
  });
});

test("invalid admin fields are rejected before Gemini", async () => {
  const gateway = new SequenceGateway([]);
  await withServer(gateway, async (baseUrl) => {
    const response = await post(
      baseUrl,
      "/v1/admin/stretch-drafts:generate",
      adminToken,
      { ...adminRequest, bodyPart: "머리", publish: true },
    );
    assert.equal(response.status, 400);
    assert.equal((await response.json()).error.code, "INVALID_REQUEST");
    assert.equal(gateway.calls.length, 0);
  });
});
