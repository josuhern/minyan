import { HttpClient, HttpContext, provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';
import { Alerts } from './alerts';
import { WITHOUT_SESSION } from './api';
import {
  Auth,
  REFRESH_LOCK,
  REFRESH_MARK_PREFIX,
  REFRESH_SETTLE_MS,
  REFRESH_WAIT_MS,
  SESSION_KEY,
} from './auth';
import { authInterceptor } from './auth.interceptor';

const store = (auth_token: string, refresh_token: string) =>
  localStorage.setItem(SESSION_KEY, JSON.stringify({ auth_token, refresh_token }));

const UNAUTHORIZED = { status: 401, statusText: 'Unauthorized' };

describe('authInterceptor', () => {
  let http: HttpClient;
  let backend: HttpTestingController;
  let navigate: ReturnType<typeof vi.spyOn>;

  beforeEach(() => {
    localStorage.clear();
    store('access-1', 'refresh-1');
    TestBed.configureTestingModule({
      providers: [
        provideRouter([]),
        provideHttpClient(withInterceptors([authInterceptor])),
        provideHttpClientTesting(),
      ],
    });
    navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    http = TestBed.inject(HttpClient);
    backend = TestBed.inject(HttpTestingController);
  });

  afterEach(() => backend.verify());

  it('sends the access token after "Bearer"', () => {
    http.get('/users').subscribe();
    expect(backend.expectOne('/users').request.headers.get('Authorization')).toBe(
      'Bearer access-1',
    );
  });

  it('sends nothing on a request marked to go out without the session', () => {
    http.post('/users', {}, { context: new HttpContext().set(WITHOUT_SESSION, true) }).subscribe();
    expect(backend.expectOne('/users').request.headers.has('Authorization')).toBe(false);
  });

  it('refreshes once for every request that got a 401, then repeats each with the new token', () => {
    const answers: unknown[] = [];
    http.get('/users').subscribe((body) => answers.push(body));
    http.get('/prays').subscribe((body) => answers.push(body));
    backend.expectOne('/users').flush(null, UNAUTHORIZED);
    backend.expectOne('/prays').flush(null, UNAUTHORIZED);

    const refresh = backend.expectOne('/api/session/refresh');
    expect(refresh.request.body).toEqual({ refresh_token: 'refresh-1' });
    refresh.flush({ auth_token: 'access-2', refresh_token: 'refresh-2', expires_in: 900 });

    for (const url of ['/users', '/prays']) {
      const retry = backend.expectOne(url);
      expect(retry.request.headers.get('Authorization')).toBe('Bearer access-2');
      retry.flush(url);
    }
    expect(answers).toEqual(['/users', '/prays']);
    expect(TestBed.inject(Auth).refreshToken()).toBe('refresh-2');
  });

  it('does not refresh after a 401 from sign-in, the refresh itself, or a password link', () => {
    for (const url of ['/api/authenticate', '/api/session/refresh', '/api/setPassword']) {
      let status = 0;
      http.post(url, {}).subscribe({ error: (e) => (status = e.status) });
      backend.expectOne(url).flush(null, UNAUTHORIZED);
      expect(status).toBe(401);
    }
  });

  it('uses the tokens another tab stored when its refresh replaced the one sent', () => {
    let answer: unknown;
    http.get('/users').subscribe((body) => (answer = body));
    backend.expectOne('/users').flush(null, UNAUTHORIZED);

    const refresh = backend.expectOne('/api/session/refresh');
    store('access-other-tab', 'refresh-other-tab'); // the other tab's refresh answered first
    refresh.flush({ error: 'Not Authorized' }, UNAUTHORIZED);

    const retry = backend.expectOne('/users');
    expect(retry.request.headers.get('Authorization')).toBe('Bearer access-other-tab');
    retry.flush('ok');
    expect(answer).toBe('ok');
    expect(TestBed.inject(Auth).isLoggedIn()).toBe(true);
    expect(navigate).not.toHaveBeenCalled();
  });

  it("waits for another tab's refresh that answered first but is not stored yet", () => {
    vi.useFakeTimers();
    try {
      let answer: unknown;
      http.get('/users').subscribe((body) => (answer = body));
      backend.expectOne('/users').flush(null, UNAUTHORIZED);
      backend.expectOne('/api/session/refresh').flush({ error: 'Not Authorized' }, UNAUTHORIZED);

      vi.advanceTimersByTime(REFRESH_SETTLE_MS / 2);
      store('access-other-tab', 'refresh-other-tab'); // the other tab's answer reaches storage
      vi.advanceTimersByTime(REFRESH_SETTLE_MS);

      const retry = backend.expectOne('/users');
      expect(retry.request.headers.get('Authorization')).toBe('Bearer access-other-tab');
      retry.flush('ok');
      expect(answer).toBe('ok');
      expect(TestBed.inject(Auth).isLoggedIn()).toBe(true);
      expect(navigate).not.toHaveBeenCalled();
    } finally {
      vi.useRealTimers();
    }
  });

  it('marks its own refresh in storage while it is on the way', () => {
    const marks = () => Object.keys(localStorage).filter((k) => k.startsWith(REFRESH_MARK_PREFIX));
    http.get('/users').subscribe();
    backend.expectOne('/users').flush(null, UNAUTHORIZED);

    const refresh = backend.expectOne('/api/session/refresh');
    expect(marks()).toHaveLength(1);
    refresh.flush({ auth_token: 'access-2', refresh_token: 'refresh-2', expires_in: 900 });

    expect(marks()).toEqual([]);
    backend.expectOne('/users').flush('ok');
  });

  it("waits as long as another tab's refresh is on the way, however slow its answer", () => {
    vi.useFakeTimers();
    try {
      let answer: unknown;
      http.get('/users').subscribe((body) => (answer = body));
      backend.expectOne('/users').flush(null, UNAUTHORIZED);
      const otherTab = REFRESH_MARK_PREFIX + 'other-tab';
      localStorage.setItem(otherTab, String(Date.now())); // the other tab sent its refresh first
      backend.expectOne('/api/session/refresh').flush({ error: 'Not Authorized' }, UNAUTHORIZED);

      vi.advanceTimersByTime(REFRESH_SETTLE_MS * 4);
      backend.expectNone('/users');
      expect(navigate).not.toHaveBeenCalled();

      store('access-other-tab', 'refresh-other-tab'); // its answer arrives, and its mark goes
      localStorage.removeItem(otherTab);
      vi.advanceTimersByTime(REFRESH_SETTLE_MS);

      const retry = backend.expectOne('/users');
      expect(retry.request.headers.get('Authorization')).toBe('Bearer access-other-tab');
      retry.flush('ok');
      expect(answer).toBe('ok');
      expect(TestBed.inject(Auth).isLoggedIn()).toBe(true);
      expect(navigate).not.toHaveBeenCalled();
    } finally {
      vi.useRealTimers();
    }
  });

  it("stops waiting for another tab's refresh that never ends, and asks to sign in again", () => {
    vi.useFakeTimers();
    try {
      http.get('/users').subscribe({ error: () => undefined });
      backend.expectOne('/users').flush(null, UNAUTHORIZED);
      localStorage.setItem(REFRESH_MARK_PREFIX + 'other-tab', String(Date.now()));
      backend.expectOne('/api/session/refresh').flush({ error: 'Not Authorized' }, UNAUTHORIZED);

      vi.advanceTimersByTime(REFRESH_WAIT_MS - REFRESH_SETTLE_MS);
      expect(navigate).not.toHaveBeenCalled();
      vi.advanceTimersByTime(REFRESH_SETTLE_MS);

      expect(TestBed.inject(Auth).isLoggedIn()).toBe(false);
      expect(navigate).toHaveBeenCalledWith('/');
    } finally {
      vi.useRealTimers();
    }
  });

  it('ignores the mark of a tab that stopped long ago', () => {
    vi.useFakeTimers();
    try {
      http.get('/users').subscribe({ error: () => undefined });
      backend.expectOne('/users').flush(null, UNAUTHORIZED);
      localStorage.setItem(REFRESH_MARK_PREFIX + 'gone-tab', String(Date.now() - REFRESH_WAIT_MS));
      backend.expectOne('/api/session/refresh').flush({ error: 'Not Authorized' }, UNAUTHORIZED);
      vi.advanceTimersByTime(REFRESH_SETTLE_MS);

      expect(TestBed.inject(Auth).isLoggedIn()).toBe(false);
      expect(navigate).toHaveBeenCalledWith('/');
    } finally {
      vi.useRealTimers();
    }
  });

  it('where tabs can take turns, refreshes one tab at a time and uses what the tab before stored', async () => {
    let release!: () => void;
    const otherTab = new Promise<void>((resolve) => (release = resolve));
    const request = vi.fn(async (_name: string, callback: () => Promise<unknown>) => {
      await otherTab; // another tab holds the lock while it refreshes
      return callback();
    });
    Object.defineProperty(navigator, 'locks', { value: { request }, configurable: true });
    try {
      let answer: unknown;
      http.get('/users').subscribe((body) => (answer = body));
      backend.expectOne('/users').flush(null, UNAUTHORIZED);
      expect(request).toHaveBeenCalledWith(REFRESH_LOCK, expect.any(Function));

      store('access-other-tab', 'refresh-other-tab');
      release();
      const retry = await vi.waitFor(() => backend.expectOne('/users'));
      expect(retry.request.headers.get('Authorization')).toBe('Bearer access-other-tab');
      retry.flush('ok');
      expect(answer).toBe('ok');
      backend.expectNone('/api/session/refresh');
    } finally {
      delete (navigator as { locks?: unknown }).locks;
    }
  });

  it('signs out, goes home and asks to sign in again when the refresh is refused', () => {
    vi.useFakeTimers();
    let status = 0;
    http.get('/users').subscribe({ error: (e) => (status = e.status) });
    backend.expectOne('/users').flush(null, UNAUTHORIZED);
    backend.expectOne('/api/session/refresh').flush({ error: 'Not Authorized' }, UNAUTHORIZED);
    vi.advanceTimersByTime(REFRESH_SETTLE_MS);
    vi.useRealTimers();

    expect(status).toBe(401);
    expect(TestBed.inject(Auth).isLoggedIn()).toBe(false);
    expect(localStorage.getItem(SESSION_KEY)).toBeNull();
    expect(navigate).toHaveBeenCalledWith('/');
    expect(TestBed.inject(Alerts).list()).toEqual([{ type: 'info', msg: 'Please sign in again' }]);
  });

  it('keeps the session when the refresh fails for another reason', () => {
    http.get('/users').subscribe({ error: () => undefined });
    backend.expectOne('/users').flush(null, UNAUTHORIZED);
    backend
      .expectOne('/api/session/refresh')
      .flush(null, { status: 503, statusText: 'Unavailable' });

    expect(TestBed.inject(Auth).isLoggedIn()).toBe(true);
    expect(navigate).not.toHaveBeenCalled();
  });
});
