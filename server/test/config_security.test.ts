import assert from "node:assert/strict";
import { test } from "node:test";

import { readConfig } from "../src/config.js";

test("server refuses to start without runtime-only secrets", () => {
  assert.throws(() => readConfig({}), /GEMINI_API_KEY/);
  assert.throws(
    () =>
      readConfig({
        GEMINI_API_KEY: "runtime-key",
        GIJIGAE_CLIENT_TOKENS: "too-short",
        GIJIGAE_ADMIN_TOKENS: "b".repeat(32),
      }),
    /at least 32 characters/,
  );
});

test("production defaults select a stable model and bounded limits", () => {
  const config = readConfig({
    GEMINI_API_KEY: "runtime-key",
    GIJIGAE_CLIENT_TOKENS: "a".repeat(32),
    GIJIGAE_ADMIN_TOKENS: "b".repeat(32),
  });

  assert.equal(config.geminiModel, "gemini-3.5-flash-lite");
  assert.equal(config.geminiTimeoutMs, 10_000);
  assert.equal(config.freeTierMode, true);
  assert.equal(config.freeTierDailyRequestLimit, 100);
  assert.equal(config.rateLimitMax, 10);
  assert.equal(config.rateLimitWindowMs, 60_000);
  assert.equal(config.adminRateLimitMax, 3);
  assert.equal(config.adminRateLimitWindowMs, 60_000);
});

test("free-tier mode refuses a model that could use paid capacity", () => {
  assert.throws(
    () =>
      readConfig({
        GEMINI_API_KEY: "runtime-key",
        GIJIGAE_CLIENT_TOKENS: "a".repeat(32),
        GIJIGAE_ADMIN_TOKENS: "b".repeat(32),
        GEMINI_MODEL: "gemini-3.6-flash",
      }),
    /only permits gemini-3.5-flash-lite/,
  );
});

test("admin and consumer credentials must be separate", () => {
  const shared = "a".repeat(32);
  assert.throws(
    () =>
      readConfig({
        GEMINI_API_KEY: "runtime-key",
        GIJIGAE_CLIENT_TOKENS: shared,
        GIJIGAE_ADMIN_TOKENS: shared,
      }),
    /separate from client tokens/,
  );
});
