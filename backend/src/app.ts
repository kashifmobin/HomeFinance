import { randomUUID } from 'node:crypto';
import express, { type Express } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { rateLimit } from 'express-rate-limit';
import { pinoHttp } from 'pino-http';
import type { Logger } from 'pino';
import type { Config } from './config/env.js';
import { mountRoutes, type RouteDef } from './http/route.js';
import { errorHandler, notFoundHandler } from './middleware/error-handler.js';
import { healthRoutes } from './modules/health/routes.js';
import { createRequireUser } from './authz/require-user.js';
import type { Db } from './db/prisma.js';
import type { GoogleVerifier } from './modules/auth/google.js';
import {
  DEFAULT_AUTH_RATE_LIMITS,
  authRoutes,
  type AuthRateLimits,
} from './modules/auth/routes.js';
import { AuthService } from './modules/auth/service.js';
import type { TokenService } from './modules/auth/tokens.js';
import { meRoutes } from './modules/me/routes.js';
import { MeService } from './modules/me/service.js';
import type { Mailer } from './utils/mailer.js';
import { bigintJsonReplacer } from './utils/money.js';

export interface AppDeps {
  config: Pick<Config, 'corsOrigins' | 'nodeEnv'>;
  logger: Logger;
  db: Db;
  checkDatabase: () => Promise<void>;
  auth: {
    tokens: TokenService;
    mailer: Mailer;
    otpPepper: string;
    /** null when GOOGLE_CLIENT_IDS is empty (Google sign-in disabled) */
    google: GoogleVerifier | null;
    rateLimits?: Partial<AuthRateLimits>;
  };
}

export interface BuiltApp {
  app: Express;
  /** Every route mounted on the app; used by the authz-coverage and contract tests. */
  routes: readonly RouteDef[];
}

const REQUEST_ID_PATTERN = /^[A-Za-z0-9-]{8,64}$/;
const JSON_BODY_LIMIT = '100kb';

export function createApp(deps: AppDeps): BuiltApp {
  const app = express();
  app.disable('x-powered-by');
  app.set('json replacer', bigintJsonReplacer);

  app.use(
    pinoHttp({
      logger: deps.logger,
      genReqId: (req, res) => {
        const incoming = req.headers['x-request-id'];
        const id =
          typeof incoming === 'string' && REQUEST_ID_PATTERN.test(incoming)
            ? incoming
            : randomUUID();
        res.setHeader('x-request-id', id);
        return id;
      },
      // Log method and path only: no headers, no query string, no body.
      serializers: {
        req: (req: { id: string; method: string; url: string }) => ({
          id: req.id,
          method: req.method,
          path: req.url.split('?')[0],
        }),
        res: (res: { statusCode: number }) => ({ statusCode: res.statusCode }),
      },
    }),
  );
  app.use(helmet());
  app.use(cors({ origin: deps.config.corsOrigins.length > 0 ? deps.config.corsOrigins : false }));
  app.use(
    rateLimit({
      windowMs: 60_000,
      limit: 300,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      handler: (_req, res) => {
        res.status(429).json({ error: { code: 'rate_limited', message: 'Too many requests' } });
      },
    }),
  );
  app.use(express.json({ limit: JSON_BODY_LIMIT }));

  const requireUser = createRequireUser(deps.auth.tokens, deps.db);
  const authService = new AuthService({
    db: deps.db,
    tokens: deps.auth.tokens,
    mailer: deps.auth.mailer,
    otpPepper: deps.auth.otpPepper,
    google: deps.auth.google,
    logger: deps.logger,
  });

  const routes: RouteDef[] = [
    ...healthRoutes({ checkDatabase: deps.checkDatabase }),
    ...authRoutes({
      service: authService,
      requireUser,
      limits: { ...DEFAULT_AUTH_RATE_LIMITS, ...deps.auth.rateLimits },
    }),
    ...meRoutes({ service: new MeService(deps.db), requireUser }),
  ];
  mountRoutes(app, routes);

  app.use(notFoundHandler);
  app.use(errorHandler);

  return { app, routes };
}
