import { createHash, timingSafeEqual } from 'node:crypto';
import type { RequestHandler } from 'express';
import { AppError } from '../../lib/errors.js';

const digest = (value: string) => createHash('sha256').update(value).digest();

/** Requires `Authorization: Bearer <ADMIN_TOKEN>`; admin routes are disabled when no token is configured. */
export function requireAdmin(adminToken: string | undefined): RequestHandler {
  const expected = adminToken ? digest(adminToken) : null;
  return (req, _res, next) => {
    if (!expected) throw AppError.unavailable('Admin endpoints are disabled (ADMIN_TOKEN is not set)');
    const header = req.get('authorization') ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
    // Hashing first makes the comparison constant-time regardless of token length.
    if (!token || !timingSafeEqual(digest(token), expected)) throw AppError.unauthorized();
    next();
  };
}
