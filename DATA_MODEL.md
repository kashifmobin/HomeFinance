# Data Model

PostgreSQL on the server; the same tables (minus RLS) in Drift/SQLite on the device. UUID primary keys generated on the device. All tables below also carry the **sync columns**:

```
id uuid pk, created_at timestamptz, updated_at timestamptz,
deleted_at timestamptz null, device_id text, version int default 1
```
(Omitted from each table below for brevity.)

On the server every synced table also has `server_seq bigint`, assigned from a global sequence on every insert or update (trigger). It is the pull cursor for sync, so client clock skew cannot lose changes. The sequence is `server_seq` and the shared trigger function is `set_server_seq()`; each new synced table adds `CREATE TRIGGER <table>_set_server_seq BEFORE INSERT OR UPDATE ... EXECUTE FUNCTION set_server_seq()` in its migration.

Auth tables (`users`, `sessions`, `refresh_tokens`, `otp_codes`, `devices`, `audit_log`) are server-only and not synced. A user's own profile is created by the server at sign-up (server-generated UUID) and reaches the device on sign-in; all other rows get device-generated UUIDs.

## Concepts

- **User**: a person with a login.
- **Profile**: a person in the ledger. Usually a user's own profile; or a **managed child profile** with no login. Money belongs to profiles.
- **Family**: a group of profiles with roles.
- **Account**: a place where money sits (cash, bank, wallet, gullak). Owned by a profile (or the family for shared cash).
- **Transaction**: a movement. Types: `expense`, `income`, `transfer`, `adjustment`.
- **Goal**: money set aside for something; has contributions.

## Schema (PostgreSQL)

