import { Writable } from 'node:stream';
import type { Express } from 'express';
import { pino } from 'pino';
import request from 'supertest';
import { beforeAll, beforeEach, describe, expect, it } from 'vitest';
import type { AuthResponseDto, TokenPairDto } from '../../src/modules/auth/service.js';
import { REDACT_PATHS } from '../../src/utils/logger.js';
import type { MemoryMailer } from '../../src/utils/mailer.js';
import {
  buildTestApp,
  googleIdToken,
  requireTestDatabaseUrl,
  resetDatabase,
  testDb,
  testDevice,
  type TestApp,
} from '../helpers.js';

interface ErrorBody {
  error: { code: string };
}

const db = testDb();

function codeFrom(mailer: MemoryMailer, to: string): string {
  const text = mailer.lastTo(to)?.text ?? '';
  const match = /\b(\d{6})\b/.exec(text);
  if (!match?.[1]) throw new Error(`no code emailed to ${to}`);
  return match[1];
}

async function requestCode(t: TestApp, email: string): Promise<string> {
  const res = await request(t.app).post('/v1/auth/otp/request').send({ email });
  expect(res.status).toBe(202);
  return codeFrom(t.mailer, email.trim().toLowerCase());
}

async function signIn(t: TestApp, email: string, device = testDevice()): Promise<AuthResponseDto> {
  const code = await requestCode(t, email);
  const res = await request(t.app).post('/v1/auth/otp/verify').send({ email, code, device });
  expect(res.status).toBe(200);
  return res.body as AuthResponseDto;
}

function authed(app: Express, token: string) {
  return {
    get: (path: string) => request(app).get(path).set('authorization', `Bearer ${token}`),
    post: (path: string) => request(app).post(path).set('authorization', `Bearer ${token}`),
    patch: (path: string) => request(app).patch(path).set('authorization', `Bearer ${token}`),
    delete: (path: string) => request(app).delete(path).set('authorization', `Bearer ${token}`),
  };
}

/** Lets a resend happen without waiting 60 s: age the newest codes. */
async function ageCodes(minutes: number): Promise<void> {
  await db.$executeRaw`UPDATE otp_codes SET created_at = created_at - make_interval(mins => ${minutes})`;
}

beforeAll(() => {
  requireTestDatabaseUrl();
});

beforeEach(async () => {
  await resetDatabase(db);
});

describe('POST /v1/auth/otp/request', () => {
  it('emails a 6-digit code and stores only its hash', async () => {
    const t = buildTestApp();
    const code = await requestCode(t, '  Sara@Example.TEST ');
    const rows = await db.otpCode.findMany();
    expect(rows).toHaveLength(1);
    expect(rows[0]?.contact).toBe('sara@example.test');
    expect(rows[0]?.codeHash).not.toContain(code);
    expect(t.mailer.sent[0]?.text).toContain('آپ کا ہوم لیجر'); // bilingual email
  });

  it('answers the same for unknown and existing accounts', async () => {
    const t = buildTestApp();
    await signIn(t, 'known@example.test');
    await ageCodes(2);
    const known = await request(t.app)
      .post('/v1/auth/otp/request')
      .send({ email: 'known@example.test' });
    const unknown = await request(t.app)
      .post('/v1/auth/otp/request')
      .send({ email: 'new@example.test' });
    expect(known.status).toBe(202);
    expect(unknown.status).toBe(202);
    expect(known.body).toEqual(unknown.body);
  });

  it('throttles resends to one a minute and five an hour', async () => {
    const t = buildTestApp();
    await requestCode(t, 'a@example.test');
    const again = await request(t.app)
      .post('/v1/auth/otp/request')
      .send({ email: 'a@example.test' });
    expect(again.status).toBe(429);
    expect((again.body as ErrorBody).error.code).toBe('rate_limited');

    for (let i = 0; i < 4; i++) {
      await ageCodes(2);
      await requestCode(t, 'a@example.test');
    }
    await ageCodes(2);
    const sixth = await request(t.app)
      .post('/v1/auth/otp/request')
      .send({ email: 'a@example.test' });
    expect(sixth.status).toBe(429);
  });

  it('rejects an invalid email', async () => {
    const res = await request(buildTestApp().app)
      .post('/v1/auth/otp/request')
      .send({ email: 'nope' });
    expect(res.status).toBe(400);
  });

  it('returns 503 when the email cannot be sent', async () => {
    const t = buildTestApp();
    t.mailer.failNext = true;
    const res = await request(t.app).post('/v1/auth/otp/request').send({ email: 'a@example.test' });
    expect(res.status).toBe(503);
    expect((res.body as ErrorBody).error.code).toBe('email_unavailable');
  });

  it('applies the per-IP limit', async () => {
    const t = buildTestApp({ auth: { rateLimits: { otpRequest: 2 } } });
    for (const email of ['a@example.test', 'b@example.test']) {
      await request(t.app).post('/v1/auth/otp/request').send({ email });
    }
    const third = await request(t.app)
      .post('/v1/auth/otp/request')
      .send({ email: 'c@example.test' });
    expect(third.status).toBe(429);
  });
});

