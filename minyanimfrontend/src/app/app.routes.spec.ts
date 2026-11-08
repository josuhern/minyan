import { UrlSegment } from '@angular/router';
import { registerUserMatcher } from './app.routes';

describe('registerUserMatcher', () => {
  it('reads the synagogue id that directly follows "registerUser"', () => {
    const result = registerUserMatcher([new UrlSegment('registerUserd32366c1-5098', {})]);
    expect(result?.posParams?.['id'].path).toBe('d32366c1-5098');
  });

  it('ignores other paths', () => {
    expect(registerUserMatcher([new UrlSegment('registrar', {})])).toBeNull();
  });
});
