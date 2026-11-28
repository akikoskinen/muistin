import { expect, test as base } from '@playwright/test';
import { logIn, PASSWORD, User } from './helpers';

/**
 * Fixed user seeded into the e2e database.
 */
const E2E_USER = { username: 'e2euser', password: PASSWORD };

export const test = base.extend<{ authenticatedUser: User }>({
  authenticatedUser: async ({ page }, use) => {
    await logIn(page, E2E_USER.username, E2E_USER.password);
    await use(E2E_USER);
  },
});

export { expect };
