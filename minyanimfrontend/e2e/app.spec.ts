import { Page, expect, test } from '@playwright/test';

// Flows a member, an admin and the root user go through. Selectors use visible text and
// form field ids only, so the same suite also ran against the previous AngularJS app.
// Expects a freshly seeded database (root user yhoshua6@gmail.com / 123456).

const ROOT = { email: 'yhoshua6@gmail.com', password: '123456' };

/** In-app navigation (a full page load always starts at the home page). */
async function goTo(page: Page, hash: string) {
  await page.evaluate((h) => (window.location.hash = h), hash);
}

async function signIn(page: Page, email = ROOT.email, password = ROOT.password) {
  await page.goto('/');
  await page.getByRole('link', { name: 'Sing in' }).click();
  await page.locator('#correo').fill(email);
  await page.locator('#contra').fill(password);
  await page.getByRole('button', { name: 'Sign in' }).click();
}

const today = () => {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
};

test('home page shows the pitch, store links and sign in', async ({ page }) => {
  await page.goto('/');
  await expect(
    page.getByRole('heading', { name: /helps to schedule meetings for minyan/ }),
  ).toBeVisible();
  await expect(page.getByRole('link', { name: 'Sing in' })).toBeVisible();
  await expect(page.locator('a[href*="play.google.com"]')).toBeVisible();
  await expect(page.locator('a[href*="apps.apple.com"]')).toBeVisible();
});

test('a deep link on first load lands on the home page', async ({ page }) => {
  await page.goto('/#/login');
  await expect(page).toHaveURL(/#\/$/);
});

test('wrong credentials show an error', async ({ page }) => {
  await signIn(page, ROOT.email, 'wrong-password');
  await expect(page.getByText('Email or password are wrong')).toBeVisible();
});

test('forgot password with an unknown email shows an error', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('link', { name: 'Sing in' }).click();
  await page.getByRole('link', { name: 'Forgot password' }).click();
  await page.locator('#correo').fill('nobody@example.com');
  await page.getByRole('button', { name: 'Send me a new password' }).click();
  await expect(page.getByText('Wrong email address')).toBeVisible();
});

test('root signs in, sees the menu and an empty day, and logs out', async ({ page }) => {
  await signIn(page);
  await expect(page).toHaveURL(/#\/dashboard\/minyan$/);
  await expect(page.getByRole('heading', { name: 'Josue Hernandez Mateo' })).toBeVisible();
  await expect(page.getByText('Sorry. No appointments registered for today.')).toBeVisible();

  const sidebar = page.locator('#mySidebar');
  for (const item of [
    'Minyan',
    'Profile',
    'Synagogues',
    'Users',
    'User Types',
    'Schedule',
    'Log Out',
  ]) {
    await expect(sidebar.getByText(item, { exact: true })).toHaveCount(1);
  }
  await page.locator('#menu1').click();
  await sidebar.getByText('Log Out').click();
  await expect(page).toHaveURL(/#\/$/);
});

test('a member registers into an existing synagogue and can sign in', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('link', { name: 'Sing in' }).click();
  await page.getByRole('link', { name: 'Create account' }).click();
  await page.getByRole('link', { name: 'Find my Synagogue' }).click();
  await page.getByPlaceholder('Search by name').fill('island');
  await expect(page.getByRole('heading', { name: 'Island Synagogue' })).toBeVisible();
  await page.getByText('Add me to this Synagogue').click();

  await expect(page.getByText('You will be added to Island Synagogue')).toBeVisible();
  await page.locator('#name').fill('Ana');
  await page.locator('#lastname').fill('Levi');
  await page.locator('#email').fill('ana.e2e@example.com');
  await page.locator('#phone').pressSequentially('+12065550101');
  await page.getByRole('button', { name: 'Save' }).click();

  await expect(page).toHaveURL(/#\/login$/);
  await expect(
    page.getByText('Success! User added, your password has been seed to your email'),
  ).toBeVisible();
  await page.locator('#correo').fill('ana.e2e@example.com');
  await page.locator('#contra').fill('123456');
  await page.getByRole('button', { name: 'Sign in' }).click();
  // The previous app failed here: its API clients kept the empty token they were created with
  // during registration, so the dashboard's first requests went out unauthenticated.
  await expect(page.getByRole('heading', { name: 'Ana Levi' })).toBeVisible();

  // Members only get Minyan and Profile on a desktop screen.
  const sidebar = page.locator('#mySidebar');
  await expect(sidebar.getByText('Users', { exact: true })).toHaveCount(0);
  await expect(sidebar.getByText('Profile', { exact: true })).toHaveCount(1);
});

test('registering twice with the same email is refused', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('link', { name: 'Sing in' }).click();
  await page.getByRole('link', { name: 'Create account' }).click();
  await page.getByRole('link', { name: 'Find my Synagogue' }).click();
  await page.getByText('Add me to this Synagogue').first().click();
  await page.locator('#name').fill('Again');
  await page.locator('#lastname').fill('Root');
  await page.locator('#email').fill(ROOT.email);
  await page.locator('#phone').pressSequentially('+12065550109');
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('Looks like you already have an account.')).toBeVisible();
});

