import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { Auth } from '../../core/auth';
import { fieldErrors, isConflict, passwordProblem } from '../../core/http-errors';
import { User } from '../../core/models';
import { DashboardState } from '../../layout/dashboard-state';
import { AlertsList } from '../../shared/alerts';
import { FieldError } from '../../shared/field-error';
import { IntlTelInputDirective } from '../../shared/intl-tel-input.directive';
import { PasswordFields } from '../../shared/password-fields';

@Component({
  selector: 'app-profile',
  imports: [FormsModule, AlertsList, FieldError, IntlTelInputDirective, PasswordFields],
  templateUrl: './profile.html',
})
export class Profile implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  protected readonly state = inject(DashboardState);

  protected readonly user = signal<User | null>(null);
  protected readonly loadingPassword = signal(false);
  protected currentPassword = '';
  protected password = '';

  ngOnInit(): void {
    this.api.user(this.auth.payload().user_id).subscribe({
      next: (user) => this.user.set(user),
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }

  protected updateUser(form: NgForm, user: User): void {
    this.api.updateUser(user).subscribe({
      next: () => {
        form.form.markAsPristine();
        this.alerts.add('success', 'Success, User updated!');
      },
      error: (error) => {
        this.alerts.add(
          'danger',
          isConflict(error) ? 'That email is already in use.' : SOMETHING_WENT_WRONG,
        );
        console.info(error);
      },
    });
  }

  /** Changes the own password; the member's other sessions end, this one stays. */
  protected updatePassword(form: NgForm): void {
    this.loadingPassword.set(true);
    this.api.updatePassword(this.currentPassword, this.password).subscribe({
      next: () => {
        this.loadingPassword.set(false);
        this.alerts.add('success', 'Success, password updated!');
        this.currentPassword = '';
        this.password = '';
        form.resetForm();
      },
      error: (error) => {
        this.loadingPassword.set(false);
        const problem = passwordProblem(error);
        if (fieldErrors(error, 'current_password').length) {
          this.alerts.add('danger', 'The current password is wrong.');
        } else if (problem) {
          this.alerts.add('danger', problem);
        } else {
          this.alerts.add('danger', SOMETHING_WENT_WRONG);
        }
        console.info(error);
      },
    });
  }
}
