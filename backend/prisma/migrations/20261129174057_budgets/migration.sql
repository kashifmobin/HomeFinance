-- CreateTable
CREATE TABLE "budgets" (
    "id" UUID NOT NULL,
    "profile_id" UUID NOT NULL,
    "family_id" UUID,
    "category_id" UUID,
    "period_start" DATE NOT NULL,
    "amount" BIGINT NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ(6),
    "device_id" TEXT,
    "version" INTEGER NOT NULL DEFAULT 1,
    "server_seq" BIGINT NOT NULL DEFAULT nextval('server_seq'::regclass),

    CONSTRAINT "budgets_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "budgets_profile_id_idx" ON "budgets"("profile_id");

-- CreateIndex
CREATE INDEX "budgets_server_seq_idx" ON "budgets"("server_seq");

-- AddForeignKey
ALTER TABLE "budgets" ADD CONSTRAINT "budgets_profile_id_fkey" FOREIGN KEY ("profile_id") REFERENCES "profiles"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "budgets" ADD CONSTRAINT "budgets_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "categories"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- ---------- Hand-written ----------
ALTER TABLE "budgets" ADD CONSTRAINT "budgets_amount_check" CHECK ("amount" BETWEEN 0 AND 1000000000000000);
ALTER TABLE "budgets" ADD CONSTRAINT "budgets_period_start_check" CHECK (extract(day FROM "period_start") = 1);
-- One live row per profile, category (null = month total) and starting month.
CREATE UNIQUE INDEX "budgets_live_key" ON "budgets"("profile_id", COALESCE("category_id", '00000000-0000-0000-0000-000000000000'::uuid), "period_start") WHERE "deleted_at" IS NULL;

CREATE TRIGGER "budgets_set_server_seq"
  BEFORE INSERT OR UPDATE ON "budgets"
  FOR EACH ROW EXECUTE FUNCTION set_server_seq();
