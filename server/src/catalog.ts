import { readFile } from "node:fs/promises";
import { z } from "zod";

import { BODY_PARTS, type Catalog, type CatalogExercise } from "./types.js";

const catalogExerciseSchema = z
  .object({
    id: z.string().regex(/^stretch_[a-z0-9_]+$/),
    name: z.string().min(1),
    bodyPart: z.enum(BODY_PARTS),
    posture: z.enum(["seated", "standing"]),
    defaultDurationSeconds: z.number().int().positive(),
    minDurationSeconds: z.number().int().positive(),
    maxDurationSeconds: z.number().int().positive(),
  })
  .passthrough();

const catalogSchema = z
  .object({
    catalogId: z.literal("gijigae-core"),
    schemaVersion: z.number().int().positive(),
    exercises: z.array(catalogExerciseSchema).min(20).max(30),
  })
  .passthrough();

export class CatalogIndex {
  readonly catalogId: string;
  readonly schemaVersion: number;
  readonly exercises: readonly CatalogExercise[];
  readonly byId: ReadonlyMap<string, CatalogExercise>;

  constructor(catalog: Catalog) {
    this.catalogId = catalog.catalogId;
    this.schemaVersion = catalog.schemaVersion;
    this.exercises = Object.freeze([...catalog.exercises]);
    const entries = catalog.exercises.map(
      (exercise) => [exercise.id, Object.freeze({ ...exercise })] as const,
    );
    this.byId = new Map(entries);
    if (this.byId.size !== catalog.exercises.length) {
      throw new Error("Catalog exercise IDs must be unique.");
    }
    for (const exercise of this.exercises) {
      if (
        exercise.defaultDurationSeconds < exercise.minDurationSeconds ||
        exercise.defaultDurationSeconds > exercise.maxDurationSeconds
      ) {
        throw new Error(`Invalid duration range for ${exercise.id}.`);
      }
    }
  }

  static async load(path: string): Promise<CatalogIndex> {
    const value: unknown = JSON.parse(await readFile(path, "utf8"));
    const parsed = catalogSchema.parse(value);
    return new CatalogIndex(parsed);
  }
}
