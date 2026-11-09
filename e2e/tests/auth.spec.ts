import { expect, test } from '@playwright/test';
import { logIn, registerUser } from './helpers';

test.describe('authentication', () => {
  test('a new user can register and then log in through the UI', async ({ page }) => {
    const { username, password } = await registerUser(page);

    await logIn(page, username, password);

    await expect(page.getByRole('heading', { name: 'Your Entries' })).toBeVisible();
  });

  test('logging in with a wrong password shows an error', async ({ page }) => {
    const { username } = await registerUser(page);

    await page.goto('/users/log-in');
    await page.getByLabel('Username').fill(username);
    await page.getByLabel('Password').fill('wrong password');
    await page.getByRole('button', { name: 'Log in only this time' }).click();

    await expect(page).toHaveURL(/\/users\/log-in/);
    await expect(page.getByText('Invalid username or password')).toBeVisible();
  });
});
