import { inject } from '@angular/core';
import { CanActivateChildFn, Router } from '@angular/router';
import { Alerts } from './alerts';
import { Auth, isTokenExpired } from './auth';

/**
 * Applied to every route:
 * - pages that require a session send signed-out visitors to the home page;
 * - the first page load always starts at the home page (deep links and reloads land there);
 * - an expired session is cleared, with a prompt to sign in again.
 */
export const navigationGuard: CanActivateChildFn = (route, state) => {
  // Evaluate once per navigation, on the deepest route.
  if (route.firstChild) return true;

  const router = inject(Router);
  const auth = inject(Auth);
  const home = router.parseUrl('/');
  const isHome = state.url === '/' || state.url === '';
  let redirect = false;

  const requiresLogin = route.pathFromRoot.some((r) => r.data['requireLogin']);
  if (requiresLogin && !auth.isLoggedIn()) return home;

  if (!router.navigated && !isHome) redirect = true;

  const token = auth.token();
  if (token !== null && isTokenExpired(token)) {
    auth.clearToken();
    inject(Alerts).add('info', 'Por favor, inicia sesión de nuevo');
    if (!isHome) redirect = true;
  }

  return redirect ? home : true;
};
