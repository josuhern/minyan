import { Component, inject, signal } from '@angular/core';
import { NgForm } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Draft, Synagogue } from '../../../core/models';
import { SynagogueForm } from './synagogue-form';

@Component({
  selector: 'app-synagogue-new',
  imports: [RouterLink, SynagogueForm],
  template: `
    <div class="row">
      <div class="col-md-12">
        <div class="page-header text-center">
          <h2><i class="fa-solid fa-synagogue"></i> New Synagogue</h2>
        </div>
      </div>
      <div class="col-md-12">
        <app-synagogue-form [site]="site()" [loading]="loading()" (save)="save($event)" />
      </div>
      <div class="col-md-12">
        <a routerLink="/dashboard/sucursalLista" class="btn btn-danger"
          ><i class="fa-solid fa-arrow-left"></i> Back</a
        >
      </div>
    </div>
  `,
})
export class SynagogueNew {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  protected readonly site = signal<Draft<Synagogue>>({});
  protected readonly loading = signal(false);

  protected save(form: NgForm): void {
    this.loading.set(true);
    this.api.createSynagogue(this.site()).subscribe({
      next: () => {
        form.resetForm();
        this.site.set({});
        this.loading.set(false);
        this.alerts.add('success', 'Success! Synagogue added');
      },
      error: (error) => {
        this.loading.set(false);
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }
}
