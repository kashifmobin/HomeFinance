import { randomUUID } from 'node:crypto';
import type { DbClient } from '../../db/audit.js';
import type { DeviceInput, Locale } from './schema.js';

// Queries only. Rules live in service.ts.

export function findUserByEmail(db: DbClient, email: string) {
  return db.user.findUnique({ where: { email } });
}

export function findUserByGoogleSub(db: DbClient, googleSub: string) {
  return db.user.findUnique({ where: { googleSub } });
}

export function linkGoogleAccount(
  db: DbClient,
  userId: string,
  googleSub: string,
  emailVerifiedAt: Date,
) {
  return db.user.update({ where: { id: userId }, data: { googleSub, emailVerifiedAt } });
}

export function markEmailVerified(db: DbClient, userId: string, at: Date) {
  return db.user.update({ where: { id: userId }, data: { emailVerifiedAt: at } });
}

export function recentOtps(db: DbClient, contact: string, since: Date) {
  return db.otpCode.findMany({
    where: { contact, purpose: 'login', createdAt: { gte: since } },
    orderBy: { createdAt: 'desc' },
    select: { createdAt: true },
  });
}

export function createOtp(db: DbClient, contact: string, codeHash: string, expiresAt: Date) {
  return db.otpCode.create({ data: { id: randomUUID(), contact, codeHash, expiresAt } });
}

/** The newest code that can still be tried. */
export function findActiveOtp(db: DbClient, contact: string, now: Date, maxAttempts: number) {
  return db.otpCode.findFirst({
    where: {
      contact,
      purpose: 'login',
      consumedAt: null,
      expiresAt: { gt: now },
      attempts: { lt: maxAttempts },
    },
    orderBy: { createdAt: 'desc' },
  });
}

export function incrementOtpAttempts(db: DbClient, id: string, maxAttempts: number) {
  return db.otpCode.updateMany({
    where: { id, attempts: { lt: maxAttempts } },
    data: { attempts: { increment: 1 } },
  });
}

/** Atomic consume: exactly one concurrent caller gets count === 1. */
export function consumeOtp(db: DbClient, id: string, now: Date) {
  return db.otpCode.updateMany({ where: { id, consumedAt: null }, data: { consumedAt: now } });
}

export function countRecentFailures(db: DbClient, userId: string, since: Date) {
  return db.auditLog.count({ where: { userId, action: 'otp_failed', at: { gte: since } } });
}

export function lockUser(db: DbClient, userId: string, until: Date) {
  return db.user.update({ where: { id: userId }, data: { lockedUntil: until } });
}

export async function createUserWithProfile(
  db: DbClient,
  input: { email: string; googleSub?: string; locale: Locale; displayName: string; now: Date },
) {
  const user = await db.user.create({
    data: {
      id: randomUUID(),
      email: input.email,
      googleSub: input.googleSub ?? null,
      emailVerifiedAt: input.now,
      locale: input.locale,
    },
  });
  const profile = await db.profile.create({
    data: {
      id: randomUUID(),
      userId: user.id,
      kind: 'user',
      displayName: input.displayName,
      locale: input.locale,
    },
  });
  return { user, profile };
}

export function findOwnProfile(db: DbClient, userId: string) {
  return db.profile.findFirst({ where: { userId, deletedAt: null } });
}

export function upsertDevice(db: DbClient, userId: string, device: DeviceInput, now: Date) {
  return db.device.upsert({
    where: { id: device.deviceId },
    create: {
      id: device.deviceId,
      userId,
      platform: device.platform,
      appVersion: device.appVersion,
      lastSeenAt: now,
    },
    update: { userId, platform: device.platform, appVersion: device.appVersion, lastSeenAt: now },
  });
}

export function createSession(
  db: DbClient,
  input: {
    userId: string;
    deviceId: string;
    ip: string | undefined;
    userAgent: string | undefined;
    now: Date;
    expiresAt: Date;
  },
) {
  return db.session.create({
    data: {
      id: randomUUID(),
      userId: input.userId,
      deviceId: input.deviceId,
      ip: input.ip ?? null,
      userAgent: input.userAgent ?? null,
      createdAt: input.now,
      lastUsedAt: input.now,
      expiresAt: input.expiresAt,
    },
  });
}

export function createRefreshToken(
  db: DbClient,
  input: {
    id?: string;
    userId: string;
    sessionId: string;
    deviceId: string | null;
    tokenHash: string;
    expiresAt: Date;
    ip: string | undefined;
    userAgent: string | undefined;
  },
) {
  return db.refreshToken.create({
    data: {
      id: input.id ?? randomUUID(),
      userId: input.userId,
      tokenFamily: input.sessionId,
      deviceId: input.deviceId,
      tokenHash: input.tokenHash,
      expiresAt: input.expiresAt,
      ip: input.ip ?? null,
      userAgent: input.userAgent ?? null,
    },
  });
}

export function findRefreshToken(db: DbClient, tokenHash: string) {
  return db.refreshToken.findUnique({
    where: { tokenHash },
    include: { session: true, user: { select: { status: true } } },
  });
}

/** Atomic rotation: only one concurrent caller can mark the token used. */
export function markRefreshTokenUsed(db: DbClient, id: string, replacedBy: string, now: Date) {
  return db.refreshToken.updateMany({
    where: { id, revokedAt: null },
    data: { revokedAt: now, replacedBy },
  });
}

export function touchSession(db: DbClient, sessionId: string, now: Date) {
  return db.session.update({ where: { id: sessionId }, data: { lastUsedAt: now } });
}

/** Revokes a session (scoped to its user) and every refresh token in it. Returns false if none. */
export async function revokeSession(
  db: DbClient,
  input: { sessionId: string; userId: string; reason: string; now: Date },
): Promise<boolean> {
  const res = await db.session.updateMany({
    where: { id: input.sessionId, userId: input.userId, revokedAt: null },
    data: { revokedAt: input.now, revokeReason: input.reason },
  });
  await db.refreshToken.updateMany({
    where: { tokenFamily: input.sessionId, userId: input.userId, revokedAt: null },
    data: { revokedAt: input.now },
  });
  return res.count === 1;
}

export function listActiveSessions(db: DbClient, userId: string, now: Date) {
  return db.session.findMany({
    where: { userId, revokedAt: null, expiresAt: { gt: now } },
    orderBy: { lastUsedAt: 'desc' },
  });
}

export function findDevices(db: DbClient, userId: string, ids: string[]) {
  return db.device.findMany({
    where: { userId, id: { in: ids } },
    select: { id: true, platform: true },
  });
}
