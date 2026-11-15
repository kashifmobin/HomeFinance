import type { ErrorRequestHandler, RequestHandler } from 'express';
import { ZodError } from 'zod';
import { HttpError } from '../utils/http-error.js';

interface BodyParserError {
  type?: string;
  status?: number;
}

function sendError(
  res: Parameters<ErrorRequestHandler>[2],
  status: number,
  code: string,
  message: string,
  fields?: Record<string, string>,
): void {
  res.status(status).json({ error: { code, message, ...(fields ? { fields } : {}) } });
}

export const notFoundHandler: RequestHandler = (_req, res) => {
  sendError(res, 404, 'not_found', 'Route not found');
};

/** Renders every error as `{ error: { code, message, fields? } }` and never leaks internals. */
export const errorHandler: ErrorRequestHandler = (err: unknown, req, res, _next) => {
  if (err instanceof HttpError) {
    sendError(res, err.status, err.code, err.message, err.fields);
    return;
  }
  if (err instanceof ZodError) {
    const fields: Record<string, string> = {};
    for (const issue of err.issues) {
      const key = issue.path.join('.') || '_';
      fields[key] ??= issue.message;
    }
    sendError(res, 400, 'validation_failed', 'Invalid input', fields);
    return;
  }
  const bp = err as BodyParserError;
  if (bp.type === 'entity.parse.failed') {
    sendError(res, 400, 'invalid_json', 'Request body is not valid JSON');
    return;
  }
  if (bp.type === 'entity.too.large') {
    sendError(res, 413, 'payload_too_large', 'Request body is too large');
    return;
  }
  req.log.error({ err }, 'unhandled error');
  sendError(res, 500, 'internal_error', 'Something went wrong');
};
