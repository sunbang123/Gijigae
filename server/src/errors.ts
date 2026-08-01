export type GatewayErrorKind =
  | "timeout"
  | "quota"
  | "rejected"
  | "unavailable"
  | "invalid_response";

export class GatewayError extends Error {
  constructor(
    readonly kind: GatewayErrorKind,
    options?: ErrorOptions,
  ) {
    super(kind, options);
    this.name = "GatewayError";
  }
}

export type ApiErrorCode =
  | "INVALID_REQUEST"
  | "UNAUTHORIZED"
  | "NOT_FOUND"
  | "RATE_LIMITED"
  | "UPSTREAM_TIMEOUT"
  | "UPSTREAM_QUOTA"
  | "UPSTREAM_REJECTED"
  | "UPSTREAM_UNAVAILABLE"
  | "INVALID_MODEL_RESPONSE"
  | "INTERNAL_ERROR";

export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: ApiErrorCode,
    readonly userMessage: string,
    readonly retryable: boolean,
  ) {
    super(code);
    this.name = "ApiError";
  }
}

export function mapGatewayError(error: GatewayError): ApiError {
  switch (error.kind) {
    case "timeout":
      return new ApiError(
        504,
        "UPSTREAM_TIMEOUT",
        "관리자 AI 초안 생성 시간이 초과되었습니다. 잠시 후 다시 시도해 주세요.",
        true,
      );
    case "quota":
      return new ApiError(
        503,
        "UPSTREAM_QUOTA",
        "관리자 AI 초안 생성 한도를 사용할 수 없습니다. 잠시 후 다시 시도해 주세요.",
        true,
      );
    case "rejected":
      return new ApiError(
        502,
        "UPSTREAM_REJECTED",
        "관리자 AI 초안 요청을 안전하게 처리하지 못했습니다. 입력을 바꿔 다시 시도해 주세요.",
        false,
      );
    case "invalid_response":
      return new ApiError(
        502,
        "INVALID_MODEL_RESPONSE",
        "검증 가능한 관리자 AI 초안을 만들지 못했습니다. 내용을 바꿔 다시 시도해 주세요.",
        true,
      );
    case "unavailable":
      return new ApiError(
        502,
        "UPSTREAM_UNAVAILABLE",
        "관리자 AI 초안 서비스에 연결할 수 없습니다. 잠시 후 다시 시도해 주세요.",
        true,
      );
  }
}
