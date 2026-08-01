import { GoogleGenAI } from "@google/genai";

import { GatewayError } from "./errors.js";
import { FixedWindowRateLimiter } from "./rate_limiter.js";

export type GenerateStructuredOutputInput = {
  systemInstruction: string;
  prompt: string;
  responseSchema: object;
};

export interface StructuredOutputGateway {
  generate(input: GenerateStructuredOutputInput): Promise<unknown>;
}

const ONE_DAY_MS = 24 * 60 * 60 * 1000;

export class DailyCappedGateway implements StructuredOutputGateway {
  private readonly limiter: FixedWindowRateLimiter;

  constructor(
    private readonly delegate: StructuredOutputGateway,
    dailyRequestLimit: number,
    now: () => number = Date.now,
  ) {
    this.limiter = new FixedWindowRateLimiter(
      dailyRequestLimit,
      ONE_DAY_MS,
      now,
    );
  }

  async generate(input: GenerateStructuredOutputInput): Promise<unknown> {
    const budget = this.limiter.consume("gemini-free-tier");
    if (!budget.allowed) {
      throw new GatewayError("quota");
    }
    return this.delegate.generate(input);
  }
}

export class GeminiStructuredOutputGateway implements StructuredOutputGateway {
  private readonly client: GoogleGenAI;

  constructor(
    apiKey: string,
    private readonly model: string,
    timeoutMs: number,
  ) {
    this.client = new GoogleGenAI({
      apiKey,
      httpOptions: { timeout: timeoutMs },
    });
  }

  async generate(input: GenerateStructuredOutputInput): Promise<unknown> {
    try {
      const interaction = await this.client.interactions.create({
        model: this.model,
        input: input.prompt,
        system_instruction: input.systemInstruction,
        response_format: {
          type: "text",
          mime_type: "application/json",
          schema: input.responseSchema,
        },
        store: false,
      });
      if (!interaction.output_text) {
        throw new GatewayError("invalid_response");
      }
      return JSON.parse(interaction.output_text) as unknown;
    } catch (error) {
      if (error instanceof GatewayError) {
        throw error;
      }
      throw classifySdkError(error);
    }
  }
}

function classifySdkError(error: unknown): GatewayError {
  const record = typeof error === "object" && error !== null ? error : {};
  const status = "status" in record ? Number(record.status) : undefined;
  const name = "name" in record ? String(record.name) : "";
  const message = "message" in record ? String(record.message) : "";
  if (status === 429 || /quota|resource.?exhausted|rate.?limit/iu.test(message)) {
    return new GatewayError("quota", { cause: error });
  }
  if (status === 408 || /timeout|timed.?out/iu.test(`${name} ${message}`)) {
    return new GatewayError("timeout", { cause: error });
  }
  if (status === 400 || status === 403 || /safety|blocked|rejected/iu.test(message)) {
    return new GatewayError("rejected", { cause: error });
  }
  return new GatewayError("unavailable", { cause: error });
}
