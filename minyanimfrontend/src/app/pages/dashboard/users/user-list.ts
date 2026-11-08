import { Component, OnInit, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Auth } from '../../../core/auth';
import { downloadCsv } from '../../../core/csv';
import { User } from '../../../core/models';
import { TableState } from '../../../core/table-state';
import { DashboardState } from '../../../layout/dashboard-state';
import { AlertsList } from '../../../shared/alerts';
import { FilterCell, Pager, SortHeader } from '../../../shared/table';

@Component({
  selector: 'app-user-list',
  imports: [RouterLink, AlertsList, SortHeader, FilterCell, Pager],
  templateUrl: './user-list.html',
})
export class UserList implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  protected readonly state = inject(DashboardState);
  protected readonly table = signal(new TableState<User>([]));

  ngOnInit(): void {
    this.api.usersByUser(this.auth.payload().user_id).subscribe({
      next: (users) => this.table.set(new TableState(users)),
      error: (error) => this.fail(error),
    });
  }

  protected delete(user: User): void {
    this.api.deleteUser(user.id).subscribe({
      next: () => {
        this.alerts.add('success', 'User deleted');
        this.table.set(
          new TableState(
            this.table()
              .rows()
              .filter((u) => u !== user),
          ),
        );
      },
      error: (error) => this.fail(error),
    });
  }

  protected download(): void {
    downloadCsv(this.table().rows(), 'Usuarios.csv');
  }

  private fail(error: unknown): void {
    this.alerts.add('danger', SOMETHING_WENT_WRONG);
    console.info(error);
  }
}
