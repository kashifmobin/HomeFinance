import { randomUUID } from 'node:crypto';
import { SignJWT, createLocalJWKSet, exportJWK, generateKeyPair } from 'jose';
import { createApp, type AppDeps, type BuiltApp } from '../src/app.js';
import { createPrisma, type Db } from '../src/db/prisma.js';
import { createGoogleVerifier } from '../src/modules/auth/google.js';
import { TokenService } from '../src/modules/auth/tokens.js';
import { createLogger } from '../src/utils/logger.js';
import { MemoryMailer } from '../src/utils/mailer.js';

export const TEST_OTP_PEPPER = 'test-pepper-0123456789abcdefghijklmnop';
export const TEST_GOOGLE_CLIENT_ID = 'test-client.apps.googleusercontent.com';

// One ES256 key pair for access tokens and one RS256 "Google" key per test run.
const accessKeys = await generateKeyPair('ES256');
export const testTokens = new TokenService({ ...accessKeys, keyId: 'test-1' });

const googleKeys = await generateKeyPair('RS256');
const googleJwk = { ...(await exportJWK(googleKeys.publicKey)), kid: 'g-test', alg: 'RS256' };
export const testGoogleVerifier = createGoogleVerifier(
  [TEST_GOOGLE_CLIENT_ID],
  createLocalJWKSet({ keys: [googleJwk] }),
);

/** Signs a token shaped like a Google ID token with the test key. */
export async function googleIdToken(
  claims: { sub?: string; email?: string; email_verified?: boolean },
  opts: { audience?: string; issuer?: string; expiresIn?: string } = {},
): Promise<string> {
  return new SignJWT({ email_verified: true, ...claims })
    .setProtectedHeader({ alg: 'RS256', kid: 'g-test' })
    .setSubject(claims.sub ?? randomUUID())
    .setIssuer(opts.issuer ?? 'https://accounts.google.com')
    .setAudience(opts.audience ?? TEST_GOOGLE_CLIENT_ID)
    .setIssuedAt()
    .setExpirationTime(opts.expiresIn ?? '5m')
    .sign(googleKeys.privateKey);
}

let sharedDb: Db | undefined;

/** Prisma client for the test database. Connects lazily, so unit tests don't need Postgres. */
export function testDb(): Db {
  sharedDb ??= createPrisma(
    process.env.TEST_DATABASE_URL ?? 'postgresql://unused:unused@localhost:5432/unused',
  );
  return sharedDb;
}

export interface TestApp extends BuiltApp {
  mailer: MemoryMailer;
}

export function buildTestApp(
  overrides: Partial<Omit<AppDeps, 'auth'>> & { auth?: Partial<AppDeps['auth']> } = {},
): TestApp {
  const mailer = new MemoryMailer();
  const { auth, ...rest } = overrides;
  const built = createApp({
    config: { corsOrigins: [], nodeEnv: 'test' },
    logger: createLogger('silent'),
    db: testDb(),
    checkDatabase: () => Promise.resolve(),
    ...rest,
    auth: {
      tokens: testTokens,
      mailer,
      otpPepper: TEST_OTP_PEPPER,
      google: testGoogleVerifier,
      rateLimits: { otpRequest: 1000, otpVerify: 1000, google: 1000, refresh: 1000 },
      ...auth,
    },
  });
  return { ...built, mailer: (auth?.mailer as MemoryMailer | undefined) ?? mailer };
}

export function requireTestDatabaseUrl(): string {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) {
    throw new Error(
      'TEST_DATABASE_URL is not set. Copy backend/.env.example to backend/.env and fill in ' +
        'the home_ledger password (databases come from setup/create-local-db.ps1).',
    );
  }
  return url;
}

/**
 * Empties user data between DB tests. Keeps the default (system) categories the migration
 * seeded: `TRUNCATE profiles CASCADE` would wipe the whole categories table.
 */
export async function resetDatabase(db: Db): Promise<void> {
  await db.$transaction([
    db.$executeRawUnsafe(
      'TRUNCATE budgets, transaction_tags, transactions, accounts, audit_log, refresh_tokens, sessions, devices, otp_codes',
    ),
    db.$executeRawUnsafe('DELETE FROM categories WHERE NOT is_system'),
    db.$executeRawUnsafe('DELETE FROM profiles WHERE managed_by IS NOT NULL'),
    db.$executeRawUnsafe('DELETE FROM profiles'),
    db.$executeRawUnsafe('DELETE FROM users'),
  ]);
}

export function testDevice(overrides: Partial<{ deviceId: string; platform: string }> = {}) {
  return { deviceId: randomUUID(), platform: 'android', appVersion: '0.1.0', ...overrides };
}
