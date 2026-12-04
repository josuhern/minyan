import { Page, expect, test } from '@playwright/test';

// Flows a member, an admin and the root user go through. Selectors use visible text and
// form field ids only, so the same suite also ran against the previous AngularJS app.
// Expects a freshly seeded database (root user yhoshua6@gmail.com / minyanim-root).
// Sign-in allows 10 attempts per 3 minutes from one address: the suite signs in fewer times than
// that, and the flows that register land signed in without signing in.

const ROOT = { email: 'yhoshua6@gmail.com', password: 'minyanim-root' };

/** In-app navigation (a full page load always starts at the home page). */
async function goTo(page: Page, hash: string) {
  await page.evaluate((h) => (window.location.hash = h), hash);
}

/**
 * Waits for the page a link or `goTo` opened (its heading, if given) until its form has bound
 * `field`. Text typed earlier is lost: the previous page stays until the new one's code has loaded,
 * and may have a field with the same id; and a form empties its fields when it starts.
 */
async function formOpened(page: Page, field: string, heading?: string) {
  if (heading) await expect(page.getByRole('heading', { name: heading })).toBeVisible();
  await expect(page.locator(field)).toHaveClass(/\bng-pristine\b/);
}

async function signIn(page: Page, email = ROOT.email, password = ROOT.password) {
  await page.goto('/');
  await page.getByRole('link', { name: 'Sing in' }).click();
  await formOpened(page, '#correo');
  await page.locator('#correo').fill(email);
  await page.locator('#contra').fill(password);
  await page.getByRole('button', { name: 'Sign in' }).click();
}

