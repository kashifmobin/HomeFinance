import { SignJWT, generateKeyPair } from 'jose';
import { describe, expect, it } from 'vitest';
import {
  generateOtpCode,
  hashOtpCode,
  normaliseEmail,
  otpCodeMatches,
} from '../src/modules/auth/otp.js';
import {
  TokenService,
  generateRefreshToken,
  hashRefreshToken,
} from '../src/modules/auth/tokens.js';
import { HttpError } from '../src/utils/http-error.js';
import { googleIdToken, testGoogleVerifier, testTokens } from './helpers.js';

describe('OTP codes', () => {
  it('are always 6 digits', () => {
    for (let i = 0; i < 200; i++) expect(generateOtpCode()).toMatch(/^[0-9]{6}$/);
  });

  it('hash with the pepper and contact, and compare in constant time', () => {
    const h = hashOtpCode('pepper-a'.repeat(4), 'a@x.test', '123456');
    expect(h).not.toContain('123456');
    expect(otpCodeMatches('pepper-a'.repeat(4), 'a@x.test', '123456', h)).toBe(true);
    expect(otpCodeMatches('pepper-a'.repeat(4), 'a@x.test', '123457', h)).toBe(false);
    expect(otpCodeMatches('pepper-a'.repeat(4), 'b@x.test', '123456', h)).toBe(false);
    expect(otpCodeMatches('pepper-b'.repeat(4), 'a@x.test', '123456', h)).toBe(false);
  });

  it('normalise emails', () => {
    expect(normaliseEmail('  Ali.Khan@Example.COM ')).toBe('ali.khan@example.com');
  });
});

describe('refresh tokens', () => {
  it('are random, URL-safe and stored only as a hash', () => {
    const a = generateRefreshToken();
    expect(a).toMatch(/^[A-Za-z0-9_-]{43}$/);
    expect(generateRefreshToken()).not.toBe(a);
    expect(hashRefreshToken(a)).toMatch(/^[0-9a-f]{64}$/);
    expect(hashRefreshToken(a)).not.toContain(a);
  });
});

describe('access tokens', () => {
  it('round-trip user and session ids', async () => {
    const { token, expiresAt } = await testTokens.issueAccessToken({
      userId: 'u1',
      sessionId: 's1',
    });
    expect(expiresAt.getTime() - Date.now()).toBeGreaterThan(14 * 60 * 1000);
    await expect(testTokens.verifyAccessToken(token)).resolves.toEqual({
      userId: 'u1',
      sessionId: 's1',
    });
  });

  it('reject expired tokens', async () => {
    const past = new Date(Date.now() - 60 * 60 * 1000);
    const { token } = await testTokens.issueAccessToken({ userId: 'u1', sessionId: 's1' }, past);
    await expect(testTokens.verifyAccessToken(token)).rejects.toMatchObject({
      status: 401,
      code: 'invalid_token',
    });
  });

  it('reject tokens signed by another key', async () => {
    const other = new TokenService({ ...(await generateKeyPair('ES256')), keyId: 'x' });
    const { token } = await other.issueAccessToken({ userId: 'u1', sessionId: 's1' });
    await expect(testTokens.verifyAccessToken(token)).rejects.toBeInstanceOf(HttpError);
  });

  it('reject alg=none and garbage', async () => {
    const unsigned = `${Buffer.from('{"alg":"none"}').toString('base64url')}.${Buffer.from('{"sub":"u1","sid":"s1"}').toString('base64url')}.`;
    await expect(testTokens.verifyAccessToken(unsigned)).rejects.toBeInstanceOf(HttpError);
    await expect(testTokens.verifyAccessToken('not-a-jwt')).rejects.toBeInstanceOf(HttpError);
  });
});

describe('Google ID token verification', () => {
  it('accepts a valid token', async () => {
    const token = await googleIdToken({ sub: 'g-1', email: 'a@gmail.test' });
    await expect(testGoogleVerifier.verify(token)).resolves.toEqual({
      sub: 'g-1',
      email: 'a@gmail.test',
      emailVerified: true,
    });
  });

  it.each([
    ['wrong audience', { audience: 'someone-else' }],
    ['wrong issuer', { issuer: 'https://evil.test' }],
    ['expired', { expiresIn: '-1m' }],
  ])('rejects a token with %s', async (_name, opts) => {
    const token = await googleIdToken({ email: 'a@gmail.test' }, opts);
    await expect(testGoogleVerifier.verify(token)).rejects.toMatchObject({
      code: 'invalid_google_token',
    });
  });

  it('rejects a token signed by a key Google did not publish', async () => {
    const rogue = await generateKeyPair('RS256');
    const token = await new SignJWT({ email: 'a@gmail.test', email_verified: true })
      .setProtectedHeader({ alg: 'RS256', kid: 'g-test' })
      .setSubject('g-1')
      .setIssuer('https://accounts.google.com')
      .setAudience('test-client.apps.googleusercontent.com')
      .setExpirationTime('5m')
      .sign(rogue.privateKey);
    await expect(testGoogleVerifier.verify(token)).rejects.toMatchObject({
      code: 'invalid_google_token',
    });
  });

  it('reports unverified emails', async () => {
    const token = await googleIdToken({ email: 'a@gmail.test', email_verified: false });
    await expect(testGoogleVerifier.verify(token)).resolves.toMatchObject({ emailVerified: false });
  });
});
