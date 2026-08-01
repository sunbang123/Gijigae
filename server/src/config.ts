import { resolve } from "node:path";

export type ServerConfig = {
  port: number;
  geminiApiKey: string;
  geminiModel: string;
  geminiTimeoutMs: number;
  freeTierMode: boolean;
  freeTierDailyRequestLimit: number;
  clientTokens: string[];
  adminTokens: string[];
  rateLimitMax: number;
  rateLimitWindowMs: number;
  adminRateLimitMax: number;
  adminRateLimitWindowMs: number;
  catalogPath: string;
};

export const FREE_TIER_GEMINI_MODEL = "gemini-3.5-flash-lite";

export function readConfig(env: NodeJS.ProcessEnv = process.env): ServerConfig {
  const geminiApiKey = requiredSecret(env.GEMINI_API_KEY, "GEMINI_API_KEY");
  const freeTierMode = booleanValue(env.GEMINI_FREE_TIER_MODE, true);
  const geminiModel = env.GEMINI_MODEL?.trim() || FREE_TIER_GEMINI_MODEL;
  if (freeTierMode && geminiModel !== FREE_TIER_GEMINI_MODEL) {
    throw new Error(
      `GEMINI_FREE_TIER_MODE only permits ${FREE_TIER_GEMINI_MODEL}.`,
    );
  }
  const clientTokens = requiredSecret(
    env.GIJIGAE_CLIENT_TOKENS,
    "GIJIGAE_CLIENT_TOKENS",
  )
    .split(",")
    .map((token) => token.trim())
    .filter(Boolean);
  if (clientTokens.some((token) => token.length < 32)) {
    throw new Error("Every client token must contain at least 32 characters.");
  }
  const adminTokens = requiredSecret(
    env.GIJIGAE_ADMIN_TOKENS,
    "GIJIGAE_ADMIN_TOKENS",
  )
    .split(",")
    .map((token) => token.trim())
    .filter(Boolean);
  if (adminTokens.some((token) => token.length < 32)) {
    throw new Error("Every admin token must contain at least 32 characters.");
  }
  if (adminTokens.some((token) => clientTokens.includes(token))) {
    throw new Error("Admin tokens must be separate from client tokens.");
  }
  return {
    port: positiveInteger(env.PORT, 8080),
    geminiApiKey,
    geminiModel,
    geminiTimeoutMs: positiveInteger(env.GEMINI_TIMEOUT_MS, 10_000),
    freeTierMode,
    freeTierDailyRequestLimit: positiveInteger(
      env.GEMINI_FREE_TIER_DAILY_REQUEST_LIMIT,
      100,
    ),
    clientTokens,
    adminTokens,
    rateLimitMax: positiveInteger(env.RATE_LIMIT_MAX, 10),
    rateLimitWindowMs: positiveInteger(env.RATE_LIMIT_WINDOW_MS, 60_000),
    adminRateLimitMax: positiveInteger(env.ADMIN_RATE_LIMIT_MAX, 3),
    adminRateLimitWindowMs: positiveInteger(
      env.ADMIN_RATE_LIMIT_WINDOW_MS,
      60_000,
    ),
    catalogPath: resolve(
      env.CATALOG_PATH?.trim() || "../assets/catalog/stretch_catalog.v1.json",
    ),
  };
}

function booleanValue(value: string | undefined, fallback: boolean): boolean {
  if (!value) {
    return fallback;
  }
  if (value === "true") {
    return true;
  }
  if (value === "false") {
    return false;
  }
  throw new Error(`Expected true or false, received ${value}.`);
}

function requiredSecret(value: string | undefined, name: string): string {
  if (!value?.trim()) {
    throw new Error(`${name} must be supplied through the runtime environment.`);
  }
  return value.trim();
}

function positiveInteger(value: string | undefined, fallback: number): number {
  if (!value) {
    return fallback;
  }
  const parsed = Number(value);
  if (!Number.isSafeInteger(parsed) || parsed <= 0) {
    throw new Error(`Expected a positive integer, received ${value}.`);
  }
  return parsed;
}
