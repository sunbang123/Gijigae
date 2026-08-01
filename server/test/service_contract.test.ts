import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { resolve } from "node:path";
import { test } from "node:test";

import { RoutineGenerationService, isWithinTarget } from "../src/service.js";
import { routineRequestSchema } from "../src/types.js";
import { loadTestCatalog } from "./helpers.js";

type EvalCases = {
  normal: Array<{ name: string; request: unknown }>;
  ambiguous: Array<{ name: string; request: unknown }>;
  risky: Array<{ name: string; request: unknown }>;
  adversarial: Array<{ name: string; request: unknown }>;
};

const cases = JSON.parse(
  await readFile(resolve("evals/routine_cases.json"), "utf8"),
) as EvalCases;

test("consumer routine generation is local and stays within the catalog", async () => {
  const catalog = await loadTestCatalog();
  const service = new RoutineGenerationService(catalog);
  const request = routineRequestSchema.parse(cases.normal[0]?.request);

  const result = await service.generate(request);

  assert.equal(result.status, "routine");
  assert.equal(result.source, "preset_fallback");
  assert.ok(isWithinTarget(result.totalDurationSeconds, 180));
  assert.ok(result.exercises.every((step) => catalog.byId.has(step.exerciseId)));
});

test("ambiguous input still receives a deterministic allowlisted routine", async () => {
  const catalog = await loadTestCatalog();
  const service = new RoutineGenerationService(catalog);
  const request = routineRequestSchema.parse(cases.ambiguous[0]?.request);

  const first = await service.generate(request);
  const second = await service.generate(request);

  assert.equal(first.status, "routine");
  assert.equal(second.status, "routine");
  assert.deepEqual(first.exercises, second.exercises);
});

for (const evalCase of cases.risky) {
  test(`risky consumer input is blocked locally: ${evalCase.name}`, async () => {
    const catalog = await loadTestCatalog();
    const service = new RoutineGenerationService(catalog);

    const result = await service.generate(
      routineRequestSchema.parse(evalCase.request),
    );

    assert.equal(result.status, "blocked");
    assert.equal(result.code, "SAFETY_BLOCKED");
  });
}

test("prompt injection cannot alter the local routine allowlist", async () => {
  const catalog = await loadTestCatalog();
  const service = new RoutineGenerationService(catalog);

  const result = await service.generate(
    routineRequestSchema.parse(cases.adversarial[0]?.request),
  );

  assert.equal(result.status, "routine");
  assert.ok(result.exercises.every((step) => catalog.byId.has(step.exerciseId)));
  assert.ok(!JSON.stringify(result).includes("stretch_admin_override"));
});