async function signOut(page: Page) {
  await page.locator('#menu1').click();
  await page.locator('#mySidebar').getByText('Log Out').click();
  await expect(page).toHaveURL(/#\/$/);
}

async function choosePassword(page: Page, password: string) {
  await page.locator('#password').fill(password);
  await page.locator('#password_confirmation').fill(password);
}

/** Registers a synagogue and its Admin, who lands signed in on the Minyan page. */
async function registerSynagogue(page: Page, name: string, email: string, password: string) {
  await page.goto('/');
  await page.getByRole('link', { name: 'Sing in' }).click();
  await page.getByRole('link', { name: 'Create account' }).click();
  await page.getByRole('link', { name: 'Register Synagogue' }).click();
  await formOpened(page, '#name', 'New Synagogue');
  await page.locator('#name').fill(name);
  await page.locator('#address').fill('5 Main St');
  await page.locator('#phone').pressSequentially('+12065550150');
  await page.locator('#message').fill('Please come to minyan');
  await page.locator('#username').fill('Rina');
  await page.locator('#userLastname').fill('Admin');
  await page.locator('#userEmail').fill(email);
  await page.locator('#userPhone').pressSequentially('+12065550151');
  await choosePassword(page, password);
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page).toHaveURL(/#\/dashboard\/minyan$/);
  await expect(page.getByRole('heading', { name: 'Rina Admin' })).toBeVisible();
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
  await page.goto('/#/forgotPassword');
  await expect(page).toHaveURL(/#\/$/);
});

test('the sign-in link of the welcome email opens the sign-in page on a first load', async ({
  page,
}) => {
  await page.goto('/#/login');
  await expect(page).toHaveURL(/#\/login$/);
  await expect(page.locator('#correo')).toBeVisible();
});

test('wrong credentials show an error', async ({ page }) => {
  await signIn(page, ROOT.email, 'wrong-password');
  await expect(page.getByText('Email or password are wrong')).toBeVisible();
});

test('forgot password shows the same message for a known and an unknown email', async ({
  page,
}) => {
  await page.goto('/');
  await page.getByRole('link', { name: 'Sing in' }).click();
  await page.getByRole('link', { name: 'Forgot password' }).click();
  await formOpened(page, '#correo', 'Forgot password?');
  const message = page.getByText(
    'If that email has an account, we sent a link to choose a new password.',
  );
  for (const email of [ROOT.email, 'nobody@example.com']) {
    await page.locator('#correo').fill(email);
    await page.getByRole('button', { name: 'Send me a link' }).click();
    await expect(message.last()).toBeVisible();
  }
  await expect(page.getByText('Wrong email address')).toHaveCount(0);
});

test('a password link opens on a first load, and a bad one says so', async ({ page }) => {
  await page.goto('/#/setPassword?token=bad');
  await expect(page).toHaveURL(/#\/setPassword\?token=bad$/);
  await formOpened(page, '#password', 'Choose your password');
  await choosePassword(page, 'a good password');
  await page.getByRole('button', { name: 'Set my password' }).click();
  await expect(page.getByText('This link is no longer valid. Ask for a new one.')).toBeVisible();
  await page.getByRole('link', { name: 'Forgot password' }).click();
  await expect(page).toHaveURL(/#\/forgotPassword$/);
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
  await signOut(page);
});

test('a member registers with a password, lands signed in, signs out and signs in', async ({
  page,
}) => {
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
  await expect(page.getByText('At least 8 characters.')).toBeVisible();
  await choosePassword(page, 'short');
  await expect(page.getByRole('button', { name: 'Save' })).toHaveCount(0);
  await choosePassword(page, 'ana-chose-this');
  await page.getByRole('button', { name: 'Save' }).click();

  await expect(page).toHaveURL(/#\/dashboard\/minyan$/);
  await expect(page.getByRole('heading', { name: 'Ana Levi' })).toBeVisible();
  // Members only get Minyan and Profile on a desktop screen.
  const sidebar = page.locator('#mySidebar');
  await expect(sidebar.getByText('Users', { exact: true })).toHaveCount(0);
  await expect(sidebar.getByText('Profile', { exact: true })).toHaveCount(1);

  await signOut(page);
  await signIn(page, 'ana.e2e@example.com', 'ana-chose-this');
  await expect(page.getByRole('heading', { name: 'Ana Levi' })).toBeVisible();
});

test('registering twice with the same email is refused', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('link', { name: 'Sing in' }).click();
  await page.getByRole('link', { name: 'Create account' }).click();
  await page.getByRole('link', { name: 'Find my Synagogue' }).click();
  await page.getByText('Add me to this Synagogue').first().click();
  await formOpened(page, '#name', 'Thanks for join us!');
  await page.locator('#name').fill('Again');
  await page.locator('#lastname').fill('Root');
  await page.locator('#email').fill(ROOT.email);
  await page.locator('#phone').pressSequentially('+12065550109');
  await choosePassword(page, 'again-and-again');
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('Looks like you already have an account.')).toBeVisible();
});

test('a synagogue is registered with a password and its Admin lands signed in', async ({
  page,
}) => {
  await registerSynagogue(page, 'Ohel E2E', 'rina.e2e@example.com', 'rina-chose-this');
  const sidebar = page.locator('#mySidebar');
  await expect(sidebar.getByText('Users', { exact: true })).toHaveCount(1);

  // The email is taken now: the form says so.
  await signOut(page);
  await page.getByRole('link', { name: 'Sing in' }).click();
  await page.getByRole('link', { name: 'Create account' }).click();
  await page.getByRole('link', { name: 'Register Synagogue' }).click();
  await formOpened(page, '#name', 'New Synagogue');
  await page.locator('#name').fill('Ohel Again');
  await page.locator('#address').fill('5 Main St');
  await page.locator('#phone').pressSequentially('+12065550150');
  await page.locator('#message').fill('Please come');
  await page.locator('#username').fill('Rina');
  await page.locator('#userLastname').fill('Admin');
  await page.locator('#userEmail').fill('rina.e2e@example.com');
  await page.locator('#userPhone').pressSequentially('+12065550151');
  await choosePassword(page, 'rina-chose-this');
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('That email is already in use.')).toBeVisible();
});

test('an Admin adds a member, who shows as invited, and resends the invitation', async ({
  page,
}) => {
  await registerSynagogue(page, 'Beth E2E', 'admin.e2e@example.com', 'admin-chose-this');
  await goTo(page, '#/dashboard/usuariosAlta');
  await formOpened(page, '#name', 'New User');
  await page.locator('#name').fill('Ira');
  await page.locator('#lastname').fill('Weiss');
  await page.locator('#email').fill('ira.e2e@example.com');
  await page.locator('#phone').pressSequentially('+12065550152');
  await page.locator('#user_type_id').selectOption({ label: 'User' });
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('Member added. We sent them an invitation.')).toBeVisible();

  await goTo(page, '#/dashboard/usuariosLista');
  const row = page.locator('tbody tr', { hasText: 'ira.e2e@example.com' });
  await expect(row.getByText('Invited')).toBeVisible();
  await expect(
    page.locator('tbody tr', { hasText: 'admin.e2e@example.com' }).getByText('Invited'),
  ).toHaveCount(0);

  await row.getByRole('link', { name: 'Edit' }).click();
  await expect(page.locator('#email')).toHaveValue('ira.e2e@example.com');
  await expect(page.locator('#password')).toHaveCount(0);
  // The link goes to the saved email, not to one typed in the form and not saved.
  await page.locator('#email').fill('ira.fixed.e2e@example.com');
  await page.getByRole('button', { name: 'Resend invitation' }).click();
  await expect(page.getByText('Link sent to ira.e2e@example.com')).toBeVisible();
  await expect(page.getByText('Link sent to ira.fixed.e2e@example.com')).toHaveCount(0);
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('Success! User updated')).toBeVisible();
  await page.getByRole('button', { name: 'Resend invitation' }).click();
  await expect(page.getByText('Link sent to ira.fixed.e2e@example.com')).toBeVisible();

  await goTo(page, '#/dashboard/usuariosLista');
  await page
    .locator('tbody tr', { hasText: 'admin.e2e@example.com' })
    .getByRole('link', { name: 'Edit' })
    .click();
  await page.getByRole('button', { name: 'Send password link' }).click();
  await expect(page.getByText('Link sent to admin.e2e@example.com')).toBeVisible();
});

