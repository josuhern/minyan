import { Injectable, inject, signal } from '@angular/core';
import { Router } from '@angular/router';
import { TokenPayload } from './models';

/**
 * localStorage key and JSON encoding used by the previous app (ngStorage), so a browser
 * that was already signed in stays signed in.
 */
const TOKEN_KEY = 'ngStorage-currentUser';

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

/** A token without an `exp` claim never expires. */
export function isTokenExpired(token: string, now = Date.now()): boolean {
  const exp = decodeToken(token)?.exp;
  return exp !== undefined && !(exp * 1000 > now);
}

@Injectable({ providedIn: 'root' })
export class Auth {
  private readonly router = inject(Router);

  /** True after signing in; initialised from a stored, unexpired token. */
  readonly isLoggedIn = signal(false);

  constructor() {
    const token = this.token();
    this.isLoggedIn.set(token !== null && !isTokenExpired(token));
  }

  token(): string | null {
    try {
      const raw = localStorage.getItem(TOKEN_KEY);
      return raw === null ? null : (JSON.parse(raw) as string);
    } catch {
      return null;
    }
  }

  saveToken(token: string): void {
    localStorage.setItem(TOKEN_KEY, JSON.stringify(token));
    this.isLoggedIn.set(true);
  }

  clearToken(): void {
    localStorage.removeItem(TOKEN_KEY);
    this.isLoggedIn.set(false);
  }

  /** Claims of the signed-in user. Only called on pages that require a session. */
  payload(): TokenPayload {
    const payload = decodeToken(this.token() ?? '');
    if (!payload) throw new Error('No valid session token');
    return payload;
  }

  logout(): void {
    this.clearToken();
    void this.router.navigateByUrl('/');
  }
}
