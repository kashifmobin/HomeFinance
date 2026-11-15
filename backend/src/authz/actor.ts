import type { Request } from 'express';
import { HttpError } from '../utils/http-error.js';

/** Who is making the request. Resolved only by src/authz middleware. */
export interface Actor {
  userId: string;
  sessionId: string;
}

declare module 'express-serve-static-core' {
  interface Request {
    actor?: Actor;
  }
}

/** For handlers behind requireUser. A missing actor is a wiring bug, not a client error. */
export function getActor(req: Request): Actor {
  if (!req.actor) {
    throw new HttpError(500, 'internal_error', 'Route is missing its authorization middleware');
  }
  return req.actor;
}
