import { describe, expect, it } from 'vitest';
import {
  MAX_MINOR_UNITS,
  bigintJsonReplacer,
  minorUnitsSchema,
  minorUnitsToJson,
} from '../src/utils/money.js';

describe('minorUnitsToJson', () => {
  it('converts BigInt paisa to a JSON number exactly', () => {
    expect(minorUnitsToJson(0n)).toBe(0);
    expect(minorUnitsToJson(123_456n)).toBe(123_456);
    expect(minorUnitsToJson(-500n)).toBe(-500);
    expect(minorUnitsToJson(BigInt(MAX_MINOR_UNITS))).toBe(MAX_MINOR_UNITS);
  });

  it('throws instead of losing precision', () => {
    expect(() => minorUnitsToJson(BigInt(MAX_MINOR_UNITS) + 1n)).toThrow(RangeError);
    expect(() => minorUnitsToJson(-BigInt(MAX_MINOR_UNITS) - 1n)).toThrow(RangeError);
  });

  it('keeps the bound inside the safe integer range', () => {
    expect(MAX_MINOR_UNITS).toBeLessThan(Number.MAX_SAFE_INTEGER);
  });
});

describe('bigintJsonReplacer', () => {
  it('lets JSON.stringify serialize nested BigInt values', () => {
    const body = { amount: 150_000n, legs: [{ amount: 25n }], label: 'x' };
    expect(JSON.stringify(body, bigintJsonReplacer)).toBe(
      '{"amount":150000,"legs":[{"amount":25}],"label":"x"}',
    );
  });

  it('JSON.stringify without it throws on BigInt (why the replacer exists)', () => {
    expect(() => JSON.stringify({ amount: 1n })).toThrow(TypeError);
  });
});

describe('minorUnitsSchema', () => {
  it('accepts non-negative integers up to the bound', () => {
    expect(minorUnitsSchema.parse(0)).toBe(0);
    expect(minorUnitsSchema.parse(MAX_MINOR_UNITS)).toBe(MAX_MINOR_UNITS);
  });

  it.each([1.5, -1, MAX_MINOR_UNITS + 1, Number.NaN, '100'])('rejects %s', (value) => {
    expect(minorUnitsSchema.safeParse(value).success).toBe(false);
  });
});
