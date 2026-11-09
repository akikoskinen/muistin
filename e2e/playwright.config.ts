import { defineConfig, devices } from '@playwright/test';

const baseURL = process.env.BASE_URL ?? 'http://localhost:4002';

export default defineConfig({
  testDir: './tests',
  outputDir: './test-results',
  fullyParallel: false,
  workers: 1,
  retries: process.env.CI ? 2 : 0,
  // Wait until the app under test responds before running the tests.
  // The command only keeps the webServer process alive while Playwright polls the url.
  webServer: {
    url: baseURL,
    command: 'sleep 600',
    reuseExistingServer: true,
    timeout: 180_000,
  },
  // The first requests after a cold server start can be slow.
  expect: { timeout: 15_000 },
  reporter: [
    ['list'],
    ['html', { open: 'never', outputFolder: './playwright-report' }],
  ],
  use: {
    baseURL,
    headless: true,
    viewport: { width: 1280, height: 900 },
    screenshot: 'only-on-failure',
    // Set E2E_VIDEO=all to record every test.
    video: process.env.E2E_VIDEO === 'all' ? 'on' : 'retain-on-failure',
    trace: 'on-first-retry',
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
  ],
});
