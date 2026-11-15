import { createRemoteJWKSet, errors as joseErrors, jwtVerify, type JWTVerifyGetKey } from 'jose';
import { HttpError } from '../../utils/http-error.js';

const GOOGLE_JWKS_URL = 'https://www.googleapis.com/oauth2/v3/certs';
const GOOGLE_ISSUERS = ['https://accounts.google.com', 'accounts.google.com'];

export interface GoogleIdentity {
  sub: string;
  email: string;
  emailVerified: boolean;
}

export interface GoogleVerifier {
  verify(idToken: string): Promise<GoogleIdentity>;
}

/**
 * Verifies a Google ID token: signature (Google's keys), issuer, audience (our client IDs)
 * and expiry. `getKey` is injectable so tests can use a local key set.
 */
export function createGoogleVerifier(
  clientIds: readonly string[],
  getKey: JWTVerifyGetKey = createRemoteJWKSet(new URL(GOOGLE_JWKS_URL)),
): GoogleVerifier {
  return {
    async verify(idToken) {
      try {
        const { payload } = await jwtVerify(idToken, getKey, {
          issuer: GOOGLE_ISSUERS,
          audience: [...clientIds],
          algorithms: ['RS256'],
        });
        if (typeof payload.sub !== 'string' || typeof payload.email !== 'string') {
          throw new HttpError(401, 'invalid_google_token', 'Google sign-in failed');
        }
        return {
          sub: payload.sub,
          email: payload.email,
          emailVerified: payload.email_verified === true,
        };
      } catch (err) {
        if (err instanceof HttpError) throw err;
        if (err instanceof joseErrors.JOSEError) {
          throw new HttpError(401, 'invalid_google_token', 'Google sign-in failed');
        }
        throw err;
      }
    },
  };
}
