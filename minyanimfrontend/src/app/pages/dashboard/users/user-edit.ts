import { Component, OnInit, inject, input, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { errorText, isConflict } from '../../../core/http-errors';
import { User } from '../../../core/models';
import { DashboardState } from '../../../layout/dashboard-state';
import { AlertsList } from '../../../shared/alerts';
import { FieldError } from '../../../shared/field-error';
import { IntlTelInputDirective } from '../../../shared/intl-tel-input.directive';
import { UserFormData } from './user-form-data';

@Component({
  selector: 'app-user-edit',
  imports: [FormsModule, RouterLink, AlertsList, FieldError, IntlTelInputDirective],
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
  protected readonly sendingLink = signal(false);
  /** The email the API holds, where a link goes; the form's field may hold an unsaved one. */
  private savedEmail = '';

  ngOnInit(): void {
    this.api.user(this.id()).subscribe({
      next: (user) => {
        this.savedEmail = user?.email ?? '';
        this.user.set(user);
      },
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }

  protected update(form: NgForm, user: User): void {
    this.api.updateUser(user).subscribe({
      next: (saved) => {
        this.savedEmail = saved.email;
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

  /** Mails the member an invitation (if invited) or a link to choose a new password. */
  protected sendPasswordLink(user: User): void {
    const to = this.savedEmail;
    this.sendingLink.set(true);
    this.api.sendPasswordLink(user.id).subscribe({
      next: () => {
        this.sendingLink.set(false);
        this.alerts.add('success', `Link sent to ${to}`);
      },
      error: (error) => {
        this.sendingLink.set(false);
        const refusal = errorText(error);
        this.alerts.add(
          'danger',
          refusal === 'User is not active'
            ? 'Only an active member can receive a link.'
            : refusal === 'User has no valid email'
              ? 'Save a valid email for this member first.'
              : SOMETHING_WENT_WRONG,
        );
        console.info(error);
      },
    });
  }
}
