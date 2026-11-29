import { z } from 'zod';
import { localeSchema } from '../auth/schema.js';

const MIN_BIRTH_DATE = '1900-01-01';

export const mePatchSchema = z
  .strictObject({
    displayName: z.string().trim().min(1).max(60).optional(),
    avatar: z
      .string()
      .regex(/^[a-z0-9_-]{1,64}$/, 'Avatar must be a built-in avatar key')
      .nullable()
      .optional(),
    birthDate: z.iso
      .date()
      .refine((d) => d >= MIN_BIRTH_DATE, 'Birth date is too early')
      .refine((d) => d <= new Date().toISOString().slice(0, 10), 'Birth date is in the future')
      .nullable()
      .optional(),
    currency: z
      .string()
      .regex(/^[A-Z]{3}$/, 'Currency must be a 3-letter ISO code')
      .optional(),
    locale: localeSchema.optional(),
  })
  .refine((v) => Object.keys(v).length > 0, { message: 'Nothing to update' });

export type MePatch = z.infer<typeof mePatchSchema>;
