import { execSync } from 'node:child_process';
import 'dotenv/config';

/** Applies migrations to the test database once before the run (if one is configured). */
export default function setup(): void {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) return; // DB tests fail with a clear message in requireTestDatabaseUrl().
  execSync('npx prisma migrate deploy', {
    stdio: 'inherit',
    env: { ...process.env, DATABASE_URL: url },
  });
}
