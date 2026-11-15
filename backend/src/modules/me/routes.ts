import { getActor } from '../../authz/actor.js';
import type { AuthzMiddleware } from '../../authz/route-access.js';
import { defineRoute, type RouteDef } from '../../http/route.js';
import { mePatchSchema } from './schema.js';
import type { MeService } from './service.js';

export function meRoutes(d: { service: MeService; requireUser: AuthzMiddleware }): RouteDef[] {
  return [
    defineRoute({
      method: 'get',
      path: '/v1/me',
      access: d.requireUser,
      handlers: [
        async (req, res) => {
          res.json(await d.service.get(getActor(req).userId));
        },
      ],
    }),
    defineRoute({
      method: 'patch',
      path: '/v1/me',
      access: d.requireUser,
      handlers: [
        async (req, res) => {
          const patch = mePatchSchema.parse(req.body);
          res.json(await d.service.update(getActor(req).userId, patch));
        },
      ],
    }),
  ];
}
