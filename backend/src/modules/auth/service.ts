import { randomUUID } from 'node:crypto';
import type { Logger } from 'pino';
import { writeAudit, type DbClient } from '../../db/audit.js';
import type { Db } from '../../db/prisma.js';
import type { User } from '../../generated/prisma/client.js';
import { HttpError } from '../../utils/http-error.js';
import type { Mailer } from '../../utils/mailer.js';
import { toMeDto, type MeDto } from '../me/serialize.js';
import { accountLockedEmail, otpEmail } from './emails.js';
import type { GoogleVerifier } from './google.js';
import {
  LOCK_DURATION_MS,
  LOGIN_FAILURES_BEFORE_LOCK,
  OTP_MAX_ATTEMPTS,
  OTP_MAX_PER_HOUR,
  OTP_RESEND_INTERVAL_MS,
  OTP_TTL_MS,
  generateOtpCode,
  hashOtpCode,
  normaliseEmail,
  otpCodeMatches,
} from './otp.js';
import * as repo from './repo.js';
import type { DeviceInput, Locale } from './schema.js';
import {
  REFRESH_TOKEN_TTL_MS,
  SESSION_MAX_AGE_MS,
  generateRefreshToken,
  hashRefreshToken,
  type TokenService,
} from './tokens.js';

const HOUR_MS = 60 * 60 * 1000;

export interface RequestContext {
  ip: string | undefined;
  userAgent: string | undefined;
}

export interface TokenPairDto {
  accessToken: string;
  accessTokenExpiresAt: string;
  refreshToken: string;
  refreshTokenExpiresAt: string;
}

export interface AuthResponseDto extends TokenPairDto {
  isNewUser: boolean;
  me: MeDto;
}

export interface SessionDto {
  id: string;
  deviceId: string | null;
  platform: string | null;
  createdAt: string;
  lastUsedAt: string;
  current: boolean;
}

export interface AuthServiceDeps {
  db: Db;
  tokens: TokenService;
  mailer: Mailer;
  otpPepper: string;
  google: GoogleVerifier | null;
  logger: Logger;
}

type Identity = { kind: 'email'; email: string } | { kind: 'google'; sub: string; email: string };

const invalidCode = () => new HttpError(401, 'invalid_code', 'The code is wrong or has expired');
const invalidRefresh = () =>
  new HttpError(401, 'invalid_refresh_token', 'Your session has ended. Sign in again.');
const accountLocked = () =>
  new HttpError(401, 'account_locked', 'Too many wrong codes. Try again in 15 minutes.');
const rateLimited = () =>
  new HttpError(429, 'rate_limited', 'Please wait a minute before asking for another code');

function isLocked(user: Pick<User, 'lockedUntil' | 'status'>, now: Date): boolean {
  return user.status === 'locked' || (user.lockedUntil !== null && user.lockedUntil > now);
}

function defaultDisplayName(email: string): string {
  const local = email.split('@')[0]?.trim() ?? '';
  return (local.length > 0 ? local : 'Me').slice(0, 60);
}

export class AuthService {
  constructor(private readonly d: AuthServiceDeps) {}

  /** Emails a code. Same outcome for known and unknown addresses (no account discovery). */
  async requestOtp(emailInput: string): Promise<void> {
    const { db } = this.d;
    const contact = normaliseEmail(emailInput);
    const now = new Date();

    const recent = await repo.recentOtps(db, contact, new Date(now.getTime() - HOUR_MS));
    const newest = recent[0];
    if (recent.length >= OTP_MAX_PER_HOUR) throw rateLimited();
    if (newest && now.getTime() - newest.createdAt.getTime() < OTP_RESEND_INTERVAL_MS) {
      throw rateLimited();
    }

    const user = await repo.findUserByEmail(db, contact);
    if (user && (user.status === 'deleted' || isLocked(user, now))) return; // silently skip

    const code = generateOtpCode();
    await repo.createOtp(
      db,
      contact,
      hashOtpCode(this.d.otpPepper, contact, code),
      new Date(now.getTime() + OTP_TTL_MS),
    );
    try {
      await this.d.mailer.send(otpEmail(contact, code));
    } catch (err) {
      // Log the error type only: SMTP errors can echo the recipient address.
      this.d.logger.error({ errName: (err as Error).name }, 'sign-in email failed');
      throw new HttpError(503, 'email_unavailable', 'Could not send the email. Try again shortly.');
    }
  }

