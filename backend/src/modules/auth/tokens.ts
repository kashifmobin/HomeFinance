import { createHash, randomBytes } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import {
  SignJWT,
  errors as joseErrors,
  importPKCS8,
  importSPKI,
  jwtVerify,
  type CryptoKey,
} from 'jose';
import { HttpError } from '../../utils/http-error.js';

export const ACCESS_TOKEN_TTL_MS = 15 * 60 * 1000;
export const REFRESH_TOKEN_TTL_MS = 30 * 24 * 60 * 60 * 1000;
export const SESSION_MAX_AGE_MS = 90 * 24 * 60 * 60 * 1000;

const ALG = 'ES256';
const ISSUER = 'home-ledger-api';
const AUDIENCE = 'home-ledger-app';

export interface SigningKeys {
  privateKey: CryptoKey;
  publicKey: CryptoKey;
  keyId: string;
}

export interface AccessClaims {
  userId: string;
  sessionId: string;
}

export async function loadSigningKeys(paths: {
  privateKeyPath: string;
  publicKeyPath: string;
  keyId: string;
}): Promise<SigningKeys> {
  let privatePem: string;
  let publicPem: string;
  try {
    [privatePem, publicPem] = await Promise.all([
      readFile(paths.privateKeyPath, 'utf8'),
      readFile(paths.publicKeyPath, 'utf8'),
    ]);
  } catch {
    throw new Error(
      `JWT keys not found at ${paths.privateKeyPath} / ${paths.publicKeyPath}. Run "npm run keys:generate".`,
    );
  }
  return {
    privateKey: await importPKCS8(privatePem, ALG),
    publicKey: await importSPKI(publicPem, ALG),
    keyId: paths.keyId,
  };
}

/** Short-lived access tokens (JWT). The `sid` claim ties a token to a revocable session. */
export class TokenService {
  constructor(private readonly keys: SigningKeys) {}

  async issueAccessToken(
    claims: AccessClaims,
    now = new Date(),
  ): Promise<{ token: string; expiresAt: Date }> {
    const expiresAt = new Date(now.getTime() + ACCESS_TOKEN_TTL_MS);
    const token = await new SignJWT({ sid: claims.sessionId })
      .setProtectedHeader({ alg: ALG, kid: this.keys.keyId, typ: 'JWT' })
      .setSubject(claims.userId)
      .setIssuer(ISSUER)
      .setAudience(AUDIENCE)
      .setIssuedAt(Math.floor(now.getTime() / 1000))
      .setExpirationTime(Math.floor(expiresAt.getTime() / 1000))
      .sign(this.keys.privateKey);
    return { token, expiresAt };
  }

  /** Verifies signature, issuer, audience and expiry. Throws 401 `invalid_token`. */
  async verifyAccessToken(token: string): Promise<AccessClaims> {
    try {
      const { payload } = await jwtVerify(token, this.keys.publicKey, {
        algorithms: [ALG],
        issuer: ISSUER,
        audience: AUDIENCE,
      });
      if (typeof payload.sub !== 'string' || typeof payload.sid !== 'string') {
        throw new HttpError(401, 'invalid_token', 'Access token is invalid');
      }
      return { userId: payload.sub, sessionId: payload.sid };
    } catch (err) {
      if (err instanceof HttpError) throw err;
      if (err instanceof joseErrors.JOSEError) {
        throw new HttpError(401, 'invalid_token', 'Access token is invalid or expired');
      }
      throw err;
    }
  }
}

/** Opaque refresh token: 256 bits of randomness, URL-safe. */
export function generateRefreshToken(): string {
  return randomBytes(32).toString('base64url');
}

/** Refresh tokens are high-entropy, so a fast hash is enough (no pepper or slow KDF needed). */
export function hashRefreshToken(token: string): string {
  return createHash('sha256').update(token).digest('hex');
}
