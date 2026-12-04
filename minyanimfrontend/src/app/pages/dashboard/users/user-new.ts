import { Component, inject, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Auth } from '../../../core/auth';
import { isConflict } from '../../../core/http-errors';
import { Draft, User } from '../../../core/models';
import { DashboardState } from '../../../layout/dashboard-state';
import { AlertsList } from '../../../shared/alerts';
import { FieldError } from '../../../shared/field-error';
import { IntlTelInputDirective } from '../../../shared/intl-tel-input.directive';
import { UserFormData } from './user-form-data';

@Component({
  selector: 'app-user-new',
  imports: [FormsModule, RouterLink, AlertsList, FieldError, IntlTelInputDirective],
  providers: [UserFormData],
  templateUrl: './user-new.html',
})
export class UserNew {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  protected readonly state = inject(DashboardState);
  protected readonly data = inject(UserFormData);

  /** Empty strings select the dropdowns' "Select a ..." placeholders. */
  private readonly blank = (): Draft<User> => ({ synagogue_id: '', user_type_id: '' });
  protected user = this.blank();
  protected readonly loading = signal(false);

  protected save(form: NgForm): void {
    this.loading.set(true);
    // Only Root picks the synagogue; everyone else adds users to their own.
    this.user.synagogue_id ||= this.auth.payload().synagogue_id;
    this.api.inviteUser(this.user).subscribe({
      next: () => {
        form.resetForm(this.blank());
        this.user = this.blank();
        this.loading.set(false);
        this.alerts.add('success', 'Member added. We sent them an invitation.');
      },
      error: (error) => {
        this.loading.set(false);
        this.alerts.add(
          'danger',
          isConflict(error) ? 'Please, try a diferent email.' : SOMETHING_WENT_WRONG,
        );
        console.info(error);
      },
    });
  }
}
