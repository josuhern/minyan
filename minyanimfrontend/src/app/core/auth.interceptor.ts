import { HttpErrorResponse, HttpInterceptorFn, HttpRequest } from '@angular/common/http';
import { inject } from '@angular/core';
import { catchError, switchMap, throwError } from 'rxjs';
import { WITHOUT_SESSION } from './api';
import { Auth } from './auth';

/** Routes whose 401 means wrong credentials or a dead link, not an expired access token. */
const NO_REFRESH = ['/authenticate', '/session/refresh', '/setPassword'];

const withToken = (req: HttpRequest<unknown>, token: string | null) =>
  token ? req.clone({ setHeaders: { Authorization: `Bearer ${token}` } }) : req;

/**
 * Sends the access token with every API request. When the API answers 401 because the access
 * token expired, renews the session once (one refresh shared by every waiting request) and
 * repeats the request with the new token.
 */
export const authInterceptor: HttpInterceptorFn = (req, next) => {
  if (req.context.get(WITHOUT_SESSION)) return next(req);
  const auth = inject(Auth);
  return next(withToken(req, auth.token())).pipe(
    catchError((error: unknown) => {
      const path = req.url.split('?')[0];
      const refreshable =
        error instanceof HttpErrorResponse &&
        error.status === 401 &&
        !NO_REFRESH.some((route) => path.endsWith(route)) &&
        auth.refreshToken() !== null;
      if (!refreshable) return throwError(() => error);
      return auth.refresh().pipe(switchMap((token) => next(withToken(req, token))));
    }),
  );
};
