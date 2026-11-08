import { Component, OnInit, inject, input, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Synagogue } from '../../../core/models';
import { AlertsList } from '../../../shared/alerts';

@Component({
  selector: 'app-synagogue-view',
  imports: [RouterLink, AlertsList],
  template: `
    <div class="row">
      <div class="col-md-12">
        <div class="page-header text-center">
          <h2><i class="fa-solid fa-synagogue"></i> Synagogue</h2>
        </div>
      </div>
      <div class="col-md-12">
        <app-alerts />
        <ul class="list-group">
          <li class="list-group-item"><strong>Name: </strong> {{ site()?.name }}</li>
          <li class="list-group-item"><strong>Address: </strong> {{ site()?.address }}</li>
          <li class="list-group-item"><strong>Phone: </strong> {{ site()?.phone }}</li>
          <li class="list-group-item"><strong>SMS Remider: </strong> {{ site()?.message }}</li>
        </ul>
      </div>
      <div class="col-md-12">
        <a routerLink="/dashboard/sucursalLista" class="btn btn-danger"
          ><i class="fa-solid fa-arrow-left"></i> Back</a
        >
      </div>
    </div>
  `,
})
export class SynagogueView implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  readonly id = input.required<string>();
  protected readonly site = signal<Synagogue | null>(null);

  ngOnInit(): void {
    this.api.synagogue(this.id()).subscribe({
      next: (site) => this.site.set(site),
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }
}
