import { DatePipe } from '@angular/common';
import { Component, OnInit, inject, input, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { User } from '../../../core/models';
import { AlertsList } from '../../../shared/alerts';

@Component({
  selector: 'app-user-view',
  imports: [DatePipe, RouterLink, AlertsList],
  template: `
    <div class="row">
      <div class="col-md-12">
        <div class="page-header text-center">
          <h2><i class="fa-solid fa-users"></i> User</h2>
        </div>
      </div>
      <div class="col-md-12">
        <app-alerts />
        <ul class="list-group">
          <li class="list-group-item">
            <strong>First name: </strong> {{ user()?.name }}
            @if (user()?.invited) {
              <span class="badge bg-secondary">Invited</span>
            }
          </li>
          <li class="list-group-item"><strong>Last name: </strong> {{ user()?.lastname }}</li>
          <li class="list-group-item"><strong>Email: </strong> {{ user()?.email }}</li>
          <li class="list-group-item"><strong>Phone: </strong> {{ user()?.phone }}</li>
          <li class="list-group-item"><strong>User Type: </strong>{{ user()?.user_type_name }}</li>
          <li class="list-group-item"><strong>Synagogue: </strong>{{ user()?.synagogue_name }}</li>
          <li class="list-group-item">
            <strong>Status: </strong>{{ user()?.active ? 'Active' : 'Inactive' }}
          </li>
          <li class="list-group-item">
            <strong>Creation date: </strong>{{ user()?.created_at | date: 'MMM d, y h:mm:ss a' }}
          </li>
        </ul>
      </div>
      <div class="col-md-12">
        <a routerLink="/dashboard/usuariosLista" class="btn btn-danger"
          ><i class="fa-solid fa-arrow-left"></i> Back</a
        >
      </div>
    </div>
  `,
})
export class UserView implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  readonly id = input.required<string>();
  protected readonly user = signal<User | null>(null);

  ngOnInit(): void {
    this.api.user(this.id()).subscribe({
      next: (user) => this.user.set(user),
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }
}