```sql
create type profile_kind   as enum ('user','managed');
create type family_role    as enum ('owner','parent','adult','teen','child');
create type account_type   as enum ('cash','bank','wallet','card','gullak','other');
create type txn_type       as enum ('expense','income','transfer','adjustment');
create type pay_method     as enum ('cash','card','bank_transfer','jazzcash','easypaisa','other_online','other',
                                    'card_online','raast','nayapay','sadapay');  -- append only
create type purpose_type   as enum ('spend','save','give');       -- spent / saved / charity
create type visibility     as enum ('private','family');
create type goal_scope     as enum ('personal','family');
create type recur_freq     as enum ('daily','weekly','monthly','yearly');

-- Authentication (owned by our backend)
create table users (
  id uuid primary key,
  email citext unique,
  phone text unique,
  password_hash text,                              -- null if OTP/social only
  google_sub text unique,
  apple_sub text unique,
  email_verified_at timestamptz, phone_verified_at timestamptz,
  status text not null default 'active',           -- active | locked | deleted
  locked_until timestamptz,                        -- temporary lock after 10 failed codes in an hour
  locale text default 'en',
  created_at timestamptz default now(), updated_at timestamptz default now()
);

create table sessions (                            -- one sign-in on one device; the access token's `sid`
  id uuid primary key,
  user_id uuid not null references users(id),
  device_id uuid,
  ip inet, user_agent text,
  created_at timestamptz default now(), last_used_at timestamptz default now(),
  expires_at timestamptz not null,                 -- absolute limit (90 days); refresh can't extend it
  revoked_at timestamptz, revoke_reason text       -- logout | revoked_by_user | token_reuse
);

create table refresh_tokens (
  id uuid primary key,
  user_id uuid not null references users(id),
  device_id uuid,
  token_hash text not null unique,                 -- SHA-256; never store the raw token
  token_family uuid not null references sessions(id), -- reuse of an old token revokes the session
  expires_at timestamptz not null,                 -- 30 days, capped at the session's expires_at
  revoked_at timestamptz, replaced_by uuid,
  created_at timestamptz default now(), ip inet, user_agent text
);

create table otp_codes (
  id uuid primary key,
  contact text not null,                           -- lower-cased email
  purpose text not null default 'login',
  code_hash text not null,                         -- HMAC-SHA256 with a server secret; never the raw code
  attempts int default 0, expires_at timestamptz not null, consumed_at timestamptz,
  created_at timestamptz default now()             -- for resend throttling
);

create table devices (
  id uuid primary key,
  user_id uuid not null references users(id),
  platform text not null,                          -- android | ios
  push_token text, app_version text, last_seen_at timestamptz
);

create table profile_login_codes (                 -- upgrade a managed profile to its own login
  id uuid primary key,
  profile_id uuid not null references profiles(id),
  code_hash text not null, created_by uuid not null references profiles(id),
  expires_at timestamptz not null, redeemed_at timestamptz
);

create table audit_log (
  id bigserial primary key,
  user_id uuid, profile_id uuid,
  action text not null, entity text, entity_id uuid,
  ip inet, meta jsonb, at timestamptz default now()
);

create table idempotency_keys (
  key text not null, user_id uuid not null,
  response jsonb, created_at timestamptz default now(),
  primary key (key, user_id)
);

-- People
create table profiles (
  id uuid primary key,
  user_id uuid references users(id),               -- null for managed child profiles; set when upgraded to own login
  kind profile_kind not null,
  display_name text not null,
  avatar text,
  birth_date date,
  currency char(3) not null default 'PKR',
  locale text default 'en',
  managed_by uuid references profiles(id),         -- parent for managed profiles
  created_at timestamptz default now(), updated_at timestamptz default now(),
  deleted_at timestamptz, device_id text, version int default 1
);

create table families (
  id uuid primary key,
  name text not null,
  created_by uuid not null references profiles(id),
  -- sync columns
  created_at timestamptz default now(), updated_at timestamptz default now(),
  deleted_at timestamptz, device_id text, version int default 1
);

create table family_members (
  id uuid primary key,
  family_id uuid not null references families(id),
  profile_id uuid not null references profiles(id),
  role family_role not null,
  default_visibility visibility not null default 'private',  -- parent can force 'family' for children
  joined_at timestamptz default now(),
  unique (family_id, profile_id),
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);

create table family_invites (
  id uuid primary key,
  family_id uuid not null references families(id),
  invited_by uuid not null references profiles(id),
  role family_role not null,
  token text unique not null,
  contact text, expires_at timestamptz, accepted_at timestamptz
);

-- Money holders
create table accounts (
  id uuid primary key,
  owner_profile_id uuid not null references profiles(id),
  family_id uuid references families(id),          -- set for shared family accounts
  name text not null,
  type account_type not null,
  provider text,                                   -- 'HBL','JazzCash','Easypaisa',... (JazzCash/Easypaisa = wallet + provider)
  last4 text check (last4 ~ '^[0-9]{4}$'),         -- label only
  currency char(3) not null default 'PKR',
  opening_balance bigint not null default 0,       -- minor units; may be negative (card in debt)
  held_by uuid references profiles(id),            -- parent holds a child's money
  archived_at timestamptz,
  reconciled_at timestamptz,                       -- last balance check, adjusted or not (ACC-03, FAST-12)
  created_at timestamptz default now(), updated_at timestamptz default now(),
  deleted_at timestamptz, device_id text, version int default 1
);

create table categories (
  id uuid primary key,
  owner_profile_id uuid references profiles(id),   -- null = system default
  parent_id uuid references categories(id),
  system_key text unique,                          -- system rows only, e.g. 'food_groceries'
  name text not null,                              -- system rows: English fallback
  kind txn_type not null check (kind in ('expense','income')),
  icon text, color text,
  purpose purpose_type not null default 'spend',   -- e.g. Charity => 'give'
  is_system boolean not null default false,
  archived_at timestamptz,
  created_at timestamptz default now(),
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1,
  -- system rows: no owner, has a key; user rows: an owner, no key
  check ((is_system and system_key is not null and owner_profile_id is null)
      or (not is_system and system_key is null and owner_profile_id is not null))
);
-- System categories have fixed ids and keys listed in shared/system_categories.json; the
-- server migration and the app seed the same rows. The app shows their names from the .arb
-- files by system_key (English and Urdu); a user's own categories show `name` as typed.

-- Gifts / occasions
create table occasions (
  id uuid primary key,
  owner_profile_id uuid not null references profiles(id),
  name text not null,                              -- 'Eid-ul-Fitr 2026'
  kind text not null,                              -- eid_fitr, eid_adha, birthday, wedding, other
  occasion_date date not null,
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);

-- Ledger
create table transactions (
  id uuid primary key,
  profile_id uuid not null references profiles(id),     -- whose money
  type txn_type not null,
  account_id uuid not null references accounts(id),
  to_account_id uuid references accounts(id),           -- for transfers
  amount bigint not null,                               -- minor units, |amount| <= 10^15
  -- positive, except adjustments: signed (reconciliation raises or lowers a balance), never 0
  currency char(3) not null default 'PKR',
  occurred_on date not null,
  occurred_at timestamptz not null,
  method pay_method not null default 'cash',
  method_label text,                                    -- own name for method 'other' ("Meezan app"), 1-40 chars
  category_id uuid references categories(id),
  purpose purpose_type not null default 'spend',
  note text,                                            -- the "why"
  counterparty text,                                    -- "who or where": merchant / person / place / who gave (TXN-05)
  occasion_id uuid references occasions(id),
  goal_id uuid,                                         -- FK to goals added below
  bill_id uuid,                                         -- FK to bills added below
  loan_id uuid,                                         -- FK to loans added below
  recurring_id uuid,
  visibility visibility not null default 'private',
  source text not null default 'manual',                -- manual | pasted_text | shared_text | recurring | voice | import
  external_ref text,                                    -- bank/wallet transaction ID for dedupe
  institution text,                                     -- 'nayapay','ubl','easypaisa',... for imported rows
  import_batch_id uuid,                                 -- set for rows created by a statement import
  dedupe_hash text,                                     -- hash of (account, date, amount, normalised description)
  attachment_path text,
  created_by uuid references profiles(id),              -- parent entering for child
  created_at timestamptz default now(), updated_at timestamptz default now(),
  deleted_at timestamptz, device_id text, version int default 1,
  check (amount > 0 or (type = 'adjustment' and amount <> 0)),
  check (type <> 'transfer' or (to_account_id is not null and to_account_id <> account_id)),
  check (type = 'transfer' or to_account_id is null)
);
-- Foreign keys to tables that don't exist yet (occasions, goals, bills, loans, recurring_rules,
-- import_batches; accounts.family_id -> families) are added in the phase that creates them.
-- A transaction's amount and currency are its account's currency (enforced on write).
create index on transactions (profile_id, occurred_on desc) where deleted_at is null;
create index on transactions (account_id);
create index on transactions (category_id);
create unique index on transactions (account_id, external_ref) where external_ref is not null;

-- Statement imports (CSV/PDF) and, later, open-banking feeds
create table import_batches (
  id uuid primary key,
  profile_id uuid not null references profiles(id),
  account_id uuid not null references accounts(id),
  institution text not null,
  source text not null,                         -- csv | pdf | share | open_banking
  period_start date, period_end date,
  rows_total int, rows_imported int, rows_duplicate int,
  opening_balance bigint, closing_balance bigint, -- from the statement, used to verify the import
  status text not null default 'review',        -- review | completed | discarded
  created_at timestamptz default now(), updated_at timestamptz default now(),
  deleted_at timestamptz, device_id text, version int default 1
);
-- the raw statement file is parsed on the device and never uploaded or stored

create table transaction_tags (                    -- synced (sync columns, server_seq trigger)
  id uuid primary key,
  transaction_id uuid not null references transactions(id),
  profile_id uuid not null references profiles(id),  -- the transaction's profile (authz filter, no join)
  tag text not null,                                 -- normalised: trimmed, lower-case, no leading '#', 1-30 chars
  created_at timestamptz default now(), updated_at timestamptz default now(),
  deleted_at timestamptz, device_id text, version int default 1
);
create unique index on transaction_tags (transaction_id, tag) where deleted_at is null;
create index on transaction_tags (profile_id, tag) where deleted_at is null;
-- Removing a tag soft-deletes its row; adding it again inserts a new row. At most 10 per entry.

-- Pending items from pasted/shared text or imported statements, before the user confirms
create table pending_captures (
  id uuid primary key,
  profile_id uuid not null references profiles(id),
  raw_text text not null,                       -- pasted text; stays on device; never synced
  parsed jsonb,
  status text not null default 'pending',       -- pending | accepted | ignored
  transaction_id uuid references transactions(id),
  captured_at timestamptz default now()
);

-- Budgets
create table budgets (
  id uuid primary key,
  profile_id uuid references profiles(id),
  family_id uuid references families(id),
  category_id uuid references categories(id),   -- null = total budget
  period_start date not null,                   -- first day of month; applies from then on
  amount bigint not null check (amount >= 0),   -- 0 = no budget from this month
  created_at timestamptz default now(),
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);
-- A budget repeats every month: the row in force for a month is the latest period_start on or
-- before it, per (profile, category; null = month total). Changing a budget writes a row for
-- the current month, so earlier months keep what they had. One live row per
-- (profile, category, month).

-- Goals
create table goals (
  id uuid primary key,
  scope goal_scope not null,
  owner_profile_id uuid references profiles(id),
  family_id uuid references families(id),
  name text not null,
  target_amount bigint not null,
  target_date date,
  icon text, image_path text,
  status text not null default 'active',         -- active | achieved | cancelled
  achieved_at timestamptz,
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);

create table goal_contributions (
  id uuid primary key,
  goal_id uuid not null references goals(id),
  profile_id uuid not null references profiles(id),
  amount bigint not null,                        -- positive = add, negative = withdraw
  from_account_id uuid references accounts(id),
  occurred_on date not null,
  note text,
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);

-- Bills & recurring
create table bills (
  id uuid primary key,
  owner_profile_id uuid not null references profiles(id),
  family_id uuid references families(id),
  name text not null,
  category_id uuid references categories(id),
  amount bigint,                                 -- null when variable
  repeat_months int not null default 1 check (repeat_months in (1,3,6,12)),
  due_day int check (due_day between 1 and 31),
  next_due date not null,
  remind_days_before int default 3,
  default_account_id uuid references accounts(id),
  for_profile_id uuid references profiles(id),   -- e.g. school fee for a child
  active boolean default true,
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);

create table recurring_rules (
  id uuid primary key,
  profile_id uuid not null references profiles(id),
  template jsonb not null,                       -- fields of the transaction to create
  freq recur_freq not null,
  interval int not null default 1,
  next_run date not null,
  end_date date,
  active boolean default true,
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);

-- Favourites for one-tap entry. Phase 1 suggests favourites from history without this table
-- (TransactionsDao.repeatSuggestions); the table arrives with pin/rename/hide in Phase 2.
create table favourites (
  id uuid primary key,
  profile_id uuid not null references profiles(id),
  label text not null,
  template jsonb not null,                       -- amount, category, method, account
  use_count int default 0, last_used_at timestamptz,
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);

-- Lend / borrow
create table loans (
  id uuid primary key,
  profile_id uuid not null references profiles(id),
  direction text not null check (direction in ('lent','borrowed')),
  person_name text not null,
  principal bigint not null,
  opened_on date not null,
  due_on date,
  note text,
  status text not null default 'open',           -- open | settled
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);
-- repayments are normal transactions with loan_id set

-- Committee (BC) – phase 2
create table committees (
  id uuid primary key,
  profile_id uuid not null references profiles(id),
  name text not null,
  monthly_amount bigint not null,
  members int not null,
  my_turn int,
  start_date date not null,
  updated_at timestamptz default now(), deleted_at timestamptz, device_id text, version int default 1
);

alter table transactions
  add foreign key (goal_id) references goals(id),
  add foreign key (bill_id) references bills(id),
  add foreign key (loan_id) references loans(id),
  add foreign key (recurring_id) references recurring_rules(id);

-- Sync bookkeeping (server)
create table sync_log (
  id bigserial primary key,
  profile_id uuid, table_name text, row_id uuid, op text, at timestamptz default now()
);
```

