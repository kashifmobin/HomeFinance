import { describe, expect, it } from 'vitest';
import { loadConfig } from '../src/config/env.js';

const base = {
  DATABASE_URL: 'postgresql://u:secret@localhost:5432/db',
  OTP_PEPPER: 'p'.repeat(32),
  SMTP_HOST: 'smtp.example.com',
  SMTP_USER: 'mailer@example.com',
  SMTP_PASS: 'smtp-secret',
  MAIL_FROM: 'Home Ledger <mailer@example.com>',
};

describe('loadConfig', () => {
  it('applies defaults', () => {
    const c = loadConfig(base);
    expect(c).toMatchObject({
      nodeEnv: 'development',
      port: 3000,
      logLevel: 'info',
      databaseUrl: base.DATABASE_URL,
      corsOrigins: [],
      jwt: {
        privateKeyPath: '.keys/jwt-private.pem',
        publicKeyPath: '.keys/jwt-public.pem',
        keyId: 'dev-1',
      },
      smtp: { host: 'smtp.example.com', port: 587, secure: false },
      googleClientIds: [],
    });
  });

  it('parses comma lists (CORS origins, Google client IDs)', () => {
    const c = loadConfig({
      ...base,
      CORS_ORIGINS: ' http://a.test , ,http://b.test',
      GOOGLE_CLIENT_IDS: 'android.apps.googleusercontent.com,web.apps.googleusercontent.com',
    });
    expect(c.corsOrigins).toEqual(['http://a.test', 'http://b.test']);
    expect(c.googleClientIds).toHaveLength(2);
  });

  it('rejects a missing or non-postgres DATABASE_URL', () => {
    expect(() => loadConfig({ ...base, DATABASE_URL: '' })).toThrow(/DATABASE_URL/);
    expect(() => loadConfig({ ...base, DATABASE_URL: 'mysql://x' })).toThrow(/DATABASE_URL/);
  });

  it('requires a long OTP pepper and SMTP settings', () => {
    expect(() => loadConfig({ ...base, OTP_PEPPER: 'short' })).toThrow(/OTP_PEPPER/);
    const { SMTP_HOST: _h, ...noHost } = base;
    expect(() => loadConfig(noHost)).toThrow(/SMTP_HOST/);
    const { SMTP_PASS: _p, ...noPass } = base;
    expect(() => loadConfig(noPass)).toThrow(/SMTP_PASS/);
  });

  it('never puts secret values in the error message', () => {
    try {
      loadConfig({ ...base, PORT: 'not-a-port', OTP_PEPPER: 'tiny-secret' });
      expect.unreachable();
    } catch (err) {
      expect(String(err)).toMatch(/PORT/);
      for (const secret of ['secret@', 'tiny-secret', 'smtp-secret']) {
        expect(String(err)).not.toContain(secret);
      }
    }
  });
});
