import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    include: ['tests/**/*.test.ts'],
    globalSetup: ['tests/global-setup.ts'],
    setupFiles: ['tests/setup-env.ts'],
    environment: 'node',
    // DB tests share one database; run files one at a time to keep them deterministic.
    fileParallelism: false,
  },
});
