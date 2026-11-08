import { DatePipe } from '@angular/common';
import { Component, OnInit, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Auth } from '../../../core/auth';
import { downloadCsv } from '../../../core/csv';
import { Pray } from '../../../core/models';
import { TableState } from '../../../core/table-state';
import { DashboardState } from '../../../layout/dashboard-state';
import { AlertsList } from '../../../shared/alerts';
import { FilterCell, Pager, SortHeader } from '../../../shared/table';

/** The schedule as a table (newest first). */
@Component({
  selector: 'app-pray-list',
  imports: [DatePipe, RouterLink, AlertsList, SortHeader, FilterCell, Pager],
  templateUrl: './pray-list.html',
})
export class PrayList implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  protected readonly state = inject(DashboardState);
  protected readonly table = signal(new TableState<Pray>([]));

  ngOnInit(): void {
    this.api.praysBySynagogue(this.auth.payload().synagogue_id).subscribe({
      next: (prays) =>
        this.table.set(new TableState(prays, 6, { field: 'date', direction: 'desc' })),
      error: (e) => this.fail(e),
    });
  }

  protected delete(pray: Pray): void {
    this.api.deletePray(pray.id).subscribe({
      next: () => {
        this.alerts.add('success', 'Pray deleted');
        this.table.set(
          new TableState(
            this.table()
              .rows()
              .filter((p) => p !== pray),
          ),
        );
      },
      error: (e) => this.fail(e),
    });
  }

  protected download(): void {
    downloadCsv(this.table().rows(), 'Schedule.csv');
  }

  private fail(error: unknown): void {
    this.alerts.add('danger', SOMETHING_WENT_WRONG);
    console.info(error);
  }
}
