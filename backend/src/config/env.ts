import { z } from 'zod';

const commaList = z
  .string()
  .default('')
  .transform((v) =>
    v
      .split(',')
      .map((s) => s.trim())
      .filter((s) => s.length > 0),
  );

const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().min(1).max(65535).default(3000),
  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),
  DATABASE_URL: z
    .string()
    .min(1, 'DATABASE_URL is required (see backend/.env.example)')
    .refine((v) => v.startsWith('postgresql://') || v.startsWith('postgres://'), {
      message: 'DATABASE_URL must be a postgresql:// URL',
    }),
  CORS_ORIGINS: commaList,

  // Access tokens (ES256). Generate with `npm run keys:generate`.
  JWT_PRIVATE_KEY_PATH: z.string().min(1).default('.keys/jwt-private.pem'),
  JWT_PUBLIC_KEY_PATH: z.string().min(1).default('.keys/jwt-public.pem'),
  JWT_KEY_ID: z.string().min(1).default('dev-1'),

  // Secret key for hashing sign-in codes. At least 32 characters of randomness.
  OTP_PEPPER: z.string().min(32, 'OTP_PEPPER must be at least 32 characters'),

  // Outgoing email (sign-in codes, security notices).
  SMTP_HOST: z.string().min(1, 'SMTP_HOST is required'),
  SMTP_PORT: z.coerce.number().int().min(1).max(65535).default(587),
  SMTP_SECURE: z
    .enum(['true', 'false'])
    .default('false')
    .transform((v) => v === 'true'),
  SMTP_USER: z.string().min(1, 'SMTP_USER is required'),
  SMTP_PASS: z.string().min(1, 'SMTP_PASS is required'),
  MAIL_FROM: z.string().min(3, 'MAIL_FROM is required, e.g. "Home Ledger <you@example.com>"'),

  // Google OAuth client IDs allowed as the ID token audience. Empty = Google sign-in disabled.
  GOOGLE_CLIENT_IDS: commaList,
});

export type Config = {
  nodeEnv: 'development' | 'test' | 'production';
  port: number;
  logLevel: z.infer<typeof envSchema>['LOG_LEVEL'];
  databaseUrl: string;
  corsOrigins: string[];
  jwt: { privateKeyPath: string; publicKeyPath: string; keyId: string };
  otpPepper: string;
  smtp: { host: string; port: number; secure: boolean; user: string; pass: string; from: string };
  googleClientIds: string[];
};

/** Parses and validates configuration. Throws with field names only, never values. */
export function loadConfig(env: NodeJS.ProcessEnv = process.env): Config {
  const parsed = envSchema.safeParse(env);
  if (!parsed.success) {
    const problems = parsed.error.issues.map((i) => `${i.path.join('.')}: ${i.message}`).join('; ');
    throw new Error(`Invalid configuration: ${problems}`);
  }
  const e = parsed.data;
  return {
    nodeEnv: e.NODE_ENV,
    port: e.PORT,
    logLevel: e.LOG_LEVEL,
    databaseUrl: e.DATABASE_URL,
    corsOrigins: e.CORS_ORIGINS,
    jwt: {
      privateKeyPath: e.JWT_PRIVATE_KEY_PATH,
      publicKeyPath: e.JWT_PUBLIC_KEY_PATH,
      keyId: e.JWT_KEY_ID,
    },
    otpPepper: e.OTP_PEPPER,
    smtp: {
      host: e.SMTP_HOST,
      port: e.SMTP_PORT,
      secure: e.SMTP_SECURE,
      user: e.SMTP_USER,
      pass: e.SMTP_PASS,
      from: e.MAIL_FROM,
    },
    googleClientIds: e.GOOGLE_CLIENT_IDS,
  };
}
