import type { DbClient } from '../../db/audit.js';
import type { Prisma } from '../../generated/prisma/client.js';

export function findUser(db: DbClient, userId: string) {
  return db.user.findUnique({ where: { id: userId } });
}

export function findOwnProfile(db: DbClient, userId: string) {
  return db.profile.findFirst({ where: { userId, deletedAt: null } });
}

export function updateProfile(db: DbClient, profileId: string, data: Prisma.ProfileUpdateInput) {
  return db.profile.update({
    where: { id: profileId },
    data: { ...data, version: { increment: 1 }, updatedAt: new Date() },
  });
}

export function updateUserLocale(db: DbClient, userId: string, locale: string) {
  return db.user.update({ where: { id: userId }, data: { locale } });
}
