export type ErrorCode =
  | 'BAD_REQUEST'
  | 'VALIDATION_ERROR'
  | 'UNAUTHORIZED'
  | 'NOT_FOUND'
  | 'CONFLICT'
  | 'RATE_LIMITED'
  | 'SERVICE_UNAVAILABLE'
  | 'INTERNAL_ERROR';

export interface ErrorDetail {
  path: string;
  message: string;
}

export class AppError extends Error {
  constructor(
    readonly status: number,
    readonly code: ErrorCode,
    message: string,
    readonly details?: ErrorDetail[],
    /** Extra fields for the client, e.g. spelling suggestions on a dictionary miss. */
    readonly extra?: Record<string, unknown>,
  ) {
    super(message);
    this.name = 'AppError';
  }

  static notFound(message = 'Resource not found', extra?: Record<string, unknown>): AppError {
    return new AppError(404, 'NOT_FOUND', message, undefined, extra);
  }

  static badRequest(message: string, details?: ErrorDetail[]): AppError {
    return new AppError(400, 'VALIDATION_ERROR', message, details);
  }

  static unauthorized(message = 'Missing or invalid credentials'): AppError {
    return new AppError(401, 'UNAUTHORIZED', message);
  }

  static unavailable(message: string): AppError {
    return new AppError(503, 'SERVICE_UNAVAILABLE', message);
  }
}

/** Thrown when an external provider call would exceed the configured daily budget. */
export class BudgetExceededError extends Error {
  constructor(readonly provider: string) {
    super(`Daily external-call budget exhausted for ${provider}`);
    this.name = 'BudgetExceededError';
  }
}

/** A non-retryable or retries-exhausted failure from an external provider. */
export class ExternalApiError extends Error {
  constructor(
    readonly provider: string,
    message: string,
    readonly status?: number,
  ) {
    super(message);
    this.name = 'ExternalApiError';
  }
}

export interface ErrorBody {
  error: { code: ErrorCode; message: string; details?: ErrorDetail[] } & Record<string, unknown>;
}

export function errorBody(
  code: ErrorCode,
  message: string,
  details?: ErrorDetail[],
  extra?: Record<string, unknown>,
): ErrorBody {
  return { error: { ...extra, code, message, ...(details?.length ? { details } : {}) } };
}
