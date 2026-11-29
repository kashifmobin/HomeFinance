-- CreateEnum
CREATE TYPE "account_type" AS ENUM ('cash', 'bank', 'wallet', 'card', 'gullak', 'other');

-- CreateEnum
CREATE TYPE "txn_type" AS ENUM ('expense', 'income', 'transfer', 'adjustment');

-- CreateEnum
CREATE TYPE "pay_method" AS ENUM ('cash', 'card', 'bank_transfer', 'jazzcash', 'easypaisa', 'other_online', 'other');

-- CreateEnum
CREATE TYPE "purpose_type" AS ENUM ('spend', 'save', 'give');

-- CreateEnum
CREATE TYPE "visibility" AS ENUM ('private', 'family');

-- CreateTable
CREATE TABLE "accounts" (
    "id" UUID NOT NULL,
    "owner_profile_id" UUID NOT NULL,
    "family_id" UUID,
    "name" TEXT NOT NULL,
    "type" "account_type" NOT NULL,
    "provider" TEXT,
    "last4" TEXT,
    "currency" CHAR(3) NOT NULL DEFAULT 'PKR',
    "opening_balance" BIGINT NOT NULL DEFAULT 0,
    "held_by" UUID,
    "archived_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ(6),
    "device_id" TEXT,
    "version" INTEGER NOT NULL DEFAULT 1,
    "server_seq" BIGINT NOT NULL DEFAULT nextval('server_seq'::regclass),

    CONSTRAINT "accounts_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "categories" (
    "id" UUID NOT NULL,
    "owner_profile_id" UUID,
    "parent_id" UUID,
    "system_key" TEXT,
    "name" TEXT NOT NULL,
    "kind" "txn_type" NOT NULL,
    "icon" TEXT,
    "color" TEXT,
    "purpose" "purpose_type" NOT NULL DEFAULT 'spend',
    "is_system" BOOLEAN NOT NULL DEFAULT false,
    "archived_at" TIMESTAMPTZ(6),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ(6),
    "device_id" TEXT,
    "version" INTEGER NOT NULL DEFAULT 1,
    "server_seq" BIGINT NOT NULL DEFAULT nextval('server_seq'::regclass),

    CONSTRAINT "categories_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transactions" (
    "id" UUID NOT NULL,
    "profile_id" UUID NOT NULL,
    "type" "txn_type" NOT NULL,
    "account_id" UUID NOT NULL,
    "to_account_id" UUID,
    "amount" BIGINT NOT NULL,
    "currency" CHAR(3) NOT NULL DEFAULT 'PKR',
    "occurred_on" DATE NOT NULL,
    "occurred_at" TIMESTAMPTZ(6) NOT NULL,
    "method" "pay_method" NOT NULL DEFAULT 'cash',
    "category_id" UUID,
    "purpose" "purpose_type" NOT NULL DEFAULT 'spend',
    "note" TEXT,
    "counterparty" TEXT,
    "occasion_id" UUID,
    "goal_id" UUID,
    "bill_id" UUID,
    "loan_id" UUID,
    "recurring_id" UUID,
    "visibility" "visibility" NOT NULL DEFAULT 'private',
    "source" TEXT NOT NULL DEFAULT 'manual',
    "external_ref" TEXT,
    "institution" TEXT,
    "import_batch_id" UUID,
    "dedupe_hash" TEXT,
    "attachment_path" TEXT,
    "created_by" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ(6),
    "device_id" TEXT,
    "version" INTEGER NOT NULL DEFAULT 1,
    "server_seq" BIGINT NOT NULL DEFAULT nextval('server_seq'::regclass),

    CONSTRAINT "transactions_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "accounts_owner_profile_id_idx" ON "accounts"("owner_profile_id");

-- CreateIndex
CREATE INDEX "accounts_server_seq_idx" ON "accounts"("server_seq");

-- CreateIndex
CREATE UNIQUE INDEX "categories_system_key_key" ON "categories"("system_key");

-- CreateIndex
CREATE INDEX "categories_owner_profile_id_idx" ON "categories"("owner_profile_id");

-- CreateIndex
CREATE INDEX "categories_server_seq_idx" ON "categories"("server_seq");

-- CreateIndex
CREATE INDEX "transactions_account_id_idx" ON "transactions"("account_id");

-- CreateIndex
CREATE INDEX "transactions_to_account_id_idx" ON "transactions"("to_account_id");

-- CreateIndex
CREATE INDEX "transactions_category_id_idx" ON "transactions"("category_id");

-- CreateIndex
CREATE INDEX "transactions_server_seq_idx" ON "transactions"("server_seq");

-- AddForeignKey
ALTER TABLE "accounts" ADD CONSTRAINT "accounts_owner_profile_id_fkey" FOREIGN KEY ("owner_profile_id") REFERENCES "profiles"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "accounts" ADD CONSTRAINT "accounts_held_by_fkey" FOREIGN KEY ("held_by") REFERENCES "profiles"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "categories" ADD CONSTRAINT "categories_owner_profile_id_fkey" FOREIGN KEY ("owner_profile_id") REFERENCES "profiles"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "categories" ADD CONSTRAINT "categories_parent_id_fkey" FOREIGN KEY ("parent_id") REFERENCES "categories"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_profile_id_fkey" FOREIGN KEY ("profile_id") REFERENCES "profiles"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "accounts"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_to_account_id_fkey" FOREIGN KEY ("to_account_id") REFERENCES "accounts"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "categories"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_created_by_fkey" FOREIGN KEY ("created_by") REFERENCES "profiles"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- ---------- Hand-written (Prisma can't express these) ----------

-- Accounts
ALTER TABLE "accounts" ADD CONSTRAINT "accounts_name_check" CHECK (length(btrim("name")) BETWEEN 1 AND 60);
ALTER TABLE "accounts" ADD CONSTRAINT "accounts_currency_check" CHECK ("currency" ~ '^[A-Z]{3}$');
-- Label only: never more than the last 4 digits of a card or account number.
ALTER TABLE "accounts" ADD CONSTRAINT "accounts_last4_check" CHECK ("last4" IS NULL OR "last4" ~ '^[0-9]{4}$');
-- Same cap as Money.maxMinor / MAX_MINOR_UNITS. May be negative (a card that starts in debt).
ALTER TABLE "accounts" ADD CONSTRAINT "accounts_opening_balance_check" CHECK ("opening_balance" BETWEEN -1000000000000000 AND 1000000000000000);

-- Categories
ALTER TABLE "categories" ADD CONSTRAINT "categories_name_check" CHECK (length(btrim("name")) BETWEEN 1 AND 60);
ALTER TABLE "categories" ADD CONSTRAINT "categories_kind_check" CHECK ("kind" IN ('expense', 'income'));
-- System rows: no owner, has a key. User rows: an owner, no key.
ALTER TABLE "categories" ADD CONSTRAINT "categories_system_check" CHECK (
  ("is_system" AND "system_key" IS NOT NULL AND "owner_profile_id" IS NULL) OR
  (NOT "is_system" AND "system_key" IS NULL AND "owner_profile_id" IS NOT NULL)
);

-- Transactions
-- Positive, except adjustments: signed (reconciliation can raise or lower a balance), never 0.
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_amount_check" CHECK ("amount" > 0 OR ("type" = 'adjustment' AND "amount" <> 0));
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_amount_cap_check" CHECK ("amount" BETWEEN -1000000000000000 AND 1000000000000000);
-- A transfer has a different destination account; nothing else has one.
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_transfer_target_check" CHECK ("type" <> 'transfer' OR ("to_account_id" IS NOT NULL AND "to_account_id" <> "account_id"));
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_target_only_transfer_check" CHECK ("type" = 'transfer' OR "to_account_id" IS NULL);
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_currency_check" CHECK ("currency" ~ '^[A-Z]{3}$');
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_source_check" CHECK ("source" IN ('manual', 'pasted_text', 'shared_text', 'recurring', 'voice', 'import'));

-- List queries: a profile's live transactions, newest first.
CREATE INDEX "transactions_profile_occurred_idx" ON "transactions"("profile_id", "occurred_on" DESC) WHERE "deleted_at" IS NULL;
-- Dedupe for imported rows (bank/wallet transaction id).
CREATE UNIQUE INDEX "transactions_account_external_ref_key" ON "transactions"("account_id", "external_ref") WHERE "external_ref" IS NOT NULL;

-- Sync cursor (function from 20261115152532_auth).
CREATE TRIGGER "accounts_set_server_seq"
  BEFORE INSERT OR UPDATE ON "accounts"
  FOR EACH ROW EXECUTE FUNCTION set_server_seq();
CREATE TRIGGER "categories_set_server_seq"
  BEFORE INSERT OR UPDATE ON "categories"
  FOR EACH ROW EXECUTE FUNCTION set_server_seq();
CREATE TRIGGER "transactions_set_server_seq"
  BEFORE INSERT OR UPDATE ON "transactions"
  FOR EACH ROW EXECUTE FUNCTION set_server_seq();

-- Default categories: fixed ids and keys from shared/system_categories.json (the app seeds
-- the same rows). Names are the English fallback; the app translates by system_key.
INSERT INTO "categories" ("id", "system_key", "name", "kind", "purpose", "is_system") VALUES
  ('00000000-0000-4000-8000-000000000101', 'food_groceries', 'Food & groceries', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000102', 'eating_out', 'Eating out', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000103', 'transport_fuel', 'Transport & fuel', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000104', 'utilities', 'Utilities', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000105', 'rent', 'Rent', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000106', 'education', 'Education', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000107', 'health', 'Health', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000108', 'home_maintenance', 'Home maintenance', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000109', 'clothing', 'Clothing', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000110', 'entertainment', 'Entertainment', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000111', 'family_gifts', 'Family & gifts', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000112', 'charity', 'Charity, Sadaqah & Zakat', 'expense', 'give', true),
  ('00000000-0000-4000-8000-000000000113', 'savings', 'Savings', 'expense', 'save', true),
  ('00000000-0000-4000-8000-000000000114', 'debt_repayment', 'Debt repayment', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000115', 'other_expense', 'Other', 'expense', 'spend', true),
  ('00000000-0000-4000-8000-000000000201', 'salary', 'Salary', 'income', 'spend', true),
  ('00000000-0000-4000-8000-000000000202', 'business', 'Business', 'income', 'spend', true),
  ('00000000-0000-4000-8000-000000000203', 'pocket_money', 'Pocket money', 'income', 'spend', true),
  ('00000000-0000-4000-8000-000000000204', 'gift_eidi', 'Gift / Eidi', 'income', 'spend', true),
  ('00000000-0000-4000-8000-000000000205', 'refund', 'Refund', 'income', 'spend', true),
  ('00000000-0000-4000-8000-000000000206', 'loan_received', 'Loan received', 'income', 'spend', true),
  ('00000000-0000-4000-8000-000000000207', 'other_income', 'Other', 'income', 'spend', true);
