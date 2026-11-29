import 'dotenv/config';
import { createApp } from './app.js';
import { loadConfig } from './config/env.js';
import { createPrisma, pingDatabase } from './db/prisma.js';
import { createGoogleVerifier } from './modules/auth/google.js';
import { TokenService, loadSigningKeys } from './modules/auth/tokens.js';
import { createLogger } from './utils/logger.js';
import { createSmtpMailer } from './utils/mailer.js';

const config = loadConfig();
const logger = createLogger(config.logLevel, config.nodeEnv === 'development');
const db = createPrisma(config.databaseUrl);
const tokens = new TokenService(await loadSigningKeys(config.jwt));

if (config.googleClientIds.length === 0) {
  logger.warn('GOOGLE_CLIENT_IDS is empty: Google sign-in is disabled');
}

const { app } = createApp({
  config,
  logger,
  db,
  checkDatabase: () => pingDatabase(db),
  auth: {
    tokens,
    mailer: createSmtpMailer(config.smtp),
    otpPepper: config.otpPepper,
    google: config.googleClientIds.length > 0 ? createGoogleVerifier(config.googleClientIds) : null,
  },
});

const server = app.listen(config.port, () => {
  logger.info({ port: config.port, env: config.nodeEnv }, 'API listening');
});

let shuttingDown = false;
function shutdown(signal: string): void {
  if (shuttingDown) return;
  shuttingDown = true;
  logger.info({ signal }, 'shutting down');
  server.close(() => {
    db.$disconnect()
      .catch((err: unknown) => {
        logger.error({ err }, 'error disconnecting from database');
      })
      .finally(() => process.exit(0));
  });
  setTimeout(() => process.exit(1), 10_000).unref();
}

process.on('SIGINT', () => {
  shutdown('SIGINT');
});
process.on('SIGTERM', () => {
  shutdown('SIGTERM');
});
