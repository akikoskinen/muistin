import { expect, test } from './fixtures';

test.describe('entries', () => {
  test('a logged-in user can create an entry and it appears in the list', async ({ page, authenticatedUser }) => {
    await page.getByRole('button', { name: 'New Entry' }).click();

    // The modal form only appears after the NewEntryHook has pushed the
    // current date to the server, so waiting for the date field also
    // verifies that the client-side hook ran.
    const modal = page.locator('#entry-modal');
    await expect(modal).toBeVisible();
    await expect(page.locator('#entry_entry_date')).toHaveValue(/^\d{4}-\d{2}-\d{2}$/);

    const content = `Browser test entry ${Date.now()}`;
    await page.locator('#entry_content').fill(content);
    await page.getByRole('button', { name: 'Save' }).click();

    await expect(modal).toBeHidden();
    await expect(page.getByText(content)).toBeVisible();
  });

  test('an existing entry can be opened and edited', async ({ page, authenticatedUser }) => {
    const original = `Original content ${Date.now()}`;
    await page.getByRole('button', { name: 'New Entry' }).click();
    await page.locator('#entry_content').fill(original);
    await page.getByRole('button', { name: 'Save' }).click();
    await expect(page.getByText(original)).toBeVisible();

    // Click the entry in the list to open it in the modal.
    await page.getByText(original).click();
    const modal = page.locator('#entry-modal');
    await expect(modal).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Edit Entry' })).toBeVisible();

    const updated = `Updated content ${Date.now()}`;
    await page.locator('#entry_content').fill(updated);
    await page.getByRole('button', { name: 'Save' }).click();

    await expect(modal).toBeHidden();
    await expect(page.getByText(updated)).toBeVisible();
    await expect(page.getByText(original)).toBeHidden();
  });

  test('an open new entry dialog keeps its text when the connection drops and returns', async ({ page, authenticatedUser }) => {
    await page.getByRole('button', { name: 'New Entry' }).click();

    const modal = page.locator('#entry-modal');
    await expect(modal).toBeVisible();
    await expect(page.locator('#entry_entry_date')).toHaveValue(/^\d{4}-\d{2}-\d{2}$/);

    const content = `Connection loss entry ${Date.now()}`;
    await page.locator('#entry_content').fill(content);
    // Let the debounced validate event reach the server.
    await page.waitForTimeout(1000);

    // Simulate losing the internet connection: the websocket disconnects and
    // LiveSocket notices it, showing the reconnect flash.
    await page.evaluate(() => window.liveSocket.disconnect());
    await expect(page.getByText("We can't find the internet")).toBeVisible();

    await page.evaluate(() => window.liveSocket.connect());
    await expect(page.getByText("We can't find the internet")).toBeHidden();

    await expect(modal).toBeVisible();
    await expect(page.locator('#entry_content')).toHaveValue(content);
  });
});
