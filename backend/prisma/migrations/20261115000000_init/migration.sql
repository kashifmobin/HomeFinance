-- Phase 0 baseline. Hand-written: Prisma's schema file can't express these.

-- Case-insensitive text for emails (trusted extension, needs CREATE on the database).
CREATE EXTENSION IF NOT EXISTS citext;

-- Global change counter for sync. Every synced row gets server_seq = nextval('server_seq')
-- on insert/update via a trigger (added with the first synced table). Pull cursors use it,
-- never client clocks. See BACKEND.md "Sync API".
CREATE SEQUENCE IF NOT EXISTS server_seq AS BIGINT START WITH 1 INCREMENT BY 1 NO CYCLE;
