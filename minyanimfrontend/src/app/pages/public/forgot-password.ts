import { Component, inject, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { hasStatus } from '../../core/http-errors';
import { AlertsList } from '../../shared/alerts';
import { FieldError } from '../../shared/field-error';

@Component({
  selector: 'app-forgot-password',
  imports: [FormsModule, RouterLink, AlertsList, FieldError],
  templateUrl: './forgot-password.html',
})
export class ForgotPassword {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);

  protected email = '';
  protected readonly loading = signal(false);

  protected send(form: NgForm): void {
    this.loading.set(true);
    this.api.forgotPassword(this.email).subscribe({
      next: () => {
        form.form.markAsPristine();
        this.loading.set(false);
        this.alerts.add(
          'success',
          'If that email has an account, we sent a link to choose a new password.',
        );
        form.resetForm();
      },
      error: (error) => {
        this.loading.set(false);
        this.alerts.add(
          'danger',
          hasStatus(error, 429) ? 'Too many attempts. Wait a few minutes.' : SOMETHING_WENT_WRONG,
        );
      },
    });
  }
}
