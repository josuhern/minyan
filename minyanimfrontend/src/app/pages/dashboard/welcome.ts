import { Component, OnInit, inject, signal } from '@angular/core';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { Auth } from '../../core/auth';
import { User } from '../../core/models';

@Component({
  selector: 'app-welcome',
  template: `
    <div class="jumbotron text-center">
      <h1>
        Welcome! <br /><small>{{ user()?.name }} {{ user()?.lastname }}</small>
      </h1>
    </div>
  `,
})
export class Welcome implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  protected readonly user = signal<User | null>(null);

  ngOnInit(): void {
    this.api.user(this.auth.payload().user_id).subscribe({
      next: (user) => this.user.set(user),
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }
}