test('an appointment for today can be answered and shows who is coming', async ({ page }) => {
  await signIn(page);
  await expect(page.getByRole('heading', { name: 'Josue Hernandez Mateo' })).toBeVisible();
  await goTo(page, '#/dashboard/addPray');

  await page.locator('label.switch').first().click(); // special appointment
  await page.locator('#name').fill('Mincha E2E');
  await page.locator('#description').fill('Yahrzeit');
  await page.locator('#from').fill(today());
  await page.locator('#hour').fill('23:59');
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('Success! appointment added')).toBeVisible();

  await goTo(page, '#/dashboard/minyan');
  await expect(page.locator('.panel-title', { hasText: 'Mincha E2E' })).toBeVisible();
  await expect(page.getByText('Yahrzeit')).toBeVisible();
  await page.getByRole('button', { name: 'I will be there' }).click();
  await expect(page.locator('.list-group-item-success', { hasText: 'Josue' })).toBeVisible();
  await page.getByRole('button', { name: 'Sorry, Not available' }).click();
  await expect(page.locator('.list-group-item-danger', { hasText: 'Josue' })).toBeVisible();
  await expect(page.locator('.list-group-item-success', { hasText: 'Josue' })).toHaveCount(0);

  // The schedule table lists it, with edit / more actions for root.
  await goTo(page, '#/dashboard/controlsPray');
  const row = page.locator('tbody tr', { hasText: 'Mincha E2E' });
  await expect(row).toBeVisible();
  await expect(row.getByText('true')).toBeVisible();
  await expect(row.getByRole('link', { name: 'Edit' })).toBeVisible();
  await expect(row.getByRole('link', { name: 'More' })).toBeVisible();
});

test('admin lists filter, and delete / download only appear once enabled in the profile', async ({
  page,
}) => {
  await signIn(page);
  await expect(page.getByRole('heading', { name: 'Josue Hernandez Mateo' })).toBeVisible();
  await goTo(page, '#/dashboard/usuariosLista');
  await expect(page.locator('tbody tr', { hasText: ROOT.email })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Delete' })).toHaveCount(0);
  await expect(page.getByRole('button', { name: 'Download CSV' })).toHaveCount(0);

  await page.locator('input[name="email"].input-filter').fill('nobody-matches-this');
  await expect(page.locator('tbody tr')).toHaveCount(0);

  await goTo(page, '#/dashboard/perfil');
  await expect(page.getByText('Enable delete')).toBeVisible();
  await page.locator('label.switch').nth(0).click();
  await page.locator('label.switch').nth(1).click();

  await goTo(page, '#/dashboard/tipoUsuarioLista');
  await expect(page.locator('tbody tr', { hasText: 'Admin' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Delete' }).first()).toBeVisible();
  const download = page.waitForEvent('download');
  await page.getByRole('button', { name: 'Download CSV' }).click();
  expect((await download).suggestedFilename()).toBe('TiposDeUsuario.csv');
});

test('root creates a user type and sees it in the list', async ({ page }) => {
  await signIn(page);
  await expect(page.getByRole('heading', { name: 'Josue Hernandez Mateo' })).toBeVisible();
  await goTo(page, '#/dashboard/tipoUsuarioAlta');
  await page.locator('#name').fill('Gabbai');
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('Success! User type added')).toBeVisible();
  await goTo(page, '#/dashboard/tipoUsuarioLista');
  await expect(page.locator('tbody tr', { hasText: 'Gabbai' })).toBeVisible();
});
