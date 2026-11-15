import { describe, expect, it } from 'vitest';
import { loadConfig } from '../src/config/env.js';

const base = { DATABASE_URL: 'postgresql://u:secret@localhost:5432/db' };

describe('loadConfig', () => {
  it('applies defaults', () => {
    const c = loadConfig(base);
    expect(c).toEqual({
      nodeEnv: 'development',
      port: 3000,
      logLevel: 'info',
      databaseUrl: base.DATABASE_URL,
      corsOrigins: [],
    });
  });

  it('parses CORS origins as a trimmed list', () => {
    const c = loadConfig({ ...base, CORS_ORIGINS: ' http://a.test , ,http://b.test' });
    expect(c.corsOrigins).toEqual(['http://a.test', 'http://b.test']);
  });

  it('rejects a missing or non-postgres DATABASE_URL', () => {
    expect(() => loadConfig({})).toThrow(/DATABASE_URL/);
    expect(() => loadConfig({ DATABASE_URL: 'mysql://x' })).toThrow(/DATABASE_URL/);
  });

  it('never puts secret values in the error message', () => {
    expect(() => loadConfig({ ...base, PORT: 'not-a-port' })).toThrow(/PORT/);
    try {
      loadConfig({ ...base, PORT: 'not-a-port' });
    } catch (err) {
      expect(String(err)).not.toContain('secret');
    }
  });
});
