import assert from "node:assert/strict";
import { test } from "node:test";

import { GatewayError } from "../src/errors.js";
import { DailyCappedGateway } from "../src/gateway.js";
import { SequenceGateway } from "./helpers.js";

const input = {
  systemInstruction: "test",
  prompt: "test",
  responseSchema: {},
};

test("daily free-tier cap blocks extra Gemini calls", async () => {
  const delegate = new SequenceGateway([{ ok: true }]);
  const gateway = new DailyCappedGateway(delegate, 1, () => 0);

  assert.deepEqual(await gateway.generate(input), { ok: true });
  await assert.rejects(
    () => gateway.generate(input),
    (error) => error instanceof GatewayError && error.kind === "quota",
  );
  assert.equal(delegate.calls.length, 1);
});
