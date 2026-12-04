import { Component, inject, input, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { Auth } from '../../core/auth';
import { hasStatus, passwordProblem } from '../../core/http-errors';
import { AlertsList } from '../../shared/alerts';
import { PasswordFields } from '../../shared/password-fields';

/** Opened from the link of an invitation or a password email: the member chooses a password. */
@Component({
  selector: 'app-set-password',
  imports: [FormsModule, RouterLink, AlertsList, PasswordFields],
  templateUrl: './set-password.html',
})
export class SetPassword {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  private readonly router = inject(Router);

  /** The link's token, from `?token=` in the URL. */
  readonly token = input<string>();

  protected password = '';
  protected readonly loading = signal(false);
  protected readonly invalidLink = signal(false);

  protected save(): void {
    this.loading.set(true);
    this.api.setPassword(this.token() ?? '', this.password).subscribe({
      next: () => {
        this.loading.set(false);
        // Choosing a password ends every session of the member, this browser's included.
        this.auth.clear();
        this.alerts.add('success', 'Your password is set. Sign in.');
        void this.router.navigateByUrl('/login');
      },
      error: (error) => {
        this.loading.set(false);
        const problem = passwordProblem(error);
        if (problem) this.alerts.add('danger', problem);
        else if (hasStatus(error, 422)) this.invalidLink.set(true);
        else this.alerts.add('danger', SOMETHING_WENT_WRONG);
      },
    });
  }
}
