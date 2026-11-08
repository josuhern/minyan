import { Component, inject, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Alerts } from '../../core/alerts';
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
        this.alerts.add('success', 'New password has been send to your email');
        form.resetForm();
      },
      error: (error) => {
        // 404 is the API's answer for an unknown email.
        if (hasStatus(error, 401, 404, 500)) {
          this.loading.set(false);
          this.alerts.add('danger', 'Wrong email address');
        }
      },
    });
  }
}
