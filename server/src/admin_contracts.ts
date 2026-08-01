import type { AdminStretchDraftRequest } from "./admin_types.js";

export function adminStretchDraftJsonSchema(
  request: AdminStretchDraftRequest,
) {
  return {
    type: "object",
    additionalProperties: false,
    properties: {
      id: {
        type: "string",
        pattern: "^stretch_[a-z0-9_]{3,64}$",
        description: "기존 ID와 겹치지 않는 영문 소문자 스네이크 케이스 ID",
      },
      name: { type: "string", minLength: 2, maxLength: 40 },
      bodyPart: { type: "string", enum: [request.bodyPart] },
      posture: { type: "string", enum: [request.posture] },
      difficulty: { type: "string", enum: ["gentle"] },
      defaultDurationSeconds: {
        type: "integer",
        enum: [request.targetDurationSeconds],
      },
      minDurationSeconds: {
        type: "integer",
        minimum: 10,
        maximum: request.targetDurationSeconds,
      },
      maxDurationSeconds: {
        type: "integer",
        minimum: request.targetDurationSeconds,
        maximum: 60,
      },
      instructions: { type: "string", minLength: 10, maxLength: 240 },
      safetyNote: { type: "string", minLength: 10, maxLength: 200 },
      accessibilityLabel: {
        type: "string",
        minLength: 10,
        maxLength: 200,
      },
      contraindications: {
        type: "array",
        minItems: 1,
        maxItems: 4,
        uniqueItems: true,
        items: { type: "string", minLength: 3, maxLength: 100 },
      },
    },
    required: [
      "id",
      "name",
      "bodyPart",
      "posture",
      "difficulty",
      "defaultDurationSeconds",
      "minDurationSeconds",
      "maxDurationSeconds",
      "instructions",
      "safetyNote",
      "accessibilityLabel",
      "contraindications",
    ],
  } as const;
}