describe('POST /v1/auth/otp/verify', () => {
  it('signs up on first use: user, own profile, device, session and audit row', async () => {
    const t = buildTestApp();
    const device = testDevice();
    const code = await requestCode(t, 'Ali.Khan@Example.test');
    const res = await request(t.app)
      .post('/v1/auth/otp/verify')
      .send({ email: 'ali.khan@example.test', code, device, locale: 'ur' });
    expect(res.status).toBe(200);
    const body = res.body as AuthResponseDto;
    expect(body.isNewUser).toBe(true);
    expect(body.me.user).toMatchObject({ email: 'ali.khan@example.test', emailVerified: true });
    expect(body.me.profile).toMatchObject({
      kind: 'user',
      displayName: 'ali.khan',
      currency: 'PKR',
      locale: 'ur',
    });
    expect(body.accessToken).toBeTruthy();
    expect(body.refreshToken).toBeTruthy();

    expect(await db.device.findUnique({ where: { id: device.deviceId } })).toMatchObject({
      platform: 'android',
    });
    expect(await db.session.count()).toBe(1);
    expect(await db.auditLog.findFirst({ where: { action: 'signup' } })).not.toBeNull();
    // The refresh token is stored hashed only.
    const rt = await db.refreshToken.findFirst();
    expect(rt?.tokenHash).not.toBe(body.refreshToken);
  });

  it('logs in the same user next time without a second profile', async () => {
    const t = buildTestApp();
    const first = await signIn(t, 'a@example.test');
    await ageCodes(2);
    const second = await signIn(t, 'A@example.test');
    expect(second.isNewUser).toBe(false);
    expect(second.me.user.id).toBe(first.me.user.id);
    expect(await db.profile.count()).toBe(1);
  });

  it('rejects a wrong code, and burns the code after 5 wrong attempts', async () => {
    const t = buildTestApp();
    const code = await requestCode(t, 'a@example.test');
    const wrong = code === '000000' ? '111111' : '000000';
    for (let i = 0; i < 5; i++) {
      const res = await request(t.app)
        .post('/v1/auth/otp/verify')
        .send({ email: 'a@example.test', code: wrong, device: testDevice() });
      expect(res.status).toBe(401);
      expect((res.body as ErrorBody).error.code).toBe('invalid_code');
    }
    const right = await request(t.app)
      .post('/v1/auth/otp/verify')
      .send({ email: 'a@example.test', code, device: testDevice() });
    expect(right.status).toBe(401);
  });

  it('rejects an expired code', async () => {
    const t = buildTestApp();
    const code = await requestCode(t, 'a@example.test');
    await db.otpCode.updateMany({ data: { expiresAt: new Date(Date.now() - 1000) } });
    const res = await request(t.app)
      .post('/v1/auth/otp/verify')
      .send({ email: 'a@example.test', code, device: testDevice() });
    expect(res.status).toBe(401);
  });

  it('rejects a code used twice', async () => {
    const t = buildTestApp();
    const code = await requestCode(t, 'a@example.test');
    const body = { email: 'a@example.test', code, device: testDevice() };
    expect((await request(t.app).post('/v1/auth/otp/verify').send(body)).status).toBe(200);
    expect((await request(t.app).post('/v1/auth/otp/verify').send(body)).status).toBe(401);
  });

  it('locks the account after 10 failures in an hour and emails a notice', async () => {
    const t = buildTestApp();
    const { me } = await signIn(t, 'a@example.test');
    await db.auditLog.createMany({
      data: Array.from({ length: 9 }, () => ({ action: 'otp_failed', userId: me.user.id })),
    });
    await ageCodes(2);
    const code = await requestCode(t, 'a@example.test');
    const wrong = code === '000000' ? '111111' : '000000';
    await request(t.app)
      .post('/v1/auth/otp/verify')
      .send({ email: 'a@example.test', code: wrong, device: testDevice() });

    expect(t.mailer.lastTo('a@example.test')?.subject).toMatch(/paused/);
    expect(await db.auditLog.count({ where: { action: 'account_locked' } })).toBe(1);

    const right = await request(t.app)
      .post('/v1/auth/otp/verify')
      .send({ email: 'a@example.test', code, device: testDevice() });
    expect(right.status).toBe(401);
    expect((right.body as ErrorBody).error.code).toBe('account_locked');

    // While locked, a new request is accepted (no account discovery) but no code is sent.
    await ageCodes(2);
    const sentBefore = t.mailer.sent.length;
    const res = await request(t.app).post('/v1/auth/otp/request').send({ email: 'a@example.test' });
    expect(res.status).toBe(202);
    expect(t.mailer.sent.length).toBe(sentBefore);
  });

  it('never writes the code or email address to the logs', async () => {
    const lines: string[] = [];
    const stream = new Writable({
      write(chunk: Buffer, _enc, cb) {
        lines.push(chunk.toString());
        cb();
      },
    });
    const logger = pino({ level: 'trace', redact: { paths: REDACT_PATHS } }, stream);
    const t = buildTestApp({ logger });
    const code = await requestCode(t, 'private@example.test');
    await request(t.app)
      .post('/v1/auth/otp/verify')
      .send({ email: 'private@example.test', code, device: testDevice() });
    const out = lines.join('');
    expect(out.length).toBeGreaterThan(0);
    expect(out).not.toContain(code);
    expect(out).not.toContain('private@example.test');
  });
});

