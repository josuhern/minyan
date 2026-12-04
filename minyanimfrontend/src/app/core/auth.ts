import { HttpErrorResponse } from '@angular/common/http';
import { Injectable, inject, signal } from '@angular/core';
import { Router } from '@angular/router';
import { Observable, catchError, defer, finalize, map, of, share, throwError } from 'rxjs';
import { Alerts } from './alerts';
import { Api } from './api';
import { TokenPayload, Tokens } from './models';

/** localStorage key of the session: both tokens, JSON-encoded. */
export const SESSION_KEY = 'minyanim-session';
/** Key of the never-expiring token of the previous sign-in, removed on start. */
export const OLD_TOKEN_KEY = 'ngStorage-currentUser';

type StoredSession = Pick<Tokens, 'auth_token' | 'refresh_token'>;

/** Decodes a JWT payload without verifying it (the API verifies). Returns null if malformed. */
export function decodeToken(token: string): TokenPayload | null {
  try {
    const base64 = token.split('.')[1].replace(/-/g, '+').replace(/_/g, '/');
    const json = decodeURIComponent(
      Array.from(atob(base64), (c) => '%' + c.charCodeAt(0).toString(16).padStart(2, '0')).join(''),
    );
    return JSON.parse(json) as TokenPayload;
  } catch {
    return null;
  }
}

/**
 * The session of this browser: a 15-minute access token and the refresh token that renews it.
 * Both live in localStorage, so every tab shares them and reads them afresh on each request.
 */
@Injectable({ providedIn: 'root' })
export class Auth {
  private readonly router = inject(Router);
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);

  /** True while a refresh token is stored. */
  readonly isLoggedIn = signal(false);

  /** The refresh in flight, shared by every request that waits on it. */
  private refreshing: Observable<string> | null = null;
  private signingOut = false;

  constructor() {
    try {
      localStorage.removeItem(OLD_TOKEN_KEY);
    } catch {
      // Storage unavailable: there is nothing to remove.
    }
    this.isLoggedIn.set(this.refreshToken() !== null);
  }

  private stored(): StoredSession | null {
    try {
      const raw = localStorage.getItem(SESSION_KEY);
      const session = raw === null ? null : (JSON.parse(raw) as StoredSession);
      return session?.auth_token && session.refresh_token ? session : null;
    } catch {
      return null;
    }
  }

  /** The access token. */
  token(): string | null {
    return this.stored()?.auth_token ?? null;
  }

  refreshToken(): string | null {
    return this.stored()?.refresh_token ?? null;
  }

  saveTokens({ auth_token, refresh_token }: Tokens): void {
    localStorage.setItem(SESSION_KEY, JSON.stringify({ auth_token, refresh_token }));
    this.isLoggedIn.set(true);
  }

  /** Forgets the session in this browser, without telling the API. */
  clear(): void {
    try {
      localStorage.removeItem(SESSION_KEY);
    } catch {
      // Storage unavailable: nothing was stored.
    }
    this.isLoggedIn.set(false);
  }

  /** Claims of the signed-in user. Only called on pages that require a session. */
  payload(): TokenPayload {
    const payload = decodeToken(this.token() ?? '');
    if (!payload) throw new Error('No valid session token');
    return payload;
  }

  /**
   * Exchanges the refresh token for new tokens and emits the new access token. Concurrent callers
   * share one request. When the API refuses it, another tab may have just replaced the refresh
   * token (the API refuses the replaced one): then the tokens that tab stored are used. Otherwise
   * the session is over: it is cleared and the member is sent home to sign in again.
   */
  refresh(): Observable<string> {
    this.refreshing ??= defer(() => {
      const sent = this.refreshToken();
      if (sent === null) return throwError(() => new Error('No session to refresh'));
      return this.api.refreshSession(sent).pipe(
        map((tokens) => {
          this.saveTokens(tokens);
          return tokens.auth_token;
        }),
        catchError((error: unknown) => {
          if (!(error instanceof HttpErrorResponse) || error.status !== 401) {
            return throwError(() => error);
          }
          const now = this.stored();
          if (now && now.refresh_token !== sent) return of(now.auth_token);
          this.expire();
          return throwError(() => error);
        }),
        finalize(() => (this.refreshing = null)),
      );
    }).pipe(share());
    return this.refreshing;
  }

  /** Ends this browser's session on the API, then clears it and goes home whatever the answer. */
  logout(): void {
    const done = () => {
      this.signingOut = false;
      this.clear();
      void this.router.navigateByUrl('/');
    };
    if (this.refreshToken() === null) return done();
    this.signingOut = true;
    this.api.signOut().subscribe({ next: done, error: done });
  }

  private expire(): void {
    this.clear();
    if (this.signingOut) return;
    this.alerts.add('info', 'Please sign in again');
    void this.router.navigateByUrl('/');
  }
}
