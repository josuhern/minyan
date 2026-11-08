import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { Auth } from '../../core/auth';
import { isConflict } from '../../core/http-errors';
import { User } from '../../core/models';
import { DashboardState } from '../../layout/dashboard-state';
import { AlertsList } from '../../shared/alerts';
import { FieldError } from '../../shared/field-error';
import { IntlTelInputDirective } from '../../shared/intl-tel-input.directive';
import { MatchesDirective } from '../../shared/matches.directive';

@Component({
  selector: 'app-profile',
  imports: [FormsModule, AlertsList, FieldError, IntlTelInputDirective, MatchesDirective],
  templateUrl: './profile.html',
})
export class Profile implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  protected readonly state = inject(DashboardState);

  protected readonly user = signal<User | null>(null);
  protected readonly loadingPassword = signal(false);
  protected password = '';
  protected passwordConfirmation = '';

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

  protected updatePassword(form: NgForm, user: User): void {
    if (this.password !== this.passwordConfirmation) {
      this.alerts.add('warning', "Opps, password didn't match!");
      return;
    }
    this.loadingPassword.set(true);
    this.api.updatePassword(user.id, this.password).subscribe({
      next: () => {
        this.loadingPassword.set(false);
        this.alerts.add('success', 'Success, password updated!');
        form.resetForm();
      },
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        this.loadingPassword.set(false);
        console.info(error);
      },
    });
  }
}
