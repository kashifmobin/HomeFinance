-- AlterEnum
-- This migration adds more than one value to an enum.
-- With PostgreSQL versions 11 and earlier, this is not possible
-- in a single migration. This can be worked around by creating
-- multiple migrations, each migration adding only one value to
-- the enum.


ALTER TYPE "pay_method" ADD VALUE 'card_online';
ALTER TYPE "pay_method" ADD VALUE 'raast';
ALTER TYPE "pay_method" ADD VALUE 'nayapay';
ALTER TYPE "pay_method" ADD VALUE 'sadapay';

-- AlterTable
ALTER TABLE "transactions" ADD COLUMN     "method_label" TEXT;

-- ---------- Hand-written ----------
-- Only an `other` method carries the person's own name, 1-40 characters.
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_method_label_check" CHECK (
  "method_label" IS NULL OR ("method" = 'other' AND length(btrim("method_label")) BETWEEN 1 AND 40)
);
