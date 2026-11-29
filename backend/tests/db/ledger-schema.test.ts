import { randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { beforeAll, beforeEach, describe, expect, it } from 'vitest';
import type { Prisma } from '../../src/generated/prisma/client.js';
import { requireTestDatabaseUrl, resetDatabase, testDb } from '../helpers.js';

// Phase 1 slice 1: accounts, categories, transactions (migration 20261129144003_ledger).
// Checks the constraints, sync triggers and default categories the app relies on.

const db = testDb();

interface SharedCategory {
  id: string;
  key: string;
  kind: string;
  purpose: string;
  name: string;
}

const shared = (
  JSON.parse(
    readFileSync(new URL('../../../shared/system_categories.json', import.meta.url), 'utf8'),
  ) as { categories: SharedCategory[] }
).categories;

let profileId: string;
let cash: string;
let bank: string;

async function account(data: Partial<Prisma.AccountUncheckedCreateInput> = {}): Promise<string> {
  const id = randomUUID();
  await db.account.create({
    data: { id, ownerProfileId: profileId, name: 'Cash', type: 'cash', ...data },
  });
  return id;
}

function txn(data: Partial<Prisma.TransactionUncheckedCreateInput>) {
  return db.transaction.create({
    data: {
      id: randomUUID(),
      profileId,
      type: 'expense',
      accountId: cash,
      amount: 15000n,
      occurredOn: new Date('2026-11-20'),
      occurredAt: new Date('2026-11-20T09:00:00Z'),
      ...data,
    },
  });
}

beforeAll(() => {
  requireTestDatabaseUrl();
});

beforeEach(async () => {
  await resetDatabase(db);
  profileId = randomUUID();
  await db.profile.create({ data: { id: profileId, kind: 'user', displayName: 'Ayesha' } });
  cash = await account();
  bank = await account({ name: 'HBL', type: 'bank', last4: '1234' });
});

describe('default categories', () => {
  it('match shared/system_categories.json, the same rows the app seeds', async () => {
    const rows = await db.category.findMany({ where: { isSystem: true }, orderBy: { id: 'asc' } });
    expect(
      rows.map((c) => ({
        id: c.id,
        key: c.systemKey,
        kind: c.kind,
        purpose: c.purpose,
        name: c.name,
        owner: c.ownerProfileId,
      })),
    ).toEqual(
      [...shared].sort((a, b) => a.id.localeCompare(b.id)).map((c) => ({ ...c, owner: null })),
    );
  });

  it('survive resetDatabase between tests', async () => {
    expect(await db.category.count({ where: { isSystem: true } })).toBe(shared.length);
  });
});

describe('server_seq sync trigger', () => {
  it('assigns a new, higher server_seq on every insert and update', async () => {
    const a1 = await db.account.findUniqueOrThrow({ where: { id: cash } });
    const a2 = await db.account.update({ where: { id: cash }, data: { name: 'Wallet cash' } });
    expect(a2.serverSeq > a1.serverSeq).toBe(true);

    const category = await db.category.create({
      data: { id: randomUUID(), ownerProfileId: profileId, name: 'Chai', kind: 'expense' },
    });
    expect(category.serverSeq > a2.serverSeq).toBe(true);

    const t1 = await txn({ categoryId: category.id });
    expect(t1.serverSeq > category.serverSeq).toBe(true);
    const t2 = await db.transaction.update({
      where: { id: t1.id },
      data: { deletedAt: new Date() },
    });
    expect(t2.serverSeq > t1.serverSeq).toBe(true);
  });

  it('ignores a server_seq sent by a client', async () => {
    const t = await txn({ serverSeq: 1n });
    expect(t.serverSeq > 1n).toBe(true);
  });
});

describe('money invariants are enforced by the database', () => {
  it('amounts are positive, except adjustments which are signed and never zero', async () => {
    await expect(txn({ amount: 0n })).rejects.toThrow();
    await expect(txn({ amount: -1n })).rejects.toThrow();
    await expect(txn({ type: 'income', amount: -1n })).rejects.toThrow();
    await expect(txn({ type: 'adjustment', amount: 0n })).rejects.toThrow();
    await expect(txn({ amount: 1_000_000_000_000_001n })).rejects.toThrow();

    await expect(txn({ type: 'adjustment', amount: -500n })).resolves.toBeDefined();
    await expect(txn({ type: 'income', amount: 1_000_000_000_000_000n })).resolves.toBeDefined();
  });

  it('a transfer needs a different target account, and only transfers have one', async () => {
    await expect(txn({ type: 'transfer' })).rejects.toThrow();
    await expect(txn({ type: 'transfer', toAccountId: cash })).rejects.toThrow();
    await expect(txn({ type: 'expense', toAccountId: bank })).rejects.toThrow();
    await expect(txn({ type: 'transfer', toAccountId: randomUUID() })).rejects.toThrow();
    await expect(
      txn({ type: 'transfer', accountId: bank, toAccountId: cash }),
    ).resolves.toBeDefined();
  });

  it('rejects unknown sources and bad currencies', async () => {
    await expect(txn({ source: 'sms' })).rejects.toThrow();
    await expect(txn({ currency: 'pk' })).rejects.toThrow();
  });

  it('external_ref is unique per account, and optional', async () => {
    await txn({ externalRef: 'TID-1' });
    await expect(txn({ externalRef: 'TID-1' })).rejects.toThrow();
    await expect(txn({ externalRef: 'TID-1', accountId: bank })).resolves.toBeDefined();
    await txn({});
    await expect(txn({})).resolves.toBeDefined();
  });
});

describe('accounts and categories', () => {
  it('last4 holds exactly four digits, never a full number', async () => {
    for (const last4 of ['123', '12345', '12a4', '4111111111111111']) {
      await expect(account({ last4 })).rejects.toThrow();
    }
  });

  it('an account needs a live owner profile', async () => {
    await expect(account({ ownerProfileId: randomUUID() })).rejects.toThrow();
  });

  it('a category is for expense or income only', async () => {
    await expect(
      db.category.create({
        data: { id: randomUUID(), ownerProfileId: profileId, name: 'X', kind: 'transfer' },
      }),
    ).rejects.toThrow();
  });

  it('system rows have a key and no owner; user rows the reverse', async () => {
    const base = { name: 'X', kind: 'expense' as const };
    await expect(
      db.category.create({ data: { ...base, id: randomUUID() } }), // no owner, not system
    ).rejects.toThrow();
    await expect(
      db.category.create({
        data: { ...base, id: randomUUID(), ownerProfileId: profileId, systemKey: 'mine' },
      }),
    ).rejects.toThrow();
    await expect(
      db.category.create({
        data: { ...base, id: randomUUID(), ownerProfileId: profileId, isSystem: true },
      }),
    ).rejects.toThrow();
    await expect(
      db.category.create({
        data: { ...base, id: randomUUID(), isSystem: true, systemKey: 'rent' }, // duplicate key
      }),
    ).rejects.toThrow();
  });
});

describe('transaction tags', () => {
  function tag(transactionId: string, value: string) {
    return db.transactionTag.create({
      data: { id: randomUUID(), transactionId, profileId, tag: value },
    });
  }

  it('get a server_seq and stay unique per live (transaction, tag)', async () => {
    const t = await txn({});
    const a = await tag(t.id, 'eid');
    expect(a.serverSeq > t.serverSeq).toBe(true);
    await expect(tag(t.id, 'eid')).rejects.toThrow();

    // Removing (soft delete) then adding again is allowed.
    await db.transactionTag.update({ where: { id: a.id }, data: { deletedAt: new Date() } });
    await expect(tag(t.id, 'eid')).resolves.toBeDefined();
  });

  it('must be normalised', async () => {
    const t = await txn({});
    for (const bad of ['', 'Eid', ' eid', '#eid', 'x'.repeat(31)]) {
      await expect(tag(t.id, bad)).rejects.toThrow();
    }
    await expect(tag(t.id, 'عید')).resolves.toBeDefined();
  });
});

describe('payment methods', () => {
  it('accept the new built-in methods', async () => {
    for (const method of ['card_online', 'raast', 'nayapay', 'sadapay'] as const) {
      await expect(txn({ method })).resolves.toBeDefined();
    }
  });

  it('carry an own name only on "other"', async () => {
    await expect(txn({ method: 'other', methodLabel: 'Meezan app' })).resolves.toBeDefined();
    await expect(txn({ method: 'cash', methodLabel: 'Meezan app' })).rejects.toThrow();
    await expect(txn({ method: 'other', methodLabel: '  ' })).rejects.toThrow();
    await expect(txn({ method: 'other', methodLabel: 'x'.repeat(41) })).rejects.toThrow();
  });
});

describe('account balance checks', () => {
  it('store reconciled_at and bump server_seq', async () => {
    const before = await db.account.findUniqueOrThrow({ where: { id: cash } });
    expect(before.reconciledAt).toBeNull();
    const at = new Date('2026-11-29T10:00:00Z');
    const after = await db.account.update({ where: { id: cash }, data: { reconciledAt: at } });
    expect(after.reconciledAt).toEqual(at);
    expect(after.serverSeq > before.serverSeq).toBe(true);
  });
});

describe('budgets', () => {
  function budget(data: Partial<Prisma.BudgetUncheckedCreateInput> = {}) {
    return db.budget.create({
      data: {
        id: randomUUID(),
        profileId,
        periodStart: new Date('2026-11-01'),
        amount: 1_200_000n,
        ...data,
      },
    });
  }

  it('one live row per profile, category and month; get a server_seq', async () => {
    const total = await budget();
    expect(total.serverSeq > 0n).toBe(true);
    await expect(budget()).rejects.toThrow(); // second total for November
    await expect(budget({ periodStart: new Date('2026-12-01') })).resolves.toBeDefined();
    const food = await db.category.findFirstOrThrow({ where: { systemKey: 'food_groceries' } });
    await expect(budget({ categoryId: food.id })).resolves.toBeDefined();
    await expect(budget({ categoryId: food.id })).rejects.toThrow();
    await db.budget.update({ where: { id: total.id }, data: { deletedAt: new Date() } });
    await expect(budget()).resolves.toBeDefined();
  });

  it('start on the first of a month with an amount of zero or more', async () => {
    await expect(budget({ periodStart: new Date('2026-11-15') })).rejects.toThrow();
    await expect(budget({ amount: -1n })).rejects.toThrow();
    await expect(budget({ amount: 0n })).resolves.toBeDefined();
  });
});
