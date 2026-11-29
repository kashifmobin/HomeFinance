import 'dotenv/config';

// Tests never touch the dev database: point DATABASE_URL at the test database.
process.env.NODE_ENV = 'test';
if (process.env.TEST_DATABASE_URL) {
  process.env.DATABASE_URL = process.env.TEST_DATABASE_URL;
}
