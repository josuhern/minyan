import { Component, OnInit, inject, input, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { UserType } from '../../../core/models';
import { AlertsList } from '../../../shared/alerts';

@Component({
  selector: 'app-user-type-view',
  imports: [RouterLink, AlertsList],
  template: `
    <div class="row">
      <div class="col-md-12">
        <div class="page-header text-center">
          <h2><i class="fa-solid fa-cubes"></i> User Type</h2>
        </div>
      </div>
      <div class="col-md-12">
        <app-alerts />
        <ul class="list-group">
          <li class="list-group-item"><strong>Name: </strong> {{ userType()?.name }}</li>
        </ul>
      </div>
      <div class="col-md-12">
        <a routerLink="/dashboard/tipoUsuarioLista" class="btn btn-danger"
          ><i class="fa-solid fa-arrow-left"></i> Back</a
        >
      </div>
    </div>
  `,
})
export class UserTypeView implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  readonly id = input.required<string>();
  protected readonly userType = signal<UserType | null>(null);

  ngOnInit(): void {
    this.api.userType(this.id()).subscribe({
      next: (type) => this.userType.set(type),
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }
}
