import type { ErrorRequestHandler, RequestHandler } from 'express';
import { AppError, errorBody } from '../../lib/errors.js';
import type { Logger } from '../../lib/logger.js';

export const notFoundHandler: RequestHandler = (req, res) => {
  res.status(404).json(errorBody('NOT_FOUND', `No route for ${req.method} ${req.path}`));
};

export function errorHandler(logger: Logger): ErrorRequestHandler {
  return (error, req, res, _next) => {
    if (error instanceof AppError) {
      res.status(error.status).json(errorBody(error.code, error.message, error.details, error.extra));
      return;
    }
    // Malformed JSON bodies from express.json()
    if (error instanceof SyntaxError && 'body' in error) {
      res.status(400).json(errorBody('BAD_REQUEST', 'Malformed JSON body'));
      return;
    }
    // Client errors raised by Express internals (e.g. express.static for missing or forbidden paths).
    const { status: rawStatus, statusCode } = error as { status?: unknown; statusCode?: unknown };
    const status = typeof rawStatus === 'number' ? rawStatus : typeof statusCode === 'number' ? statusCode : null;
    if (status !== null && status >= 400 && status < 500) {
      // 403 from a path-traversal attempt is reported as 404 so it reveals nothing.
      if (status === 403 || status === 404) res.status(404).json(errorBody('NOT_FOUND', 'Not found'));
      else res.status(status).json(errorBody('BAD_REQUEST', 'Bad request'));
      return;
    }
    logger.error({ err: error, method: req.method, path: req.path }, 'unhandled error');
    res.status(500).json(errorBody('INTERNAL_ERROR', 'Something went wrong'));
  };
}
