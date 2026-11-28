import { expect, Page } from '@playwright/test';

export const PASSWORD = 'hello world!';

export type User = { username: string; password: string };

export function uniqueUsername(): string {
  return `user${Date.now()}${Math.floor(Math.random() * 100000)}`;
}

/**
 * Registers a new account through the registration form.
 */
export async function registerUser(page: Page): Promise<User> {
  const username = uniqueUsername();

  await page.goto('/users/register');
  await page.getByLabel('Username').fill(username);
  await page.getByLabel('Password', { exact: true }).fill(PASSWORD);
  await page.getByLabel('Confirm password').fill(PASSWORD);
  await page.getByRole('button', { name: 'Create an account' }).click();

  // The first request after server startup can be slow (template compilation),
  // so allow extra time for the redirect.
  await expect(page).toHaveURL(/\/users\/log-in/, { timeout: 15_000 });
  await expect(page.getByText('Account created successfully!')).toBeVisible();

  return { username, password: PASSWORD };
}

/** Logs in through the login form and waits until the home page is shown. */
export async function logIn(
  page: Page,
  username: string,
  password: string,
): Promise<void> {
  await page.goto('/users/log-in');
  await page.getByLabel('Username').fill(username);
  await page.getByLabel('Password').fill(password);
  await page.getByRole('button', { name: 'Log in only this time' }).click();

  await expect(page).toHaveURL(/\/$/);
  await expect(page.getByRole('heading', { name: 'Your Entries' })).toBeVisible();
}
