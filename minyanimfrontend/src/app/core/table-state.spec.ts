import { TableState, generatePages } from './table-state';

const rows = Array.from({ length: 14 }, (_, i) => ({
  id: i,
  name: i % 2 ? `Ana ${i}` : `Ben ${i}`,
  active: i % 3 === 0,
}));

describe('TableState', () => {
  it('pages 6 rows at a time', () => {
    const table = new TableState(rows);
    expect(table.pageRows().map((r) => r.id)).toEqual([0, 1, 2, 3, 4, 5]);
    table.page.set(3);
    expect(table.pageRows().map((r) => r.id)).toEqual([12, 13]);
  });

  it('filters case-insensitively on the string form and resets to page 1', () => {
    const table = new TableState(rows);
    table.page.set(2);
    table.setFilter('name', 'ana');
    expect(table.page()).toBe(1);
    expect(table.filtered().every((r) => r.name.startsWith('Ana'))).toBe(true);
    table.setFilter('active', 'TRU');
    expect(table.filtered().map((r) => r.id)).toEqual([3, 9]);
  });

  it('sorts ascending first, then toggles to descending', () => {
    const table = new TableState([{ n: 'b' }, { n: 'C' }, { n: 'a' }]);
    table.sortBy('n');
    expect(table.sorted().map((r) => r.n)).toEqual(['a', 'b', 'C']);
    table.sortBy('n');
    expect(table.sorted().map((r) => r.n)).toEqual(['C', 'b', 'a']);
  });
});

describe('generatePages', () => {
  it('is empty for a single page', () => {
    expect(generatePages(1, 6, 6)).toEqual([]);
  });

  it('shows prev, every page and next when there are few pages', () => {
    expect(generatePages(2, 14, 6).map((p) => p.type + (p.number ?? ''))).toEqual([
      'prev1',
      'first1',
      'page2',
      'last3',
      'next3',
    ]);
  });

  it('collapses distant pages into ellipses (same output as ng-table)', () => {
    const pages = generatePages(10, 120, 6).map((p) =>
      p.type === 'more' ? '…' : String(p.number),
    );
    expect(pages).toEqual(['9', '1', '…', '8', '9', '10', '11', '12', '…', '20', '11']);
  });
});
