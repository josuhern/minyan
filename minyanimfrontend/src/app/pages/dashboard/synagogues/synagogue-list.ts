import { Component, OnInit, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { downloadCsv } from '../../../core/csv';
import { Synagogue } from '../../../core/models';
import { TableState } from '../../../core/table-state';
import { DashboardState } from '../../../layout/dashboard-state';
import { AlertsList } from '../../../shared/alerts';
import { FilterCell, Pager, SortHeader } from '../../../shared/table';

@Component({
  selector: 'app-synagogue-list',
  imports: [RouterLink, AlertsList, SortHeader, FilterCell, Pager],
  template: `
    <div class="row">
      <div class="col-md-12">
        <div class="page-header text-center">
          <h2><i class="fa-solid fa-synagogue"></i> Synagogues</h2>
        </div>
      </div>
      <div class="col-md-2">
        @if (state.canDownload()) {
          <button type="button" class="btn btn-default" (click)="download()">
            <i class="fa-solid fa-download">&nbsp;</i>Download CSV
          </button>
        }
      </div>
      <div class="col-md-2 offset-md-8">
        @if (state.permissions()?.write) {
          <a routerLink="/dashboard/sucursalAlta" class="btn btn-oscuro btn-block">New Synagogue</a>
        }
      </div>
      <div class="col-md-12">
        <app-alerts />
        <div class="table-responsive">
          @let t = table();
          <table class="table ng-table">
            <thead>
              <tr class="ng-table-sort-header">
                <th appSortHeader="name" [table]="t">Name</th>
                <th appSortHeader="address" [table]="t">Address</th>
                <th appSortHeader="phone" [table]="t">Phone</th>
                @if (state.canDelete()) {
                  <th class="header"></th>
                }
                @if (state.permissions()?.edit) {
                  <th class="header"></th>
                }
                @if (state.permissions()?.read) {
                  <th class="header"></th>
                }
              </tr>
              <tr class="ng-table-filters">
                <th appFilterCell="name" [table]="t"></th>
                <th appFilterCell="address" [table]="t"></th>
                <th appFilterCell="phone" [table]="t"></th>
                @if (state.canDelete()) {
                  <th class="filter"></th>
                }
                @if (state.permissions()?.edit) {
                  <th class="filter"></th>
                }
                @if (state.permissions()?.read) {
                  <th class="filter"></th>
                }
              </tr>
            </thead>
            <tbody>
              @for (x of t.pageRows(); track x.id) {
                <tr>
                  <td>{{ x.name }}</td>
                  <td>{{ x.address }}</td>
                  <td>{{ x.phone }}</td>
                  @if (state.canDelete()) {
                    <td>
                      <button class="btn btn-danger btn-block" (click)="delete(x)">Delete</button>
                    </td>
                  }
                  @if (state.permissions()?.edit) {
                    <td>
                      <a
                        class="btn btn-warning btn-block"
                        [routerLink]="['/dashboard/sucursalEditar', x.id]"
                        >Edit</a
                      >
                    </td>
                  }
                  @if (state.permissions()?.read) {
                    <td>
                      <a
                        class="btn btn-success btn-block"
                        [routerLink]="['/dashboard/sucursalVista', x.id]"
                        >More</a
                      >
                    </td>
                  }
                </tr>
              }
            </tbody>
          </table>
          <app-pager [table]="t" />
        </div>
      </div>
    </div>
  `,
})
export class SynagogueList implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  protected readonly state = inject(DashboardState);
  protected readonly table = signal(new TableState<Synagogue>([]));

  ngOnInit(): void {
    this.api.synagogues().subscribe({
      next: (sites) => this.table.set(new TableState(sites)),
      error: (e) => this.fail(e),
    });
  }

  protected delete(site: Synagogue): void {
    this.api.deleteSynagogue(site.id).subscribe({
      next: () => {
        this.alerts.add('success', 'Synagogue deleted');
        this.table.set(
          new TableState(
            this.table()
              .rows()
              .filter((s) => s !== site),
          ),
        );
      },
      error: (e) => this.fail(e),
    });
  }

  protected download(): void {
    downloadCsv(this.table().rows(), 'Sucursales.csv');
  }

  private fail(error: unknown): void {
    this.alerts.add('danger', SOMETHING_WENT_WRONG);
    console.info(error);
  }
}
