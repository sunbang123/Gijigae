import { z } from "zod";

export const BODY_PARTS = [
  "목",
  "어깨",
  "등",
  "허리",
  "엉덩이",
  "손목",
  "종아리",
  "발목",
  "전신",
] as const;

export const POSTURES = ["seated", "standing", "floor"] as const;

export const routineRequestSchema = z
  .object({
    text: z.string().trim().min(1).max(500).optional(),
    bodyParts: z.array(z.enum(BODY_PARTS)).max(BODY_PARTS.length).default([]),
    posture: z.enum(POSTURES).optional(),
    targetDurationSeconds: z.number().int().min(60).max(600).default(180),
  })
  .strict()
  .superRefine((value, context) => {
    if (!value.text && value.bodyParts.length === 0 && !value.posture) {
      context.addIssue({
        code: "custom",
        message: "텍스트 또는 하나 이상의 빠른 태그가 필요합니다.",
      });
    }
  });

export type RoutineRequest = z.infer<typeof routineRequestSchema>;

export const modelRoutineSchema = z
  .object({
    routineId: z.string().min(1).max(80).regex(/^[a-zA-Z0-9_-]+$/),
    title: z.string().trim().min(1).max(60),
    rationale: z.string().trim().min(1).max(240),
    exercises: z
      .array(
        z
          .object({
            exerciseId: z.string().min(1).max(80),
            durationSeconds: z.number().int().positive(),
          })
          .strict(),
      )
      .min(1)
      .max(30),
  })
  .strict();

export type ModelRoutine = z.infer<typeof modelRoutineSchema>;

export type RoutineResponse = ModelRoutine & {
  status: "routine";
  source: "preset_fallback";
  totalDurationSeconds: number;
  safetyNotice: string;
  catalogSchemaVersion: number;
};

export type SafetyBlockedResponse = {
  status: "blocked";
  code: "SAFETY_BLOCKED";
  message: string;
  catalogSchemaVersion: number;
};

export type GenerateRoutineResponse = RoutineResponse | SafetyBlockedResponse;

export type CatalogExercise = {
  id: string;
  name: string;
  bodyPart: (typeof BODY_PARTS)[number];
  posture: "seated" | "standing";
  defaultDurationSeconds: number;
  minDurationSeconds: number;
  maxDurationSeconds: number;
};

export type Catalog = {
  catalogId: string;
  schemaVersion: number;
  exercises: CatalogExercise[];
};
