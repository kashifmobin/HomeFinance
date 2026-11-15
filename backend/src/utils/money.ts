import { z } from 'zod';

/**
 * Upper bound for any amount in minor units (paisa): 10 trillion rupees.
 * Well inside Number.MAX_SAFE_INTEGER, so amounts survive JSON as plain numbers.
 */
export const MAX_MINOR_UNITS = 1_000_000_000_000_000;

/** zod schema for an amount received in a request: a non-negative integer in minor units. */
export const minorUnitsSchema = z.number().int().min(0).max(MAX_MINOR_UNITS);

/**
 * The one place a database BigInt becomes a JSON number. Throws rather than lose precision.
 */
export function minorUnitsToJson(value: bigint): number {
  if (value > BigInt(MAX_MINOR_UNITS) || value < -BigInt(MAX_MINOR_UNITS)) {
    throw new RangeError('Amount exceeds the supported range');
  }
  return Number(value);
}

/**
 * JSON.stringify replacer installed on the Express app (`json replacer`), so a BigInt in a
 * response body is converted by minorUnitsToJson instead of throwing a TypeError.
 */
export function bigintJsonReplacer(_key: string, value: unknown): unknown {
  return typeof value === 'bigint' ? minorUnitsToJson(value) : value;
}
