import { createApp, type AppDeps, type BuiltApp } from '../src/app.js';
import { createLogger } from '../src/utils/logger.js';

export function buildTestApp(overrides: Partial<AppDeps> = {}): BuiltApp {
  return createApp({
    config: { corsOrigins: [], nodeEnv: 'test' },
    logger: createLogger('silent'),
    checkDatabase: () => Promise.resolve(),
    ...overrides,
  });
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