## Device-only tables (Drift/SQLite, never synced)

```sql
create table app_settings (               -- exactly one row (id = 1)
  id integer primary key check (id = 1),
  install_id text not null,               -- UUID created once per install; sent as deviceId at sign-in
  locale text check (locale in ('en','ur')), -- null = follow the phone
  theme_mode text not null default 'system', -- system | light | dark
  onboarding_completed_at text,           -- ISO-8601 UTC
  current_profile_id text,                -- signed-in user's own profile; null when signed out
  nudge_minutes integer                   -- evening reminder time, minutes after midnight; null = off (FAST-06)
);
```

On the device, synced tables use the same names and columns as the server, with `server_seq` nullable (set when a row arrives from the server). Tables are added in the phase that first needs them (see ARCHITECTURE.md "App setup notes").

## Derived values (do not store, compute)

- **Account balance** = `opening_balance`
  + incomes into the account
  − expenses from the account
  − transfers out + transfers in
  ± adjustments
  − goal contributions funded from the account (+ withdrawals).
  Over rows with `deleted_at is null`. On the device: `AccountsDao.watchBalances` / `balanceOf`
  (one SQL query, nothing stored); goal contributions join in Phase 2. The profile total is
  summed per currency and includes archived accounts (they still hold money).
- **Goal saved amount** = `sum(goal_contributions.amount)`.
- **Budget used** = sum of expenses in the category and month; for the month total, all expenses except those with purpose `save` (putting money aside is not overspending). Transfers and adjustments never count. States: under 80%, 80–100% ("near"), over (integer maths).
- **Saved / Spent / Given** = group transactions by `purpose` (goal contributions count as `save`).
- **Held-by-parent balance** for a child = balance of child's accounts where `held_by` is set.

