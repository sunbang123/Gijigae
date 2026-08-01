import { z } from "zod";

import { BODY_PARTS, POSTURES } from "./types.js";

const ADMIN_POSTURES = [POSTURES[0], POSTURES[1]] as const;

export const adminStretchDraftRequestSchema = z
  .object({
    prompt: z.string().trim().min(10).max(500),
    bodyPart: z.enum(BODY_PARTS),
    posture: z.enum(ADMIN_POSTURES),
    targetDurationSeconds: z.number().int().min(10).max(60),
  })
  .strict();

export type AdminStretchDraftRequest = z.infer<
  typeof adminStretchDraftRequestSchema
>;

export const modelStretchDraftSchema = z
  .object({
    id: z.string().regex(/^stretch_[a-z0-9_]{3,64}$/),
    name: z.string().trim().min(2).max(40),
    bodyPart: z.enum(BODY_PARTS),
    posture: z.enum(ADMIN_POSTURES),
    difficulty: z.literal("gentle"),
    defaultDurationSeconds: z.number().int().min(10).max(60),
    minDurationSeconds: z.number().int().min(10).max(60),
    maxDurationSeconds: z.number().int().min(10).max(60),
    instructions: z.string().trim().min(10).max(240),
    safetyNote: z.string().trim().min(10).max(200),
    accessibilityLabel: z.string().trim().min(10).max(200),
    contraindications: z
      .array(z.string().trim().min(3).max(100))
      .min(1)
      .max(4),
  })
  .strict();

export type ModelStretchDraft = z.infer<typeof modelStretchDraftSchema>;

export type AdminStretchDraft = ModelStretchDraft & {
  assetPath: string;
  source: "admin-ai-draft";
};

export type AdminStretchDraftResponse = {
  draft: AdminStretchDraft;
};