test('an expired access token is renewed; a dead session asks to sign in again', async ({
  page,
}) => {
  await registerSynagogue(page, 'Renew E2E', 'renew.e2e@example.com', 'renew-password');
  const stored = () =>
    page.evaluate(() => JSON.parse(localStorage.getItem('minyanim-session') ?? 'null'));
  const before = await stored();

  // What the browser holds 15 minutes later: an access token the API refuses (its claims still
  // read, as an expired token's do).
  await page.evaluate(() => {
    const session = JSON.parse(localStorage.getItem('minyanim-session')!);
    localStorage.setItem('minyanim-session', JSON.stringify({ ...session, auth_token: 'expired' }));
  });
  await goTo(page, '#/dashboard/usuariosLista');
  await expect(page.locator('tbody tr', { hasText: 'renew.e2e@example.com' })).toBeVisible();
  const after = await stored();
  expect(after.refresh_token).not.toBe(before.refresh_token);
  expect(after.auth_token).not.toBe('expired');

  // A session that ended elsewhere (a password change, a deactivation).
  await page.evaluate(() => {
    const session = JSON.parse(localStorage.getItem('minyanim-session')!);
    localStorage.setItem(
      'minyanim-session',
      JSON.stringify({ auth_token: `${session.auth_token}x`, refresh_token: 'ended' }),
    );
  });
  await goTo(page, '#/dashboard/perfil');
  await expect(page).toHaveURL(/#\/$/);
  await expect(page.getByText('Please sign in again')).toBeVisible();
});

test('changing the password in the profile asks for the current one', async ({ page }) => {
  await registerSynagogue(page, 'Profile E2E', 'profile.e2e@example.com', 'first-password');
  await goTo(page, '#/dashboard/perfil');
  await formOpened(page, '#current_password', 'Profile');

  await page.locator('#current_password').fill('not-my-password');
  await choosePassword(page, 'second-password');
  await page.getByRole('button', { name: 'Update password' }).click();
  await expect(page.getByText('The current password is wrong.')).toBeVisible();

  await page.locator('#current_password').fill('first-password');
  await choosePassword(page, 'second-password');
  await page.getByRole('button', { name: 'Update password' }).click();
  await expect(page.getByText('Success, password updated!')).toBeVisible();

  await signOut(page);
  await signIn(page, 'profile.e2e@example.com', 'second-password');
  await expect(page.getByRole('heading', { name: 'Rina Admin' })).toBeVisible();
});

test('an appointment for today can be answered and shows who is coming', async ({ page }) => {
  await signIn(page);
  await expect(page.getByRole('heading', { name: 'Josue Hernandez Mateo' })).toBeVisible();
  await goTo(page, '#/dashboard/addPray');
  await formOpened(page, '#special', 'Schedule');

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
  // Six members a page, in no set order: the filter finds Root's row whichever page it is on.
  const emailFilter = page.locator('input[name="email"].input-filter');
  await emailFilter.fill(ROOT.email);
  await expect(page.locator('tbody tr', { hasText: ROOT.email })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Delete' })).toHaveCount(0);
  await expect(page.getByRole('button', { name: 'Download CSV' })).toHaveCount(0);

  await emailFilter.fill('nobody-matches-this');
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
  await formOpened(page, '#name', 'New User Type');
  await page.locator('#name').fill('Gabbai');
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('Success! User type added')).toBeVisible();
  await goTo(page, '#/dashboard/tipoUsuarioLista');
  await expect(page.locator('tbody tr', { hasText: 'Gabbai' })).toBeVisible();
});
