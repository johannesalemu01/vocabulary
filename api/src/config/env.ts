import { existsSync } from 'node:fs';
import { z } from 'zod';

const blankToUndefined = (value: unknown): unknown =>
  typeof value === 'string' && value.trim() === '' ? undefined : value;

const optionalString = z.preprocess(blankToUndefined, z.string().trim().optional());

const intWithDefault = (fallback: number, min = 0) =>
  z.preprocess(blankToUndefined, z.coerce.number().int().min(min).default(fallback));

const boolWithDefault = (fallback: boolean) =>
  z.preprocess((value) => {
    const v = blankToUndefined(value);
    if (v === undefined) return undefined;
    return ['true', '1', 'yes', 'on'].includes(String(v).toLowerCase());
  }, z.boolean().default(fallback));

const csv = z.preprocess(
  (value) =>
    typeof value === 'string'
      ? value
          .split(',')
          .map((part) => part.trim())
          .filter(Boolean)
      : [],
  z.array(z.string()),
);

const envSchema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: intWithDefault(3000, 1),
    LOG_LEVEL: z
      .enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent'])
      .default('info'),
    PUBLIC_BASE_URL: z.url().default('http://localhost:3000'),
    TRUST_PROXY: intWithDefault(0),

    DATABASE_URL: z.string().min(1, 'DATABASE_URL is required'),

    WORDNIK_API_KEY: optionalString,
    MW_LEARNERS_API_KEY: optionalString,
    MW_COLLEGIATE_API_KEY: optionalString,

    BUDGET_TOTAL_PER_DAY: intWithDefault(20),
    BUDGET_WORDNIK_PER_DAY: intWithDefault(6),
    BUDGET_MW_PER_DAY: intWithDefault(8),
    BUDGET_FREE_DICTIONARY_PER_DAY: intWithDefault(6),
    // Dictionary searches have their own allowance (MW's free keys allow 1,000 calls a day each).
    LOOKUP_BUDGET_TOTAL_PER_DAY: intWithDefault(700),
    LOOKUP_BUDGET_MW_PER_DAY: intWithDefault(400),
    LOOKUP_BUDGET_FREE_DICTIONARY_PER_DAY: intWithDefault(300),
    LOOKUP_RATE_LIMIT_MAX: intWithDefault(30, 1),
    HTTP_TIMEOUT_MS: intWithDefault(8000, 500),
    HTTP_MAX_RETRIES: intWithDefault(2),

    DAILY_JOB_CRON: z.string().default('5 0 * * *'),
    DAILY_JOB_ENABLED: boolWithDefault(true),
    RUN_CATCH_UP_ON_BOOT: boolWithDefault(true),

    ADMIN_TOKEN: optionalString.refine(
      (token) => token === undefined || token.length >= 24,
      'ADMIN_TOKEN must be at least 24 characters',
    ),

    CORS_ORIGINS: csv,
    RATE_LIMIT_WINDOW_MS: intWithDefault(60_000, 1000),
    RATE_LIMIT_MAX: intWithDefault(120, 1),

    STORAGE_DRIVER: z.enum(['local', 's3']).default('local'),
    LOCAL_STORAGE_DIR: z.string().default('./storage'),
    S3_BUCKET: optionalString,
    S3_REGION: z.preprocess(blankToUndefined, z.string().default('auto')),
    S3_ENDPOINT: optionalString,
    S3_ACCESS_KEY_ID: optionalString,
    S3_SECRET_ACCESS_KEY: optionalString,
    S3_PUBLIC_BASE_URL: optionalString,
  })
  .superRefine((env, ctx) => {
    if (env.STORAGE_DRIVER !== 's3') return;
    for (const key of [
      'S3_BUCKET',
      'S3_ACCESS_KEY_ID',
      'S3_SECRET_ACCESS_KEY',
      'S3_PUBLIC_BASE_URL',
    ] as const) {
      if (!env[key]) {
        ctx.addIssue({ code: 'custom', path: [key], message: `${key} is required when STORAGE_DRIVER=s3` });
      }
    }
  });

export type Env = z.infer<typeof envSchema>;

export function parseEnv(source: NodeJS.ProcessEnv): Env {
  const result = envSchema.safeParse(source);
  if (!result.success) {
    const problems = result.error.issues
      .map((issue) => `  - ${issue.path.join('.') || '(root)'}: ${issue.message}`)
      .join('\n');
    throw new Error(`Invalid environment configuration:\n${problems}`);
  }
  return result.data;
}

let cached: Env | undefined;

/** Loads `.env` (if present) once and returns the validated config. */
export function loadEnv(): Env {
  if (cached) return cached;
  if (existsSync('.env')) process.loadEnvFile('.env');
  cached = parseEnv(process.env);
  return cached;
}
