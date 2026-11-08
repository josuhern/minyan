import { matchesAnyField } from './filtering';

describe('matchesAnyField', () => {
  const site = {
    id: 'abc-123',
    name: 'Island Synagogue',
    address: '8685 SE 47th St, Mercer Island',
    phone: null,
  };

  it('matches any field, case-insensitively', () => {
    expect(matchesAnyField(site, 'island')).toBe(true);
    expect(matchesAnyField(site, 'mercer')).toBe(true);
    expect(matchesAnyField(site, 'ABC')).toBe(true);
  });

  it('treats an empty search as a match and never matches null', () => {
    expect(matchesAnyField(site, '')).toBe(true);
    expect(matchesAnyField(site, 'null')).toBe(false);
  });
});
