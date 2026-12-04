import { provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';
import { Auth, OLD_TOKEN_KEY, SESSION_KEY, decodeToken } from './auth';
import { authInterceptor } from './auth.interceptor';

const encode = (payload: object) =>
  `header.${btoa(JSON.stringify(payload)).replace(/=+$/, '')}.signature`;

const TOKENS = { auth_token: 'access-1', refresh_token: 'refresh-1', expires_in: 900 };

function setUp() {
  TestBed.configureTestingModule({
    providers: [
      provideRouter([]),
      provideHttpClient(withInterceptors([authInterceptor])),
      provideHttpClientTesting(),
    ],
  });
  const router = TestBed.inject(Router);
  const navigate = vi.spyOn(router, 'navigateByUrl').mockResolvedValue(true);
  return { navigate, http: TestBed.inject(HttpTestingController) };
}

describe('decodeToken', () => {
  it('decodes the payload and rejects malformed tokens', () => {
    const token = encode({
      user_id: 'u1',
      synagogue_id: 's1',
      user_type_id: 't1',
      session_id: 'x',
    });
    expect(decodeToken(token)?.session_id).toBe('x');
    expect(decodeToken('garbage')).toBeNull();
  });
});

describe('Auth', () => {
  beforeEach(() => localStorage.clear());

  it('stores both tokens under the session key, JSON-encoded, and clears them', () => {
    setUp();
    const auth = TestBed.inject(Auth);
    auth.saveTokens(TOKENS);
    expect(JSON.parse(localStorage.getItem(SESSION_KEY)!)).toEqual({
      auth_token: 'access-1',
      refresh_token: 'refresh-1',
    });
    expect([auth.token(), auth.refreshToken(), auth.isLoggedIn()]).toEqual([
      'access-1',
      'refresh-1',
      true,
    ]);
    auth.clear();
    expect([auth.token(), auth.refreshToken(), auth.isLoggedIn()]).toEqual([null, null, false]);
    expect(localStorage.getItem(SESSION_KEY)).toBeNull();
  });

  it('removes the token of the previous sign-in on start, which does not sign anybody in', () => {
    localStorage.setItem(OLD_TOKEN_KEY, JSON.stringify(encode({ user_id: 'u1' })));
    setUp();
    expect(TestBed.inject(Auth).isLoggedIn()).toBe(false);
    expect(localStorage.getItem(OLD_TOKEN_KEY)).toBeNull();
  });

  it('starts signed in while a refresh token is stored', () => {
    localStorage.setItem(SESSION_KEY, JSON.stringify(TOKENS));
    setUp();
    expect(TestBed.inject(Auth).isLoggedIn()).toBe(true);
  });

  it('ignores a malformed stored session', () => {
    localStorage.setItem(SESSION_KEY, '{"auth_token":"a"}');
    setUp();
    expect(TestBed.inject(Auth).isLoggedIn()).toBe(false);
  });

  it('follows the session another tab stores or clears', () => {
    setUp();
    const auth = TestBed.inject(Auth);
    expect(auth.isLoggedIn()).toBe(false);

    localStorage.setItem(SESSION_KEY, JSON.stringify(TOKENS));
    window.dispatchEvent(new StorageEvent('storage', { key: SESSION_KEY }));
    expect(auth.isLoggedIn()).toBe(true);

    localStorage.removeItem(SESSION_KEY);
    window.dispatchEvent(new StorageEvent('storage', { key: SESSION_KEY }));
    expect(auth.isLoggedIn()).toBe(false);
  });

  it('signs out on the API, then clears the session and goes home', () => {
    localStorage.setItem(SESSION_KEY, JSON.stringify(TOKENS));
    const { navigate, http } = setUp();
    const auth = TestBed.inject(Auth);

    auth.logout();
    const request = http.expectOne({ method: 'DELETE', url: '/api/session' });
    expect(request.request.headers.get('Authorization')).toBe('Bearer access-1');
    request.flush(null, { status: 204, statusText: 'No Content' });

    expect(auth.isLoggedIn()).toBe(false);
    expect(localStorage.getItem(SESSION_KEY)).toBeNull();
    expect(navigate).toHaveBeenCalledWith('/');
  });

  it('clears the session and goes home even when the API refuses the sign-out', () => {
    localStorage.setItem(SESSION_KEY, JSON.stringify(TOKENS));
    const { navigate, http } = setUp();
    const auth = TestBed.inject(Auth);

    auth.logout();
    http.expectOne('/api/session').flush(null, { status: 500, statusText: 'Error' });

    expect(auth.isLoggedIn()).toBe(false);
    expect(navigate).toHaveBeenCalledWith('/');
  });
});
