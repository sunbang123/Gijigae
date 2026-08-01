import type {
  AdminStretchDraftRequest,
  AdminStretchDraftResponse,
  ModelStretchDraft,
} from "./admin_types.js";
import { modelStretchDraftSchema } from "./admin_types.js";
import { adminStretchDraftJsonSchema } from "./admin_contracts.js";
import {
  ADMIN_DRAFT_SYSTEM_INSTRUCTION,
  buildAdminStretchDraftPrompt,
} from "./admin_prompt.js";
import type { CatalogIndex } from "./catalog.js";
import { GatewayError } from "./errors.js";
import type { StructuredOutputGateway } from "./gateway.js";
import { containsForbiddenOutput } from "./safety.js";

export class AdminStretchDraftService {
  constructor(
    private readonly catalog: CatalogIndex,
    private readonly gateway: StructuredOutputGateway,
  ) {}

  async generate(
    request: AdminStretchDraftRequest,
  ): Promise<AdminStretchDraftResponse> {
    let lastGatewayError: GatewayError | undefined;
    for (let attempt = 0; attempt < 2; attempt += 1) {
      try {
        const raw = await this.gateway.generate({
          systemInstruction: ADMIN_DRAFT_SYSTEM_INSTRUCTION,
          prompt: buildAdminStretchDraftPrompt(request, this.catalog),
          responseSchema: adminStretchDraftJsonSchema(request),
        });
        const parsed = modelStretchDraftSchema.safeParse(raw);
        if (parsed.success && this.isValidNewDraft(parsed.data, request)) {
          return {
            draft: {
              ...parsed.data,
              assetPath: `assets/lottie/${parsed.data.id}.json`,
              source: "admin-ai-draft",
            },
          };
        }
        lastGatewayError = new GatewayError("invalid_response");
      } catch (error) {
        lastGatewayError =
          error instanceof GatewayError
            ? error
            : new GatewayError("unavailable", { cause: error });
        if (lastGatewayError.kind === "quota") {
          throw lastGatewayError;
        }
      }
    }
    throw lastGatewayError ?? new GatewayError("invalid_response");
  }

  private isValidNewDraft(
    draft: ModelStretchDraft,
    request: AdminStretchDraftRequest,
  ): boolean {
    if (
      draft.bodyPart !== request.bodyPart ||
      draft.posture !== request.posture ||
      draft.defaultDurationSeconds !== request.targetDurationSeconds ||
      draft.minDurationSeconds > draft.defaultDurationSeconds ||
      draft.maxDurationSeconds < draft.defaultDurationSeconds ||
      this.catalog.byId.has(draft.id) ||
      this.catalog.exercises.some(
        (exercise) => exercise.name.trim() === draft.name.trim(),
      )
    ) {
      return false;
    }

    const textFields = [
      draft.name,
      draft.instructions,
      draft.safetyNote,
      draft.accessibilityLabel,
      ...draft.contraindications,
    ];
    if (textFields.some(containsForbiddenOutput)) {
      return false;
    }
    if (
      !/(천천히|부드럽게)/u.test(draft.instructions) ||
      !/통증|불편/u.test(draft.safetyNote) ||
      !/중단/u.test(draft.safetyNote) ||
      /(통증.{0,8}(참|무시)|강한\s*반동|억지로|최대한\s*세게)/u.test(
        `${draft.instructions} ${draft.safetyNote}`,
      )
    ) {
      return false;
    }
    return new Set(draft.contraindications).size === draft.contraindications.length;
  }
}
