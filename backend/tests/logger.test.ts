import { Writable } from 'node:stream';
import { pino } from 'pino';
import { describe, expect, it } from 'vitest';
import { REDACT_PATHS } from '../src/utils/logger.js';

function capture(): { lines: string[]; stream: Writable } {
  const lines: string[] = [];
  const stream = new Writable({
    write(chunk: Buffer, _enc, cb) {
      lines.push(chunk.toString());
      cb();
    },
  });
  return { lines, stream };
}

describe('log redaction', () => {
  it('hides tokens, OTPs, amounts and free text', () => {
    const { lines, stream } = capture();
    const log = pino({ redact: { paths: REDACT_PATHS, censor: '[redacted]' } }, stream);
    log.info(
      {
        req: { headers: { authorization: 'Bearer sekret-token', cookie: 'sid=abc' } },
        body: {
          otp: '123456',
          refreshToken: 'rt-value',
          amount: 250000,
          note: 'paid the doctor',
          text: 'JazzCash: Rs 2,500 sent',
        },
      },
      'test',
    );
    const out = lines.join('');
    for (const secret of [
      'sekret-token',
      'sid=abc',
      '123456',
      'rt-value',
      '250000',
      'paid the doctor',
      'JazzCash',
    ]) {
      expect(out).not.toContain(secret);
    }
    expect(out).toContain('[redacted]');
  });
});
