import { resolve } from "node:path";

import { CatalogIndex } from "../src/catalog.js";
import type {
  GenerateStructuredOutputInput,
  StructuredOutputGateway,
} from "../src/gateway.js";

export const catalogPath = resolve(
  "../assets/catalog/stretch_catalog.v1.json",
);

export async function loadTestCatalog(): Promise<CatalogIndex> {
  return CatalogIndex.load(catalogPath);
}

export class SequenceGateway implements StructuredOutputGateway {
  calls: GenerateStructuredOutputInput[] = [];

  constructor(private readonly results: Array<unknown | Error>) {}

  async generate(input: GenerateStructuredOutputInput): Promise<unknown> {
    this.calls.push(input);
    const result = this.results.shift();
    if (result instanceof Error) {
      throw result;
    }
    return result;
  }
}

export function validModelRoutine(
  exerciseIds: readonly string[],
  durationSeconds = 20,
) {
  return {
    routineId: "routine_test_001",
    title: "가벼운 기지개",
    rationale: "선호한 부위를 편안한 범위에서 움직이도록 구성했습니다.",
    exercises: exerciseIds.map((exerciseId) => ({
      exerciseId,
      durationSeconds,
    })),
  };
}
