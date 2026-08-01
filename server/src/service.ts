import { randomUUID } from "node:crypto";

import type { CatalogIndex } from "./catalog.js";
import { GatewayError } from "./errors.js";
import {
  hasSafetyRisk,
  SAFETY_BLOCKED_MESSAGE,
  SAFETY_NOTICE,
} from "./safety.js";
import {
  type CatalogExercise,
  type GenerateRoutineResponse,
  type ModelRoutine,
  type RoutineRequest,
  type RoutineResponse,
} from "./types.js";

export class RoutineGenerationService {
  constructor(private readonly catalog: CatalogIndex) {}

  async generate(request: RoutineRequest): Promise<GenerateRoutineResponse> {
    if (hasSafetyRisk(request)) {
      return {
        status: "blocked",
        code: "SAFETY_BLOCKED",
        message: SAFETY_BLOCKED_MESSAGE,
        catalogSchemaVersion: this.catalog.schemaVersion,
      };
    }

    return this.buildFallback(request);
  }

  private toResponse(
    routine: ModelRoutine,
    source: RoutineResponse["source"],
  ): RoutineResponse {
    return {
      status: "routine",
      source,
      ...routine,
      totalDurationSeconds: routine.exercises.reduce(
        (total, exercise) => total + exercise.durationSeconds,
        0,
      ),
      safetyNotice: SAFETY_NOTICE,
      catalogSchemaVersion: this.catalog.schemaVersion,
    };
  }

  private buildFallback(request: RoutineRequest): RoutineResponse {
    const preferred = this.catalog.exercises.filter(
      (exercise) =>
        (request.bodyParts.length === 0 ||
          request.bodyParts.includes(exercise.bodyPart)) &&
        (!request.posture ||
          request.posture === "floor" ||
          exercise.posture === request.posture),
    );
    const pool = preferred.length > 0 ? preferred : this.catalog.exercises;
    const exercises = buildPresetSteps(pool, request.targetDurationSeconds);
    return this.toResponse(
      {
        routineId: `preset_${randomUUID().replaceAll("-", "")}`,
        title: "안전한 기본 기지개",
        rationale: "요청 조건과 가까운 검수된 카탈로그 동작으로 구성했습니다.",
        exercises,
      },
      "preset_fallback",
    );
  }
}

function targetTolerance(target: number): number {
  return Math.max(20, Math.round(target * 0.15));
}

export function isWithinTarget(total: number, target: number): boolean {
  return Math.abs(total - target) <= targetTolerance(target);
}

function buildPresetSteps(
  pool: readonly CatalogExercise[],
  target: number,
): ModelRoutine["exercises"] {
  const steps: ModelRoutine["exercises"] = [];
  let total = 0;
  let cursor = 0;
  while (total < target && steps.length < 30) {
    const exercise = pool[cursor % pool.length];
    if (!exercise) {
      break;
    }
    const remaining = target - total;
    const duration = Math.min(
      exercise.maxDurationSeconds,
      Math.max(
        exercise.minDurationSeconds,
        Math.min(exercise.defaultDurationSeconds, remaining),
      ),
    );
    steps.push({ exerciseId: exercise.id, durationSeconds: duration });
    total += duration;
    cursor += 1;
  }
  if (steps.length === 0 || !isWithinTarget(total, target)) {
    throw new GatewayError("invalid_response");
  }
  return steps;
}
