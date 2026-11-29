import { createHmac, randomInt, timingSafeEqual } from 'node:crypto';

export const OTP_TTL_MS = 5 * 60 * 1000;
export const OTP_MAX_ATTEMPTS = 5;
export const OTP_RESEND_INTERVAL_MS = 60 * 1000;
export const OTP_MAX_PER_HOUR = 5;
/** Failed code checks per account per hour before a temporary lock. */
export const LOGIN_FAILURES_BEFORE_LOCK = 10;
export const LOCK_DURATION_MS = 15 * 60 * 1000;

/** Uniformly random 6-digit code (leading zeros kept). */
export function generateOtpCode(): string {
  return randomInt(0, 1_000_000).toString().padStart(6, '0');
}

/**
 * Keyed hash so a leaked otp_codes table can't be brute-forced offline (only 10^6 codes).
 * The contact is included so a hash can't be replayed for another address.
 */
export function hashOtpCode(pepper: string, contact: string, code: string): string {
  return createHmac('sha256', pepper).update(`${contact}:${code}`).digest('hex');
}

export function otpCodeMatches(
  pepper: string,
  contact: string,
  code: string,
  storedHash: string,
): boolean {
  const actual = Buffer.from(hashOtpCode(pepper, contact, code), 'hex');
  const expected = Buffer.from(storedHash, 'hex');
  return actual.length === expected.length && timingSafeEqual(actual, expected);
}

export function normaliseEmail(email: string): string {
  return email.trim().toLowerCase();
}
