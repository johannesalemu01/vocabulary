import type { z } from 'zod';
import { AppError } from '../../lib/errors.js';

/** Parses request input with a Zod schema, turning failures into a 400 with per-field details. */
export function parseInput<Schema extends z.ZodType>(schema: Schema, input: unknown): z.output<Schema> {
  const result = schema.safeParse(input);
  if (result.success) return result.data;
  throw AppError.badRequest(
    'Invalid request',
    result.error.issues.map((issue) => ({ path: issue.path.join('.') || '(root)', message: issue.message })),
  );
}
