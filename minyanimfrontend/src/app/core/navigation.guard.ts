import { inject } from '@angular/core';
import { CanActivateChildFn, Router } from '@angular/router';
import { Auth } from './auth';

/**
 * Applied to every route:
 * - pages that require a session send signed-out visitors to the home page;
 * - the first page load starts at the home page (reloads land there), except on a route marked
 *   `data: { deepLink: true }`, which a link from an email opens.
 * An expired access token is renewed by the interceptor, not here.
 */
export const navigationGuard: CanActivateChildFn = (route, state) => {
  // Evaluate once per navigation, on the deepest route.
  if (route.firstChild) return true;

  const router = inject(Router);
  const home = router.parseUrl('/');
  const isHome = state.url === '/' || state.url === '';

  const requiresLogin = route.pathFromRoot.some((r) => r.data['requireLogin']);
  if (requiresLogin && !inject(Auth).isLoggedIn()) return home;

  const deepLink = route.pathFromRoot.some((r) => r.data['deepLink']);
  if (!router.navigated && !isHome && !deepLink) return home;

  return true;
};
