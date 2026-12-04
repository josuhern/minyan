import { HttpErrorResponse } from '@angular/common/http';
import { Injectable, inject, signal } from '@angular/core';
import { Router } from '@angular/router';
import {
  Observable,
  catchError,
  defer,
  filter,
  finalize,
  first,
  firstValueFrom,
  from,
  map,
  of,
  share,
  switchMap,
  throwError,
  timer,
} from 'rxjs';
import { Alerts } from './alerts';
import { Api } from './api';
import { TokenPayload, Tokens } from './models';

/** localStorage key of the session: both tokens, JSON-encoded. */
export const SESSION_KEY = 'minyanim-session';
/** Key of the never-expiring token of the previous sign-in, removed on start. */
export const OLD_TOKEN_KEY = 'ngStorage-currentUser';

/** Name of the lock the tabs of one browser take turns on to refresh, where the browser has locks. */
export const REFRESH_LOCK = 'minyanim-refresh';
/**
 * Without locks, the API refuses a tab's refresh when another tab replaced the token first, and
 * that tab's answer may still be on the way. Each tab marks its refresh in storage, under this
 * prefix and the tab's id, while it is on the way; a refused tab waits while another tab's mark is
 * there, and at least REFRESH_SETTLE_MS, for the new tokens to reach storage.
 */
export const REFRESH_MARK_PREFIX = 'minyanim-refreshing-';
export const REFRESH_SETTLE_MS = 1000;
/** The longest a refused refresh waits, and the age of a mark left by a tab that went away. */
export const REFRESH_WAIT_MS = 10000;
/** How often a refused refresh looks at storage while it waits. */
const REFRESH_POLL_MS = 100;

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
  /** The storage key of this tab's mark while its refresh is on the way (without locks). */
  private readonly refreshMark = REFRESH_MARK_PREFIX + Math.random().toString(36).slice(2);

  constructor() {
    try {
      localStorage.removeItem(OLD_TOKEN_KEY);
    } catch {
      // Storage unavailable: there is nothing to remove.
    }
    this.isLoggedIn.set(this.refreshToken() !== null);
    // Another tab signed in, renewed, or ended the session: a tab sent to sign in again comes back.
    if (typeof window !== 'undefined') {
      window.addEventListener('storage', (event) => {
        if (event.key === SESSION_KEY || event.key === null) {
          this.isLoggedIn.set(this.refreshToken() !== null);
        }
      });
    }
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
   * share one request, and the tabs of the browser take turns (where it has locks). A tab whose
   * token another tab replaced meanwhile uses the tokens that tab stored, without asking the API;
   * so does one whose refresh the API refused because of that replacement, once the other tab's
   * answer is stored (without locks, it waits while another tab's refresh is on the way).
   * Otherwise a refused refresh means the session is over: it is cleared and the member is sent
   * home to sign in again.
   */
  refresh(): Observable<string> {
    this.refreshing ??= defer(() => {
      const held = this.refreshToken();
      if (held === null) return throwError(() => new Error('No session to refresh'));
      const locks = this.locks();
      if (!locks) return this.renew(held, false);
      return from(locks.request(REFRESH_LOCK, () => firstValueFrom(this.renew(held, true))));
    }).pipe(
      finalize(() => (this.refreshing = null)),
      share(),
    );
    return this.refreshing;
  }

  private locks(): LockManager | undefined {
    return typeof navigator === 'undefined' ? undefined : navigator.locks;
  }

  /** `held` is the refresh token this tab had when the API refused its access token. */
  private renew(held: string, inTurn: boolean): Observable<string> {
    const replaced = this.replacedSince(held);
    if (replaced) return of(replaced);
    const renewed = this.api.refreshSession(held).pipe(
      map((tokens) => {
        this.saveTokens(tokens);
        return tokens.auth_token;
      }),
    );
    const marked = inTurn
      ? renewed
      : defer(() => {
          this.withStorage(() => localStorage.setItem(this.refreshMark, String(Date.now())));
          return renewed.pipe(
            finalize(() => this.withStorage(() => localStorage.removeItem(this.refreshMark))),
          );
        });
    return marked.pipe(
      catchError((error: unknown) => {
        if (!(error instanceof HttpErrorResponse) || error.status !== 401) {
          return throwError(() => error);
        }
        const now = this.replacedSince(held);
        const settled = now || inTurn ? of(now) : this.otherTabsRenewal(held);
        return settled.pipe(
          switchMap((token) => {
            if (token) return of(token);
            this.expire();
            return throwError(() => error);
          }),
        );
      }),
    );
  }

  /**
   * Waits for another tab to store the tokens that replaced `held`, and emits its access token; or
   * null once no other tab's refresh is on the way (after REFRESH_SETTLE_MS at least) or after
   * REFRESH_WAIT_MS.
   */
  private otherTabsRenewal(held: string): Observable<string | null> {
    const start = Date.now();
    return timer(REFRESH_POLL_MS, REFRESH_POLL_MS).pipe(
      map(() => {
        const token = this.replacedSince(held);
        if (token) return token;
        const waited = Date.now() - start;
        const over =
          waited >= REFRESH_WAIT_MS || (waited >= REFRESH_SETTLE_MS && !this.otherTabRenewing());
        return over ? null : undefined;
      }),
      filter((token): token is string | null => token !== undefined),
      first(),
    );
  }

  /** True while another tab's mark says its refresh is on the way. Old marks are removed. */
  private otherTabRenewing(): boolean {
    let renewing = false;
    this.withStorage(() => {
      for (const key of Object.keys(localStorage)) {
        if (!key.startsWith(REFRESH_MARK_PREFIX) || key === this.refreshMark) continue;
        const age = Date.now() - Number(localStorage.getItem(key));
        if (age >= 0 && age < REFRESH_WAIT_MS) renewing = true;
        else localStorage.removeItem(key);
      }
    });
    return renewing;
  }

  private withStorage(write: () => void): void {
    try {
      write();
    } catch {
      // Storage unavailable: tabs cannot see each other, and each refreshes alone.
    }
  }

  /** The access token another tab stored after replacing `held`, or null. */
  private replacedSince(held: string): string | null {
    const now = this.stored();
    return now && now.refresh_token !== held ? now.auth_token : null;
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
