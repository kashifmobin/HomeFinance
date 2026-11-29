import type { Request, RequestHandler } from 'express';
import { rateLimit } from 'express-rate-limit';
import { getActor } from '../../authz/actor.js';
import { publicAccess, type AuthzMiddleware } from '../../authz/route-access.js';
import { defineRoute, type RouteDef } from '../../http/route.js';
import {
  googleSignInSchema,
  otpRequestSchema,
  otpVerifySchema,
  refreshSchema,
  sessionIdParamsSchema,
} from './schema.js';
import type { AuthService, RequestContext } from './service.js';

/** Requests per IP per 15 minutes. Per-email limits are enforced in the service. */
export interface AuthRateLimits {
  otpRequest: number;
  otpVerify: number;
  google: number;
  refresh: number;
}

export const DEFAULT_AUTH_RATE_LIMITS: AuthRateLimits = {
  otpRequest: 10,
  otpVerify: 30,
  google: 30,
  refresh: 60,
};

function perIpLimit(limit: number): RequestHandler {
  return rateLimit({
    windowMs: 15 * 60 * 1000,
    limit,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
    handler: (_req, res) => {
      res.status(429).json({ error: { code: 'rate_limited', message: 'Too many requests' } });
    },
  });
}

function context(req: Request): RequestContext {
  return { ip: req.ip, userAgent: req.get('user-agent')?.slice(0, 256) };
}

export function authRoutes(d: {
  service: AuthService;
  requireUser: AuthzMiddleware;
  limits: AuthRateLimits;
}): RouteDef[] {
  const { service } = d;
  return [
    defineRoute({
      method: 'post',
      path: '/v1/auth/otp/request',
      access: publicAccess('Starts sign-in; the caller has no session yet'),
      handlers: [
        perIpLimit(d.limits.otpRequest),
        async (req, res) => {
          const { email } = otpRequestSchema.parse(req.body);
          await service.requestOtp(email);
          res.status(202).json({ status: 'accepted' });
        },
      ],
    }),
    defineRoute({
      method: 'post',
      path: '/v1/auth/otp/verify',
      access: publicAccess('Completes sign-in with an emailed code'),
      handlers: [
        perIpLimit(d.limits.otpVerify),
        async (req, res) => {
          res.json(await service.verifyOtp(otpVerifySchema.parse(req.body), context(req)));
        },
      ],
    }),
    defineRoute({
      method: 'post',
      path: '/v1/auth/google',
      access: publicAccess('Completes sign-in with a Google ID token'),
      handlers: [
        perIpLimit(d.limits.google),
        async (req, res) => {
          res.json(
            await service.signInWithGoogle(googleSignInSchema.parse(req.body), context(req)),
          );
        },
      ],
    }),
    defineRoute({
      method: 'post',
      path: '/v1/auth/refresh',
      access: publicAccess('Authenticated by the refresh token in the body, not an access token'),
      handlers: [
        perIpLimit(d.limits.refresh),
        async (req, res) => {
          const { refreshToken } = refreshSchema.parse(req.body);
          res.json(await service.refresh(refreshToken, context(req)));
        },
      ],
    }),
    defineRoute({
      method: 'post',
      path: '/v1/auth/logout',
      access: d.requireUser,
      handlers: [
        async (req, res) => {
          await service.logout(getActor(req), context(req));
          res.status(204).end();
        },
      ],
    }),
    defineRoute({
      method: 'get',
      path: '/v1/auth/sessions',
      access: d.requireUser,
      handlers: [
        async (req, res) => {
          res.json({ sessions: await service.listSessions(getActor(req)) });
        },
      ],
    }),
    defineRoute({
      method: 'delete',
      path: '/v1/auth/sessions/:id',
      access: d.requireUser,
      handlers: [
        async (req, res) => {
          const { id } = sessionIdParamsSchema.parse(req.params);
          await service.revokeSession(getActor(req), id, context(req));
          res.status(204).end();
        },
      ],
    }),
  ];
}
