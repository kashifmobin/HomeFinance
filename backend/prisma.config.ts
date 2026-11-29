import 'dotenv/config';
import { defineConfig } from 'prisma/config';

// Prisma 7 reads the connection string here (not in schema.prisma).
// `prisma generate` does not need a database, so a missing DATABASE_URL is allowed;
// migrate commands fail with a clear connection error instead.
export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: { path: 'prisma/migrations' },
  datasource: {
    url: process.env.DATABASE_URL ?? '',
  },
});
