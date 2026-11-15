import { z } from 'zod';

export const localeSchema = z.enum(['en', 'ur']);

const emailSchema = z.string().trim().max(254).pipe(z.email());

export const deviceSchema = z.object({
  deviceId: z.uuid(),
  platform: z.enum(['android', 'ios']),
  appVersion: z.string().trim().min(1).max(32),
});

export const otpRequestSchema = z.object({ email: emailSchema });

export const otpVerifySchema = z.object({
  email: emailSchema,
  code: z.string().regex(/^[0-9]{6}$/, 'Code must be 6 digits'),
  device: deviceSchema,
  locale: localeSchema.optional(),
});

export const googleSignInSchema = z.object({
  idToken: z.string().min(1).max(4096),
  device: deviceSchema,
  locale: localeSchema.optional(),
});

export const refreshSchema = z.object({ refreshToken: z.string().min(1).max(256) });

export const sessionIdParamsSchema = z.object({ id: z.uuid() });

export type DeviceInput = z.infer<typeof deviceSchema>;
export type Locale = z.infer<typeof localeSchema>;
