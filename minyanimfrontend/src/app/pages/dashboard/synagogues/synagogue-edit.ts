import { Component, OnInit, inject, input, signal } from '@angular/core';
import { NgForm } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Auth } from '../../../core/auth';
import { Synagogue } from '../../../core/models';
import { SynagogueForm } from './synagogue-form';

/**
 * Edits a synagogue: `/sucursalEditar/:id` (Root) or, without an id, the signed-in
 * admin's own synagogue (`/miSucursal`).
 */
@Component({
  selector: 'app-synagogue-edit',
  imports: [RouterLink, SynagogueForm],
  template: `
    <div class="row">
      <div class="col-md-12">
        <div class="page-header text-center">
          <h2>
            <i class="fa-solid fa-synagogue"></i> {{ own() ? '' : 'Edit ' }}{{ site()?.name }}
          </h2>
        </div>
      </div>
      <div class="col-md-12">
        @if (site(); as site) {
          <app-synagogue-form
            [site]="site"
            [withMessage]="!own()"
            [markRequired]="!own()"
            (save)="save($event, site)"
          />
        }
      </div>
      @if (!own()) {
        <div class="col-md-12">
          <a routerLink="/dashboard/sucursalLista" class="btn btn-danger"
            ><i class="fa-solid fa-arrow-left"></i> Back</a
          >
        </div>
      }
    </div>
  `,
})
export class SynagogueEdit implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  readonly id = input<string>();
  protected readonly own = signal(false);
  protected readonly site = signal<Synagogue | null>(null);

  ngOnInit(): void {
    this.own.set(!this.id());
    this.api.synagogue(this.id() ?? this.auth.payload().synagogue_id).subscribe({
      next: (site) => this.site.set(site),
      error: (e) => this.fail(e),
    });
  }

  protected save(form: NgForm, site: Synagogue): void {
    this.api.updateSynagogue(site).subscribe({
      next: (response) => {
        form.form.markAsPristine();
        this.alerts.add('success', 'Success!, Synagogue updated');
        console.info(response);
      },
      error: (e) => this.fail(e),
    });
  }

  private fail(error: unknown): void {
    this.alerts.add('danger', SOMETHING_WENT_WRONG);
    console.info(error);
  }
}

/** The signed-in admin's own synagogue. */
export { SynagogueEdit as MySynagogue };
