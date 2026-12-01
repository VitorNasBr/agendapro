import { defineConfig } from 'vitest/config';

export const TEST_DATABASE_URL =
  process.env.TEST_DATABASE_URL ?? 'postgresql://agendapro:agendapro@localhost:5432/agendapro_test?schema=public';

export default defineConfig({
  test: {
    env: { DATABASE_URL: TEST_DATABASE_URL, JWT_SECRET: 'segredo-de-teste' },
    globalSetup: ['./test/global-setup.ts'],
    fileParallelism: false,
    testTimeout: 20_000,
    hookTimeout: 120_000,
  },
});
