import request from 'supertest';
import { beforeAll, beforeEach, describe, expect, it } from 'vitest';
import type { AuthResponseDto } from '../../src/modules/auth/service.js';
import type { MeDto } from '../../src/modules/me/serialize.js';
import {
  buildTestApp,
  requireTestDatabaseUrl,
  resetDatabase,
  testDb,
  testDevice,
  type TestApp,
} from '../helpers.js';

const db = testDb();

async function signIn(t: TestApp, email: string): Promise<AuthResponseDto> {
  await request(t.app).post('/v1/auth/otp/request').send({ email });
  const code = /\b(\d{6})\b/.exec(t.mailer.lastTo(email)?.text ?? '')?.[1];
  const res = await request(t.app)
    .post('/v1/auth/otp/verify')
    .send({ email, code, device: testDevice() });
  return res.body as AuthResponseDto;
}

beforeAll(() => {
  requireTestDatabaseUrl();
});

beforeEach(async () => {
  await resetDatabase(db);
});

describe('/v1/me', () => {
  it("returns only the caller's own user and profile", async () => {
    const t = buildTestApp();
    const a = await signIn(t, 'a@example.test');
    const b = await signIn(t, 'b@example.test');
    const res = await request(t.app).get('/v1/me').set('authorization', `Bearer ${b.accessToken}`);
    expect(res.status).toBe(200);
    const me = res.body as MeDto;
    expect(me.user.id).toBe(b.me.user.id);
    expect(me.user.id).not.toBe(a.me.user.id);
  });

  it('updates the profile, bumps version and server_seq (sync trigger)', async () => {
    const t = buildTestApp();
    const a = await signIn(t, 'a@example.test');
    const before = await db.profile.findUniqueOrThrow({ where: { id: a.me.profile.id } });

    const res = await request(t.app)
      .patch('/v1/me')
      .set('authorization', `Bearer ${a.accessToken}`)
      .send({ displayName: '  Ayesha  ', birthDate: '2012-03-04', locale: 'ur', avatar: 'cat_2' });
    expect(res.status).toBe(200);
    expect((res.body as MeDto).profile).toMatchObject({
      displayName: 'Ayesha',
      birthDate: '2012-03-04',
      locale: 'ur',
      avatar: 'cat_2',
    });

    const after = await db.profile.findUniqueOrThrow({ where: { id: a.me.profile.id } });
    expect(after.version).toBe(before.version + 1);
    expect(after.serverSeq > before.serverSeq).toBe(true);
    expect((await db.user.findUniqueOrThrow({ where: { id: a.me.user.id } })).locale).toBe('ur');

    const cleared = await request(t.app)
      .patch('/v1/me')
      .set('authorization', `Bearer ${a.accessToken}`)
      .send({ birthDate: null, avatar: null });
    expect((cleared.body as MeDto).profile).toMatchObject({ birthDate: null, avatar: null });
  });

  it.each([
    ['an empty body', {}],
    ['an unknown field', { userId: 'x' }],
    ['a blank name', { displayName: '   ' }],
    ['a future birth date', { birthDate: '2999-01-01' }],
    ['a malformed date', { birthDate: '04/03/2012' }],
    ['a lower-case currency', { currency: 'pkr' }],
    ['an unsupported locale', { locale: 'fr' }],
    ['an avatar URL', { avatar: 'https://evil.test/x.png' }],
  ])('rejects %s', async (_name, body) => {
    const t = buildTestApp();
    const a = await signIn(t, 'a@example.test');
    const res = await request(t.app)
      .patch('/v1/me')
      .set('authorization', `Bearer ${a.accessToken}`)
      .send(body);
    expect(res.status).toBe(400);
  });

  it('requires sign-in', async () => {
    const t = buildTestApp();
    expect((await request(t.app).patch('/v1/me').send({ displayName: 'x' })).status).toBe(401);
  });
});
