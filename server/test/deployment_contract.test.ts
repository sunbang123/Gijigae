import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { test } from "node:test";

import { readConfig } from "../src/config.js";

test("Cloud Run timeout covers two Gemini attempts with headroom", async () => {
  const manifest = await readFile("cloudrun.free-tier.yaml", "utf8");
  const timeoutSeconds = Number(
    manifest.match(/^\s*timeoutSeconds:\s*(\d+)\s*$/mu)?.[1],
  );
  const config = readConfig({
    GEMINI_API_KEY: "runtime-key",
    GIJIGAE_CLIENT_TOKENS: "a".repeat(32),
    GIJIGAE_ADMIN_TOKENS: "b".repeat(32),
  });

  assert.equal(timeoutSeconds, 30);
  assert.ok(timeoutSeconds * 1000 > config.geminiTimeoutMs * 2);
  assert.equal(
    manifest.match(/^\s*- name: GIJIGAE_ADMIN_TOKENS\s*$/gmu)?.length,
    1,
  );
});
