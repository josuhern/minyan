import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { Auth, decodeToken, isTokenExpired } from './auth';

const encode = (payload: object) =>
  `header.${btoa(JSON.stringify(payload)).replace(/=+$/, '')}.signature`;

describe('token helpers', () => {
  it('decodes the payload and treats a missing exp as never expiring', () => {
    const token = encode({ user_id: 'u1', synagogue_id: 's1', user_type_id: 't1' });
    expect(decodeToken(token)?.user_id).toBe('u1');
    expect(isTokenExpired(token)).toBe(false);
  });

  it('detects expiry and rejects malformed tokens', () => {
    expect(isTokenExpired(encode({ exp: Math.floor(Date.now() / 1000) - 10 }))).toBe(true);
    expect(isTokenExpired(encode({ exp: Math.floor(Date.now() / 1000) + 3600 }))).toBe(false);
    expect(decodeToken('garbage')).toBeNull();
  });
});

describe('Auth', () => {
  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({ providers: [provideRouter([])] });
  });

  it('stores the token under the key the previous app used, JSON-encoded', () => {
    const auth = TestBed.inject(Auth);
    auth.saveToken('abc.def.ghi');
    expect(localStorage.getItem('ngStorage-currentUser')).toBe('"abc.def.ghi"');
    expect(auth.token()).toBe('abc.def.ghi');
    expect(auth.isLoggedIn()).toBe(true);
    auth.clearToken();
    expect(auth.token()).toBeNull();
    expect(auth.isLoggedIn()).toBe(false);
  });

  it('starts signed in only with an unexpired stored token', () => {
    localStorage.setItem(
      'ngStorage-currentUser',
      JSON.stringify(encode({ exp: Math.floor(Date.now() / 1000) + 3600 })),
    );
    expect(TestBed.inject(Auth).isLoggedIn()).toBe(true);
  });
});