  async verifyOtp(
    input: { email: string; code: string; device: DeviceInput; locale?: Locale | undefined },
    ctx: RequestContext,
  ): Promise<AuthResponseDto> {
    const { db } = this.d;
    const contact = normaliseEmail(input.email);
    const now = new Date();

    const user = await repo.findUserByEmail(db, contact);
    if (user?.status === 'deleted') throw invalidCode();
    if (user && isLocked(user, now)) throw accountLocked();

    const otp = await repo.findActiveOtp(db, contact, now, OTP_MAX_ATTEMPTS);
    if (!otp || !otpCodeMatches(this.d.otpPepper, contact, input.code, otp.codeHash)) {
      if (otp) await repo.incrementOtpAttempts(db, otp.id, OTP_MAX_ATTEMPTS);
      await this.recordFailedLogin(user, ctx, now);
      throw invalidCode();
    }
    const consumed = await repo.consumeOtp(db, otp.id, now);
    if (consumed.count !== 1) throw invalidCode();

    return this.signIn({ kind: 'email', email: contact }, input.device, input.locale, ctx, now);
  }

  async signInWithGoogle(
    input: { idToken: string; device: DeviceInput; locale?: Locale | undefined },
    ctx: RequestContext,
  ): Promise<AuthResponseDto> {
    if (!this.d.google) {
      throw new HttpError(503, 'google_not_configured', 'Google sign-in is not available');
    }
    const identity = await this.d.google.verify(input.idToken);
    if (!identity.emailVerified) {
      throw new HttpError(401, 'invalid_google_token', 'Google account email is not verified');
    }
    return this.signIn(
      { kind: 'google', sub: identity.sub, email: normaliseEmail(identity.email) },
      input.device,
      input.locale,
      ctx,
      new Date(),
    );
  }

  /** Rotates the refresh token. A reused token revokes the whole session (theft detection). */
  async refresh(refreshToken: string, ctx: RequestContext): Promise<TokenPairDto> {
    const { db } = this.d;
    const now = new Date();
    const row = await repo.findRefreshToken(db, hashRefreshToken(refreshToken));
    if (!row) throw invalidRefresh();

    if (row.revokedAt) {
      if (row.replacedBy && !row.session.revokedAt) {
        await db.$transaction(async (tx) => {
          await repo.revokeSession(tx, {
            sessionId: row.tokenFamily,
            userId: row.userId,
            reason: 'token_reuse',
            now,
          });
          await writeAudit(tx, {
            action: 'token_reuse',
            userId: row.userId,
            entity: 'session',
            entityId: row.tokenFamily,
            ip: ctx.ip,
          });
        });
        this.d.logger.warn({ sessionId: row.tokenFamily }, 'refresh token reuse; session revoked');
      }
      throw invalidRefresh();
    }
    if (
      row.expiresAt <= now ||
      row.session.revokedAt !== null ||
      row.session.expiresAt <= now ||
      row.user.status === 'deleted'
    ) {
      throw invalidRefresh();
    }

    return db.$transaction(async (tx) => {
      const newId = randomUUID();
      const marked = await repo.markRefreshTokenUsed(tx, row.id, newId, now);
      if (marked.count !== 1) throw invalidRefresh(); // lost a race with a concurrent refresh
      await repo.touchSession(tx, row.tokenFamily, now);
      return this.issueTokens(tx, {
        userId: row.userId,
        sessionId: row.tokenFamily,
        deviceId: row.deviceId,
        sessionExpiresAt: row.session.expiresAt,
        refreshTokenId: newId,
        ctx,
        now,
      });
    });
  }

  async logout(actor: { userId: string; sessionId: string }, ctx: RequestContext): Promise<void> {
    await this.d.db.$transaction(async (tx) => {
      await repo.revokeSession(tx, { ...actor, reason: 'logout', now: new Date() });
      await writeAudit(tx, {
        action: 'logout',
        userId: actor.userId,
        entity: 'session',
        entityId: actor.sessionId,
        ip: ctx.ip,
      });
    });
  }

  async listSessions(actor: { userId: string; sessionId: string }): Promise<SessionDto[]> {
    const { db } = this.d;
    const sessions = await repo.listActiveSessions(db, actor.userId, new Date());
    const deviceIds = sessions.map((s) => s.deviceId).filter((id): id is string => id !== null);
    const devices = new Map(
      (await repo.findDevices(db, actor.userId, deviceIds)).map((d) => [d.id, d.platform]),
    );
    return sessions.map((s) => ({
      id: s.id,
      deviceId: s.deviceId,
      platform: s.deviceId ? (devices.get(s.deviceId) ?? null) : null,
      createdAt: s.createdAt.toISOString(),
      lastUsedAt: s.lastUsedAt.toISOString(),
      current: s.id === actor.sessionId,
    }));
  }

  /** Revokes one of the actor's own sessions; anyone else's is reported as not found. */
  async revokeSession(
    actor: { userId: string; sessionId: string },
    sessionId: string,
    ctx: RequestContext,
  ): Promise<void> {
    await this.d.db.$transaction(async (tx) => {
      const revoked = await repo.revokeSession(tx, {
        sessionId,
        userId: actor.userId,
        reason: 'revoked_by_user',
        now: new Date(),
      });
      if (!revoked) throw new HttpError(404, 'not_found', 'Session not found');
      await writeAudit(tx, {
        action: 'session_revoked',
        userId: actor.userId,
        entity: 'session',
        entityId: sessionId,
        ip: ctx.ip,
      });
    });
  }

