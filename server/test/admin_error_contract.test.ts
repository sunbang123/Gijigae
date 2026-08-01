import assert from "node:assert/strict";
import { test } from "node:test";

import { GatewayError, mapGatewayError } from "../src/errors.js";

const cases = [
  ["timeout", 504, "UPSTREAM_TIMEOUT"],
  ["quota", 503, "UPSTREAM_QUOTA"],
  ["rejected", 502, "UPSTREAM_REJECTED"],
  ["invalid_response", 502, "INVALID_MODEL_RESPONSE"],
  ["unavailable", 502, "UPSTREAM_UNAVAILABLE"],
] as const;

for (const [kind, status, code] of cases) {
  test(`${kind} uses the administrator draft error contract`, () => {
    const error = mapGatewayError(new GatewayError(kind));

    assert.equal(error.status, status);
    assert.equal(error.code, code);
    assert.match(error.userMessage, /관리자 AI 초안/);
    assert.doesNotMatch(error.userMessage, /루틴|프리셋/);
  });
}
