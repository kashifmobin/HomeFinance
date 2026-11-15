import { publicAccess } from '../../authz/route-access.js';
import { defineRoute, type RouteDef } from '../../http/route.js';

export interface HealthDeps {
  /** Resolves when the database answers; rejects otherwise. */
  checkDatabase: () => Promise<void>;
}

export function healthRoutes(deps: HealthDeps): RouteDef[] {
  return [
    defineRoute({
      method: 'get',
      path: '/healthz',
      access: publicAccess('Liveness probe; returns no user data'),
      handlers: [
        (_req, res) => {
          res.json({ status: 'ok' });
        },
      ],
    }),
    defineRoute({
      method: 'get',
      path: '/readyz',
      access: publicAccess('Readiness probe; returns no user data'),
      handlers: [
        async (req, res) => {
          try {
            await deps.checkDatabase();
            res.json({ status: 'ok' });
          } catch (err) {
            req.log.warn({ err }, 'readiness check failed');
            res.status(503).json({ status: 'unavailable' });
          }
        },
      ],
    }),
  ];
}