describe('access tokens and sessions', () => {
  it('rejects requests without or with a bad token', async () => {
    const t = buildTestApp();
    const none = await request(t.app).get('/v1/me');
    expect(none.status).toBe(401);
    expect((none.body as ErrorBody).error.code).toBe('unauthorized');
    const bad = await authed(t.app, 'garbage').get('/v1/me');
    expect(bad.status).toBe(401);
    expect((bad.body as ErrorBody).error.code).toBe('invalid_token');
  });

  it('refresh rotates the token; the new one works, the old one does not', async () => {
    const t = buildTestApp();
    const auth = await signIn(t, 'a@example.test');
    const r1 = await request(t.app)
      .post('/v1/auth/refresh')
      .send({ refreshToken: auth.refreshToken });
    expect(r1.status).toBe(200);
    const pair = r1.body as TokenPairDto;
    expect(pair.refreshToken).not.toBe(auth.refreshToken);
    expect((await authed(t.app, pair.accessToken).get('/v1/me')).status).toBe(200);

    const r2 = await request(t.app)
      .post('/v1/auth/refresh')
      .send({ refreshToken: pair.refreshToken });
    expect(r2.status).toBe(200);
  });

  it('reusing an old refresh token revokes the whole session', async () => {
    const t = buildTestApp();
    const auth = await signIn(t, 'a@example.test');
    const rotated = (
      await request(t.app).post('/v1/auth/refresh').send({ refreshToken: auth.refreshToken })
    ).body as TokenPairDto;

    const replay = await request(t.app)
      .post('/v1/auth/refresh')
      .send({ refreshToken: auth.refreshToken });
    expect(replay.status).toBe(401);
    expect((replay.body as ErrorBody).error.code).toBe('invalid_refresh_token');

    // The thief's replay also kills the legitimate token and access token.
    const legit = await request(t.app)
      .post('/v1/auth/refresh')
      .send({ refreshToken: rotated.refreshToken });
    expect(legit.status).toBe(401);
    const me = await authed(t.app, rotated.accessToken).get('/v1/me');
    expect(me.status).toBe(401);
    expect((me.body as ErrorBody).error.code).toBe('session_revoked');
    expect(await db.auditLog.count({ where: { action: 'token_reuse' } })).toBe(1);
  });

  it('rejects unknown, expired and past-the-session-limit refresh tokens', async () => {
    const t = buildTestApp();
    expect(
      (await request(t.app).post('/v1/auth/refresh').send({ refreshToken: 'unknown' })).status,
    ).toBe(401);

    const a = await signIn(t, 'a@example.test');
    await db.refreshToken.updateMany({ data: { expiresAt: new Date(Date.now() - 1000) } });
    expect(
      (await request(t.app).post('/v1/auth/refresh').send({ refreshToken: a.refreshToken })).status,
    ).toBe(401);

    await ageCodes(2);
    const b = await signIn(t, 'a@example.test');
    await db.session.updateMany({ data: { expiresAt: new Date(Date.now() - 1000) } });
    expect(
      (await request(t.app).post('/v1/auth/refresh').send({ refreshToken: b.refreshToken })).status,
    ).toBe(401);
  });

  it('logout ends the session immediately', async () => {
    const t = buildTestApp();
    const auth = await signIn(t, 'a@example.test');
    expect((await authed(t.app, auth.accessToken).post('/v1/auth/logout')).status).toBe(204);
    expect((await authed(t.app, auth.accessToken).get('/v1/me')).status).toBe(401);
    expect(
      (await request(t.app).post('/v1/auth/refresh').send({ refreshToken: auth.refreshToken }))
        .status,
    ).toBe(401);
  });

  it('lists and revokes own sessions; other users cannot touch them', async () => {
    const t = buildTestApp();
    const phone = await signIn(t, 'a@example.test', testDevice({ platform: 'android' }));
    await ageCodes(2);
    const tablet = await signIn(t, 'a@example.test', testDevice({ platform: 'ios' }));
    await ageCodes(2);
    const other = await signIn(t, 'b@example.test');

    const list = await authed(t.app, phone.accessToken).get('/v1/auth/sessions');
    expect(list.status).toBe(200);
    const sessions = (
      list.body as { sessions: { id: string; current: boolean; platform: string }[] }
    ).sessions;
    expect(sessions).toHaveLength(2);
    expect(sessions.filter((s) => s.current)).toHaveLength(1);
    const tabletSession = sessions.find((s) => !s.current);
    expect(tabletSession?.platform).toBe('ios');
    if (!tabletSession) throw new Error('missing session');

    // User B cannot see or revoke user A's session.
    const otherList = await authed(t.app, other.accessToken).get('/v1/auth/sessions');
    expect((otherList.body as { sessions: unknown[] }).sessions).toHaveLength(1);
    const steal = await authed(t.app, other.accessToken).delete(
      `/v1/auth/sessions/${tabletSession.id}`,
    );
    expect(steal.status).toBe(404);
    expect((await authed(t.app, tablet.accessToken).get('/v1/me')).status).toBe(200);

    // A can revoke their own tablet session.
    const revoke = await authed(t.app, phone.accessToken).delete(
      `/v1/auth/sessions/${tabletSession.id}`,
    );
    expect(revoke.status).toBe(204);
    expect((await authed(t.app, tablet.accessToken).get('/v1/me')).status).toBe(401);
    expect(await db.auditLog.count({ where: { action: 'session_revoked' } })).toBe(1);

    const bad = await authed(t.app, phone.accessToken).delete('/v1/auth/sessions/not-a-uuid');
    expect(bad.status).toBe(400);
  });
});

