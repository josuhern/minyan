import { Component, input } from '@angular/core';
import { TableState } from '../core/table-state';

/** Sortable column header: `<th appSortHeader="name" [table]="table">Name</th>`. */
@Component({
  selector: 'th[appSortHeader]',
  host: {
    class: 'header sortable',
    '[class.sort-asc]': 'table().sortClass(appSortHeader())["sort-asc"]',
    '[class.sort-desc]': 'table().sortClass(appSortHeader())["sort-desc"]',
    '(click)': 'table().sortBy(appSortHeader())',
  },
  template: `<div class="ng-table-header">
    <span class="sort-indicator"><ng-content /></span>
  </div>`,
})
export class SortHeader {
  readonly appSortHeader = input.required<string>();
  readonly table = input.required<TableState<object>>();
}

/** Text filter cell for the filter row: `<th appFilterCell="name" [table]="table"></th>`. */
@Component({
  selector: 'th[appFilterCell]',
  host: { class: 'filter' },
  template: `
    <div class="filter-cell">
      <input
        type="text"
        class="input-filter form-control"
        [name]="appFilterCell()"
        [value]="table().filter(appFilterCell())"
        (input)="table().setFilter(appFilterCell(), $any($event.target).value)"
      />
    </div>
  `,
})
export class FilterCell {
  readonly appFilterCell = input.required<string>();
  readonly table = input.required<TableState<object>>();
}

@Component({
  selector: 'app-pager',
  template: `
    @if (table().pages().length) {
      <div class="ng-table-pager">
        <ul class="pagination ng-table-pagination">
          @for (page of table().pages(); track $index) {
            <li
              class="page-item"
              [class.disabled]="!page.active && !page.current"
              [class.active]="page.current"
            >
              <a
                class="page-link"
                href=""
                (click)="$event.preventDefault(); page.number && table().page.set(page.number)"
              >
                @switch (page.type) {
                  @case ('prev') {
                    &laquo;
                  }
                  @case ('next') {
                    &raquo;
                  }
                  @case ('more') {
                    &#8230;
                  }
                  @default {
                    {{ page.number }}
                  }
                }
              </a>
            </li>
          }
        </ul>
      </div>
    }
  `,
})
export class Pager {
  readonly table = input.required<TableState<object>>();
}
