import type { RequestHandler } from 'express';

/**
 * Every route must declare how it is authorized. There is no default: a route without an
 * `access` value cannot be registered, and tests/authz-coverage.test.ts fails if any route
 * on the app bypasses the registry. All permission logic lives in src/authz (CLAUDE.md).
 */

const AUTHZ_BRAND: unique symbol = Symbol('home-ledger.authz');

/** A route that needs no actor (health checks, OTP request). The reason is required. */
export interface PublicAccess {
  readonly kind: 'public';
  readonly reason: string;
}

/** Middleware created by src/authz that resolves the actor and enforces a policy. */
export type AuthzMiddleware = RequestHandler & { readonly [AUTHZ_BRAND]: true };

export type RouteAccess = PublicAccess | AuthzMiddleware;

export function publicAccess(reason: string): PublicAccess {
  if (reason.trim().length === 0) {
    throw new Error('publicAccess() needs a reason');
  }
  return { kind: 'public', reason };
}

/** Brands a policy middleware. Only src/authz should call this. */
export function defineAuthz(handler: RequestHandler): AuthzMiddleware {
  return Object.assign(handler, { [AUTHZ_BRAND]: true as const });
}

export function isAuthzMiddleware(value: unknown): value is AuthzMiddleware {
  return typeof value === 'function' && (value as Partial<AuthzMiddleware>)[AUTHZ_BRAND] === true;
}

export function isPublicAccess(value: unknown): value is PublicAccess {
  if (typeof value !== 'object' || value === null) return false;
  const v = value as { kind?: unknown; reason?: unknown };
  return v.kind === 'public' && typeof v.reason === 'string' && v.reason.trim().length > 0;
}
