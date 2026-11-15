import type { Prisma } from '../generated/prisma/client.js';
import type { Db } from './prisma.js';

export type DbClient = Db | Prisma.TransactionClient;

export type AuditAction =
  | 'signup'
  | 'login'
  | 'otp_failed'
  | 'account_locked'
  | 'google_linked'
  | 'token_reuse'
  | 'logout'
  | 'session_revoked';

export interface AuditEntry {
  action: AuditAction;
  userId?: string | null;
  profileId?: string | null;
  entity?: string;
  entityId?: string;
  ip?: string | undefined;
  /** Never emails, codes, tokens, amounts or free text. */
  meta?: Record<string, string | number | boolean>;
}

export async function writeAudit(db: DbClient, entry: AuditEntry): Promise<void> {
  await db.auditLog.create({
    data: {
      action: entry.action,
      userId: entry.userId ?? null,
      profileId: entry.profileId ?? null,
      entity: entry.entity ?? null,
      entityId: entry.entityId ?? null,
      ip: entry.ip ?? null,
      ...(entry.meta ? { meta: entry.meta } : {}),
    },
  });
}
