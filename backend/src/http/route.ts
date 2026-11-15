import type { Express, RequestHandler } from 'express';
import { isAuthzMiddleware, isPublicAccess, type RouteAccess } from '../authz/route-access.js';

export type HttpMethod = 'get' | 'post' | 'put' | 'patch' | 'delete';

/**
 * A route as modules declare it. Paths are full Express paths (e.g. `/v1/accounts/:id`) and
 * must match shared/openapi.yaml (checked by tests/contract.test.ts).
 */
export interface RouteDef {
  readonly method: HttpMethod;
  readonly path: string;
  readonly access: RouteAccess;
  readonly handlers: readonly RequestHandler[];
}

export function defineRoute(def: RouteDef): RouteDef {
  return def;
}

/** Mounts routes, putting the authz middleware in front of the handlers. */
export function mountRoutes(app: Express, routes: readonly RouteDef[]): void {
  for (const route of routes) {
    if (isAuthzMiddleware(route.access)) {
      app[route.method](route.path, route.access, ...route.handlers);
    } else if (isPublicAccess(route.access)) {
      app[route.method](route.path, ...route.handlers);
    } else {
      throw new Error(
        `Route ${route.method.toUpperCase()} ${route.path} has no valid access policy`,
      );
    }
  }
}
