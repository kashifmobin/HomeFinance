-- CreateTable
CREATE TABLE "transaction_tags" (
    "id" UUID NOT NULL,
    "transaction_id" UUID NOT NULL,
    "profile_id" UUID NOT NULL,
    "tag" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ(6),
    "device_id" TEXT,
    "version" INTEGER NOT NULL DEFAULT 1,
    "server_seq" BIGINT NOT NULL DEFAULT nextval('server_seq'::regclass),

    CONSTRAINT "transaction_tags_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "transaction_tags_transaction_id_idx" ON "transaction_tags"("transaction_id");

-- CreateIndex
CREATE INDEX "transaction_tags_server_seq_idx" ON "transaction_tags"("server_seq");

-- AddForeignKey
ALTER TABLE "transaction_tags" ADD CONSTRAINT "transaction_tags_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "transactions"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transaction_tags" ADD CONSTRAINT "transaction_tags_profile_id_fkey" FOREIGN KEY ("profile_id") REFERENCES "profiles"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- ---------- Hand-written (Prisma can't express these) ----------

-- Normalised tags: 1-30 characters, lower-case, no leading '#', no outer spaces.
ALTER TABLE "transaction_tags" ADD CONSTRAINT "transaction_tags_tag_check" CHECK (
  length("tag") BETWEEN 1 AND 30 AND "tag" = lower("tag") AND "tag" = btrim("tag") AND left("tag", 1) <> '#'
);

-- One live row per (transaction, tag); re-adding a removed tag inserts a new row.
CREATE UNIQUE INDEX "transaction_tags_live_key" ON "transaction_tags"("transaction_id", "tag") WHERE "deleted_at" IS NULL;
-- Search by tag within a profile.
CREATE INDEX "transaction_tags_profile_tag_idx" ON "transaction_tags"("profile_id", "tag") WHERE "deleted_at" IS NULL;

-- Sync cursor (function from 20261115152532_auth).
CREATE TRIGGER "transaction_tags_set_server_seq"
  BEFORE INSERT OR UPDATE ON "transaction_tags"
  FOR EACH ROW EXECUTE FUNCTION set_server_seq();
