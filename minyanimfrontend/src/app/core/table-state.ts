import { computed, signal } from '@angular/core';
import { matchesValue } from './filtering';

export type SortDirection = 'asc' | 'desc';

export interface PageButton {
  type: 'prev' | 'first' | 'page' | 'more' | 'last' | 'next';
  number?: number;
  active: boolean;
  current?: boolean;
}

function compare(a: unknown, b: unknown): number {
  if (a === b) return 0;
  if (a === null || a === undefined) return 1;
  if (b === null || b === undefined) return -1;
  const x = typeof a === 'string' ? a.toLowerCase() : a;
  const y = typeof b === 'string' ? b.toLowerCase() : b;
  return (x as number) < (y as number) ? -1 : (x as number) > (y as number) ? 1 : 0;
}

/**
 * Client-side filter / sort / paginate state for the admin list tables (behaves like the
 * previous app's ng-table: per-column text filters reset to page 1; clicking a header
 * sorts ascending, clicking it again sorts descending; numbered pager when > 1 page).
 */
export class TableState<T extends object> {
  readonly rows = signal<T[]>([]);
  readonly filters = signal<Record<string, string>>({});
  readonly sorting = signal<{ field: string; direction: SortDirection } | null>(null);
  readonly page = signal(1);

  constructor(
    rows: T[],
    readonly count = 6,
    sorting: { field: string; direction: SortDirection } | null = null,
  ) {
    this.rows.set(rows);
    this.sorting.set(sorting);
  }

  readonly filtered = computed(() => {
    const active = Object.entries(this.filters()).filter(([, value]) => value);
    return this.rows().filter((row) =>
      active.every(([field, value]) =>
        matchesValue((row as Record<string, unknown>)[field], value),
      ),
    );
  });

  readonly sorted = computed(() => {
    const sorting = this.sorting();
    if (!sorting) return this.filtered();
    const sign = sorting.direction === 'asc' ? 1 : -1;
    return [...this.filtered()].sort(
      (a, b) =>
        sign *
        compare(
          (a as Record<string, unknown>)[sorting.field],
          (b as Record<string, unknown>)[sorting.field],
        ),
    );
  });

  readonly pageRows = computed(() => {
    const start = (this.page() - 1) * this.count;
    return this.sorted().slice(start, start + this.count);
  });

  readonly pages = computed(() => generatePages(this.page(), this.filtered().length, this.count));

  filter(field: string): string {
    return this.filters()[field] ?? '';
  }

  setFilter(field: string, value: string): void {
    this.filters.update((filters) => ({ ...filters, [field]: value }));
    this.page.set(1);
  }

  sortBy(field: string): void {
    const current = this.sorting();
    const direction = current?.field === field && current.direction === 'asc' ? 'desc' : 'asc';
    this.sorting.set({ field, direction });
  }

  sortClass(field: string): Record<string, boolean> {
    const current = this.sorting();
    return {
      'sort-asc': current?.field === field && current.direction === 'asc',
      'sort-desc': current?.field === field && current.direction === 'desc',
    };
  }

  remove(row: T): void {
    this.rows.update((rows) => rows.filter((r) => r !== row));
  }
}

/** Pager buttons: prev, first, up to 11 blocks with ellipses, last, next. */
export function generatePages(
  currentPage: number,
  totalItems: number,
  pageSize: number,
): PageButton[] {
  const maxBlocks = 11;
  const minBlocks = 5;
  const pages: PageButton[] = [];
  const numPages = Math.ceil(totalItems / pageSize);
  if (numPages <= 1) return pages;

  pages.push({ type: 'prev', number: Math.max(1, currentPage - 1), active: currentPage > 1 });
  pages.push({ type: 'first', number: 1, active: currentPage > 1, current: currentPage === 1 });
  const maxPivotPages = Math.round((maxBlocks - minBlocks) / 2);
  let minPage = Math.max(2, currentPage - maxPivotPages);
  const maxPage = Math.min(numPages - 1, currentPage + maxPivotPages * 2 - (currentPage - minPage));
  minPage = Math.max(2, minPage - (maxPivotPages * 2 - (maxPage - minPage)));
  for (let i = minPage; i <= maxPage; i++) {
    if ((i === minPage && i !== 2) || (i === maxPage && i !== numPages - 1)) {
      pages.push({ type: 'more', active: false });
    } else {
      pages.push({
        type: 'page',
        number: i,
        active: currentPage !== i,
        current: currentPage === i,
      });
    }
  }
  pages.push({
    type: 'last',
    number: numPages,
    active: currentPage !== numPages,
    current: currentPage === numPages,
  });
  pages.push({
    type: 'next',
    number: Math.min(numPages, currentPage + 1),
    active: currentPage < numPages,
  });
  return pages;
}