Provide SQL views / Drift queries for these, and unit-test them.

## Authorization rules (enforced in the backend API)

These rules live in the backend `authz` module (see BACKEND.md) and are covered by a permission-matrix test. PostgreSQL RLS may be added later as a second layer.

| Data | Who can read | Who can write |
| --- | --- | --- |
| Own `private` transactions | Owner profile (and its managing parent for managed children) | Owner / managing parent |
| `family` transactions | Family members whose role allows (see below) | Owner / managing parent |
| Child transactions | The child (if has login), managing parent(s), owner | Managing parent; child per role |
| Family goals | All family members | Members add contributions; parents/owner edit goal |
| Family bills | Owner, parents, adults | Owner, parents |
| Accounts | Owner profile; family accounts: family members | Owner |
| Invites | Family owner/parents | Owner/parents |

Role capabilities:
- **owner/parent:** manage family, see all `family`-visible data and managed children's data, create goals/bills.
- **adult:** own data, shared family data, family goals/bills (read), contribute.
- **teen:** own data, restricted view of family (goals), parent can see teen's `family`-visible entries only if default visibility says so.
- **child:** own simple data, own goals, family goals (progress only).

**Managed → own login:** a parent creates a one-time code for a managed profile; the child signs up and redeems it, which sets `profiles.user_id` on the existing profile. History and accounts stay; the parent keeps oversight according to the role and visibility defaults.

## Default seed
System categories listed in FEATURES.md, with fixed ids in `shared/system_categories.json` (seeded by the server migration and by the app on create/upgrade); default accounts proposed at onboarding (Cash, Bank, Wallet); default currency PKR; payment methods enumerated above.

## Migrations
- Server: Prisma migrations in `backend/prisma/migrations/` (with custom SQL for enums, partial indexes, check constraints and triggers), never edit applied migrations; changes stay backward compatible for one release so older app versions keep working.
- Device: Drift `schemaVersion` + `MigrationStrategy`, with tests that upgrade from every earlier version.
