import type { Provider } from '../generated/prisma/enums.js';
import type { CallBudget } from './budget.js';
import { BudgetExceededError, ExternalApiError } from './errors.js';
import type { Logger } from './logger.js';

export interface HttpClientOptions {
  budget: CallBudget;
  logger: Logger;
  timeoutMs: number;
  maxRetries: number;
  /** Base delay for exponential backoff. */
  backoffBaseMs?: number;
  fetchImpl?: typeof fetch;
  sleep?: (ms: number) => Promise<void>;
}

export interface JsonResponse<T> {
  status: number;
  body: T | null;
}

export interface BinaryResponse {
  status: number;
  body: Buffer | null;
  contentType: string | null;
}

const USER_AGENT = 'WordDaily-API/0.1';
const MAX_RETRY_AFTER_MS = 10_000;

/** Hides API keys in URLs before they reach logs or error messages. */
export function redactUrl(url: string): string {
  return url.replace(/([?&](?:api_key|key)=)[^&]+/gi, '$1***');
}

function isRetryableStatus(status: number): boolean {
  return status === 429 || status >= 500;
}

/**
 * The only way the backend talks to external providers: every call gets a timeout,
 * retries with exponential backoff, a daily budget check and a structured log line.
 */
export class ExternalHttpClient {
  /** Number of attempts made through this client (including retries). */
  attempts = 0;

  private readonly fetchImpl: typeof fetch;
  private readonly sleep: (ms: number) => Promise<void>;
  private readonly backoffBaseMs: number;

  constructor(private readonly options: HttpClientOptions) {
    this.fetchImpl = options.fetchImpl ?? fetch;
    this.sleep = options.sleep ?? ((ms) => new Promise((resolve) => setTimeout(resolve, ms)));
    this.backoffBaseMs = options.backoffBaseMs ?? 500;
  }

  async getJson<T>(provider: Provider, url: string): Promise<JsonResponse<T>> {
    const response = await this.request(provider, url, 'application/json');
    const text = await response.text();
    if (!text) return { status: response.status, body: null };
    try {
      return { status: response.status, body: JSON.parse(text) as T };
    } catch {
      throw new ExternalApiError(provider, `Invalid JSON from ${redactUrl(url)}`, response.status);
    }
  }

  async getBinary(provider: Provider, url: string): Promise<BinaryResponse> {
    const response = await this.request(provider, url, '*/*');
    if (response.status === 404) return { status: 404, body: null, contentType: null };
    const body = Buffer.from(await response.arrayBuffer());
    return { status: response.status, body, contentType: response.headers.get('content-type') };
  }

  /** Resolves with any 2xx or 404 response; retries 429/5xx/network errors; throws otherwise. */
  private async request(provider: Provider, url: string, accept: string): Promise<Response> {
    const safeUrl = redactUrl(url);
    const { logger, maxRetries, timeoutMs, budget } = this.options;

    for (let attempt = 0; ; attempt++) {
      await budget.consume(provider);
      this.attempts++;
      const started = Date.now();
      let retryAfterMs: number | null = null;

      try {
        const response = await this.fetchImpl(url, {
          headers: { accept, 'user-agent': USER_AGENT },
          signal: AbortSignal.timeout(timeoutMs),
        });
        const durationMs = Date.now() - started;
        logger.info({ provider, url: safeUrl, status: response.status, durationMs, attempt }, 'external call');

        if (response.ok || response.status === 404) return response;

        if (!isRetryableStatus(response.status) || attempt >= maxRetries) {
          await response.body?.cancel();
          throw new ExternalApiError(provider, `HTTP ${response.status} from ${safeUrl}`, response.status);
        }
        retryAfterMs = parseRetryAfter(response.headers.get('retry-after'));
        await response.body?.cancel();
      } catch (error) {
        if (error instanceof ExternalApiError || error instanceof BudgetExceededError) throw error;
        const durationMs = Date.now() - started;
        const message = error instanceof Error ? error.message : String(error);
        logger.warn({ provider, url: safeUrl, durationMs, attempt, err: message }, 'external call failed');
        if (attempt >= maxRetries) {
          throw new ExternalApiError(provider, `Request to ${safeUrl} failed: ${message}`);
        }
      }

      const backoff = this.backoffBaseMs * 2 ** attempt + Math.floor(Math.random() * 100);
      await this.sleep(Math.min(retryAfterMs ?? backoff, MAX_RETRY_AFTER_MS));
    }
  }
}

function parseRetryAfter(header: string | null): number | null {
  if (!header) return null;
  const seconds = Number(header);
  if (Number.isFinite(seconds)) return Math.max(0, seconds * 1000);
  const date = Date.parse(header);
  return Number.isNaN(date) ? null : Math.max(0, date - Date.now());
}
