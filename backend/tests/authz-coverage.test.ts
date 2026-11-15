import express from 'express';
import { describe, expect, it } from 'vitest';
import { isAuthzMiddleware, isPublicAccess, type RouteAccess } from '../src/authz/route-access.js';
import { mountRoutes } from '../src/http/route.js';
import { buildTestApp } from './helpers.js';

interface RouteLayer {
  route?: { path: string; methods: Record<string, boolean> };
}

/** Lists `METHOD path` for every route Express actually has, however it was added. */
function mountedRoutes(app: express.Express): string[] {
  const stack = (app as unknown as { router: { stack: RouteLayer[] } }).router.stack;
  return stack.flatMap((layer) =>
    layer.route
      ? Object.keys(layer.route.methods)
          .filter((m) => m !== '_all')
          .map((m) => `${m.toUpperCase()} ${layer.route?.path ?? ''}`)
      : [],
  );
}

describe('authorization coverage (default deny)', () => {
  const { app, routes } = buildTestApp();

  it('has routes to check', () => {
    expect(routes.length).toBeGreaterThan(0);
  });

  it.each(routes.map((r) => [`${r.method.toUpperCase()} ${r.path}`, r.access] as const))(
    '%s declares an authz policy or an explicit public reason',
    (_name, access) => {
      expect(isAuthzMiddleware(access) || isPublicAccess(access)).toBe(true);
    },
  );

  it('every route mounted on the app went through the registry', () => {
    const registered = new Set(routes.map((r) => `${r.method.toUpperCase()} ${r.path}`));
    const unregistered = mountedRoutes(app).filter((r) => !registered.has(r));
    expect(unregistered).toEqual([]);
  });

  it('refuses to mount a route without a valid policy', () => {
    const bare = express();
    expect(() => {
      mountRoutes(bare, [
        {
          method: 'get',
          path: '/x',
          access: { kind: 'public', reason: '  ' } as RouteAccess,
          handlers: [],
        },
      ]);
    }).toThrow(/no valid access policy/);
    expect(() => {
      mountRoutes(bare, [
        {
          method: 'get',
          path: '/y',
          access: (() => undefined) as unknown as RouteAccess,
          handlers: [],
        },
      ]);
    }).toThrow(/no valid access policy/);
  });
});