describe('POST /v1/auth/google', () => {
  it('signs up a new user', async () => {
    const t = buildTestApp();
    const idToken = await googleIdToken({ sub: 'g-1', email: 'Zara@Gmail.test' });
    const res = await request(t.app)
      .post('/v1/auth/google')
      .send({ idToken, device: testDevice() });
    expect(res.status).toBe(200);
    const body = res.body as AuthResponseDto;
    expect(body.isNewUser).toBe(true);
    expect(body.me.user).toMatchObject({ email: 'zara@gmail.test', hasGoogle: true });
  });

  it('links Google to an existing email account', async () => {
    const t = buildTestApp();
    const viaEmail = await signIn(t, 'zara@gmail.test');
    const idToken = await googleIdToken({ sub: 'g-1', email: 'zara@gmail.test' });
    const res = await request(t.app)
      .post('/v1/auth/google')
      .send({ idToken, device: testDevice() });
    const body = res.body as AuthResponseDto;
    expect(body.isNewUser).toBe(false);
    expect(body.me.user.id).toBe(viaEmail.me.user.id);
    expect(body.me.user.hasGoogle).toBe(true);
    expect(await db.auditLog.count({ where: { action: 'google_linked' } })).toBe(1);
  });

  it('refuses an unverified Google email and a second Google account for one email', async () => {
    const t = buildTestApp();
    const unverified = await googleIdToken({ email: 'x@gmail.test', email_verified: false });
    expect(
      (
        await request(t.app)
          .post('/v1/auth/google')
          .send({ idToken: unverified, device: testDevice() })
      ).status,
    ).toBe(401);

    const first = await googleIdToken({ sub: 'g-1', email: 'y@gmail.test' });
    await request(t.app).post('/v1/auth/google').send({ idToken: first, device: testDevice() });
    const second = await googleIdToken({ sub: 'g-2', email: 'y@gmail.test' });
    const res = await request(t.app)
      .post('/v1/auth/google')
      .send({ idToken: second, device: testDevice() });
    expect(res.status).toBe(401);
  });

  it('rejects a bad token and reports when Google is not configured', async () => {
    const t = buildTestApp();
    const bad = await request(t.app)
      .post('/v1/auth/google')
      .send({ idToken: 'not-a-token', device: testDevice() });
    expect(bad.status).toBe(401);
    expect((bad.body as ErrorBody).error.code).toBe('invalid_google_token');

    const off = buildTestApp({ auth: { google: null } });
    const res = await request(off.app)
      .post('/v1/auth/google')
      .send({ idToken: 'x', device: testDevice() });
    expect(res.status).toBe(503);
  });
});
