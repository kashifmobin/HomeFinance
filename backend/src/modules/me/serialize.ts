import type { Profile, User } from '../../generated/prisma/client.js';

export interface MeDto {
  user: { id: string; email: string | null; emailVerified: boolean; hasGoogle: boolean };
  profile: {
    id: string;
    kind: 'user' | 'managed';
    displayName: string;
    avatar: string | null;
    birthDate: string | null;
    currency: string;
    locale: 'en' | 'ur';
    updatedAt: string;
  };
}

export function toMeDto(user: User, profile: Profile): MeDto {
  return {
    user: {
      id: user.id,
      email: user.email,
      emailVerified: user.emailVerifiedAt !== null,
      hasGoogle: user.googleSub !== null,
    },
    profile: {
      id: profile.id,
      kind: profile.kind,
      displayName: profile.displayName,
      avatar: profile.avatar,
      // DATE column: Prisma gives midnight UTC; keep the calendar date only.
      birthDate: profile.birthDate ? profile.birthDate.toISOString().slice(0, 10) : null,
      currency: profile.currency,
      locale: profile.locale === 'ur' ? 'ur' : 'en',
      updatedAt: profile.updatedAt.toISOString(),
    },
  };
}