  // ---------- internals ----------

  private async recordFailedLogin(
    user: User | null,
    ctx: RequestContext,
    now: Date,
  ): Promise<void> {
    const { db } = this.d;
    await writeAudit(db, { action: 'otp_failed', userId: user?.id ?? null, ip: ctx.ip });
    if (!user) return;
    const failures = await repo.countRecentFailures(db, user.id, new Date(now.getTime() - HOUR_MS));
    if (failures < LOGIN_FAILURES_BEFORE_LOCK) return;

    await repo.lockUser(db, user.id, new Date(now.getTime() + LOCK_DURATION_MS));
    await writeAudit(db, { action: 'account_locked', userId: user.id, ip: ctx.ip });
    if (user.email) {
      try {
        await this.d.mailer.send(accountLockedEmail(user.email));
      } catch (err) {
        this.d.logger.error({ errName: (err as Error).name }, 'lock notice email failed');
      }
    }
  }

  private async signIn(
    identity: Identity,
    device: DeviceInput,
    locale: Locale | undefined,
    ctx: RequestContext,
    now: Date,
  ): Promise<AuthResponseDto> {
    return this.d.db.$transaction(async (tx) => {
      let user =
        identity.kind === 'google'
          ? ((await repo.findUserByGoogleSub(tx, identity.sub)) ??
            (await repo.findUserByEmail(tx, identity.email)))
          : await repo.findUserByEmail(tx, identity.email);
      let isNewUser = false;

      if (user) {
        if (user.status === 'deleted') throw invalidCode();
        if (isLocked(user, now)) throw accountLocked();
        if (identity.kind === 'google' && user.googleSub !== identity.sub) {
          if (user.googleSub !== null) {
            throw new HttpError(
              401,
              'invalid_google_token',
              'This email is linked to a different Google account',
            );
          }
          // Google verified this email, so linking it to the existing account is safe.
          user = await repo.linkGoogleAccount(
            tx,
            user.id,
            identity.sub,
            user.emailVerifiedAt ?? now,
          );
          await writeAudit(tx, { action: 'google_linked', userId: user.id, ip: ctx.ip });
        } else if (user.emailVerifiedAt === null) {
          user = await repo.markEmailVerified(tx, user.id, now);
        }
      } else {
        const created = await repo.createUserWithProfile(tx, {
          email: identity.email,
          ...(identity.kind === 'google' ? { googleSub: identity.sub } : {}),
          locale: locale ?? 'en',
          displayName: defaultDisplayName(identity.email),
          now,
        });
        user = created.user;
        isNewUser = true;
      }

      const profile = await repo.findOwnProfile(tx, user.id);
      if (!profile) throw new HttpError(500, 'internal_error', 'User has no profile');

      await repo.upsertDevice(tx, user.id, device, now);
      const session = await repo.createSession(tx, {
        userId: user.id,
        deviceId: device.deviceId,
        ip: ctx.ip,
        userAgent: ctx.userAgent,
        now,
        expiresAt: new Date(now.getTime() + SESSION_MAX_AGE_MS),
      });
      const tokens = await this.issueTokens(tx, {
        userId: user.id,
        sessionId: session.id,
        deviceId: device.deviceId,
        sessionExpiresAt: session.expiresAt,
        ctx,
        now,
      });
      await writeAudit(tx, {
        action: isNewUser ? 'signup' : 'login',
        userId: user.id,
        profileId: profile.id,
        entity: 'session',
        entityId: session.id,
        ip: ctx.ip,
        meta: { method: identity.kind },
      });
      return { ...tokens, isNewUser, me: toMeDto(user, profile) };
    });
  }

  private async issueTokens(
    tx: DbClient,
    input: {
      userId: string;
      sessionId: string;
      deviceId: string | null;
      sessionExpiresAt: Date;
      refreshTokenId?: string;
      ctx: RequestContext;
      now: Date;
    },
  ): Promise<TokenPairDto> {
    const refreshToken = generateRefreshToken();
    const refreshExpiresAt = new Date(
      Math.min(input.now.getTime() + REFRESH_TOKEN_TTL_MS, input.sessionExpiresAt.getTime()),
    );
    await repo.createRefreshToken(tx, {
      ...(input.refreshTokenId ? { id: input.refreshTokenId } : {}),
      userId: input.userId,
      sessionId: input.sessionId,
      deviceId: input.deviceId,
      tokenHash: hashRefreshToken(refreshToken),
      expiresAt: refreshExpiresAt,
      ip: input.ctx.ip,
      userAgent: input.ctx.userAgent,
    });
    const access = await this.d.tokens.issueAccessToken(
      { userId: input.userId, sessionId: input.sessionId },
      input.now,
    );
    return {
      accessToken: access.token,
      accessTokenExpiresAt: access.expiresAt.toISOString(),
      refreshToken,
      refreshTokenExpiresAt: refreshExpiresAt.toISOString(),
    };
  }
}
