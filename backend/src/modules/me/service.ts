import type { Db } from '../../db/prisma.js';
import { HttpError } from '../../utils/http-error.js';
import * as repo from './repo.js';
import type { MePatch } from './schema.js';
import { toMeDto, type MeDto } from './serialize.js';

/** The signed-in user's own record. Only ever reads/writes rows for actor.userId. */
export class MeService {
  constructor(private readonly db: Db) {}

  async get(userId: string): Promise<MeDto> {
    const [user, profile] = await Promise.all([
      repo.findUser(this.db, userId),
      repo.findOwnProfile(this.db, userId),
    ]);
    if (!user || !profile) throw new HttpError(404, 'not_found', 'Profile not found');
    return toMeDto(user, profile);
  }

  async update(userId: string, patch: MePatch): Promise<MeDto> {
    return this.db.$transaction(async (tx) => {
      const profile = await repo.findOwnProfile(tx, userId);
      if (!profile) throw new HttpError(404, 'not_found', 'Profile not found');
      const updated = await repo.updateProfile(tx, profile.id, {
        ...(patch.displayName !== undefined ? { displayName: patch.displayName } : {}),
        ...(patch.avatar !== undefined ? { avatar: patch.avatar } : {}),
        ...(patch.birthDate !== undefined
          ? {
              birthDate: patch.birthDate === null ? null : new Date(`${patch.birthDate}T00:00:00Z`),
            }
          : {}),
        ...(patch.currency !== undefined ? { currency: patch.currency } : {}),
        ...(patch.locale !== undefined ? { locale: patch.locale } : {}),
      });
      const user =
        patch.locale !== undefined
          ? await repo.updateUserLocale(tx, userId, patch.locale)
          : await repo.findUser(tx, userId);
      if (!user) throw new HttpError(404, 'not_found', 'Profile not found');
      return toMeDto(user, updated);
    });
  }
}
