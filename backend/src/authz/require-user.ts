import type { Db } from '../db/prisma.js';
import type { TokenService } from '../modules/auth/tokens.js';
import { HttpError } from '../utils/http-error.js';
import './actor.js';
import { defineAuthz, type AuthzMiddleware } from './route-access.js';

/**
 * Policy: a signed-in user with a live session. Verifies the access token, then checks in the
 * database that the session is not revoked or expired, so logout and token-reuse revocation take
 * effect immediately rather than when the 15-minute token expires.
 */
export function createRequireUser(tokens: TokenService, db: Db): AuthzMiddleware {
  return defineAuthz(async (req, _res, next) => {
    const header = req.headers.authorization;
    if (!header?.startsWith('Bearer ')) {
      throw new HttpError(401, 'unauthorized', 'Sign in required');
    }
    const claims = await tokens.verifyAccessToken(header.slice('Bearer '.length).trim());
    const session = await db.session.findFirst({
      where: {
        id: claims.sessionId,
        userId: claims.userId,
        revokedAt: null,
        expiresAt: { gt: new Date() },
        user: { status: { not: 'deleted' } },
      },
      select: { id: true },
    });
    if (!session) {
      throw new HttpError(401, 'session_revoked', 'Your session has ended. Sign in again.');
    }
    req.actor = { userId: claims.userId, sessionId: claims.sessionId };
    next();
  });
}
