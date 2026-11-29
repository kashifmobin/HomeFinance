import { pino, type Logger, type LevelWithSilent } from 'pino';

/**
 * Paths that must never reach logs: credentials, OTPs, free text and amounts.
 * See CLAUDE.md "Never log tokens, OTPs, note text, message text or amounts tied to an identity".
 */
export const REDACT_PATHS = [
  'req.headers.authorization',
  'req.headers.cookie',
  'req.headers["idempotency-key"]',
  'res.headers["set-cookie"]',
  '*.password',
  '*.otp',
  '*.code',
  '*.token',
  '*.accessToken',
  '*.refreshToken',
  '*.idToken',
  '*.amount',
  '*.amountMinor',
  '*.note',
  '*.text',
  '*.message_text',
];

export function createLogger(level: LevelWithSilent, pretty = false): Logger {
  return pino({
    level,
    redact: { paths: REDACT_PATHS, censor: '[redacted]' },
    ...(pretty ? { transport: { target: 'pino-pretty', options: { colorize: true } } } : {}),
  });
}
