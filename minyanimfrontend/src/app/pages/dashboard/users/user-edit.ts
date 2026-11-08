import { Component, OnInit, inject, input, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { isConflict } from '../../../core/http-errors';
import { User } from '../../../core/models';
import { DashboardState } from '../../../layout/dashboard-state';
import { AlertsList } from '../../../shared/alerts';
import { FieldError } from '../../../shared/field-error';
import { IntlTelInputDirective } from '../../../shared/intl-tel-input.directive';
import { MatchesDirective } from '../../../shared/matches.directive';
import { UserFormData } from './user-form-data';

@Component({
  selector: 'app-user-edit',
  imports: [
    FormsModule,
    RouterLink,
    AlertsList,
    FieldError,
    IntlTelInputDirective,
    MatchesDirective,
  ],
  providers: [UserFormData],
  templateUrl: './user-edit.html',
})
export class UserEdit implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  protected readonly state = inject(DashboardState);
  protected readonly data = inject(UserFormData);

  readonly id = input.required<string>();
  protected readonly user = signal<User | null>(null);
  protected readonly loadingPassword = signal(false);
  protected password = '';
  protected passwordConfirmation = '';

  ngOnInit(): void {
    this.api.user(this.id()).subscribe({
      next: (user) => this.user.set(user),
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }

  protected update(form: NgForm, user: User): void {
    this.api.updateUser(user).subscribe({
      next: () => {
        form.form.markAsPristine();
        this.alerts.add('success', 'Success! User updated');
      },
      error: (error) => {
        this.alerts.add(
          'danger',
          isConflict(error) ? 'Please, Try another email' : SOMETHING_WENT_WRONG,
        );
      },
    });
  }

  protected updatePassword(form: NgForm, user: User): void {
    if (this.password !== this.passwordConfirmation) {
      this.alerts.add('warning', "Opps, New passwords don't match");
      return;
    }
    this.loadingPassword.set(true);
    this.api.updatePassword(user.id, this.password).subscribe({
      next: () => {
        this.loadingPassword.set(false);
        form.form.markAsPristine();
        this.alerts.add('success', 'Success! password updated');
      },
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        this.loadingPassword.set(false);
        console.info(error);
      },
    });
  }
}
