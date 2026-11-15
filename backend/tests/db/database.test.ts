import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createPrisma, pingDatabase, type Db } from '../../src/db/prisma.js';
import { buildTestApp, requireTestDatabaseUrl } from '../helpers.js';

describe('real PostgreSQL (home_ledger_test)', () => {
  let db: Db;

  beforeAll(() => {
    db = createPrisma(requireTestDatabaseUrl());
  });

  afterAll(async () => {
    // db is unset if beforeAll failed (no TEST_DATABASE_URL); keep that the only error shown.
    await (db as Db | undefined)?.$disconnect();
  });

  it('GET /readyz is ok against the real database', async () => {
    const { app } = buildTestApp({ checkDatabase: () => pingDatabase(db) });
    const res = await request(app).get('/readyz');
    expect(res.status).toBe(200);
  });

  it('baseline migration installed citext', async () => {
    const rows = await db.$queryRaw<{ extname: string }[]>`
      SELECT extname FROM pg_extension WHERE extname = 'citext'`;
    expect(rows).toHaveLength(1);
  });

  it('baseline migration created the server_seq sequence (bigint, increasing)', async () => {
    const rows = await db.$queryRaw<{ data_type: string }[]>`
      SELECT data_type FROM information_schema.sequences WHERE sequence_name = 'server_seq'`;
    expect(rows[0]?.data_type).toBe('bigint');

    const [a] = await db.$queryRaw<{ v: bigint }[]>`SELECT nextval('server_seq') AS v`;
    const [b] = await db.$queryRaw<{ v: bigint }[]>`SELECT nextval('server_seq') AS v`;
    expect(typeof a?.v).toBe('bigint');
    expect((b?.v ?? 0n) > (a?.v ?? 0n)).toBe(true);
  });
});
