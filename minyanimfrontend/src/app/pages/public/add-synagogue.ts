import { Component, inject, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { Auth } from '../../core/auth';
import { fieldErrors, passwordProblem } from '../../core/http-errors';
import { Draft, Synagogue, User } from '../../core/models';
import { AlertsList } from '../../shared/alerts';
import { FieldError } from '../../shared/field-error';
import { IntlTelInputDirective } from '../../shared/intl-tel-input.directive';
import { PasswordFields } from '../../shared/password-fields';

/** Registers a new synagogue together with its administrator account, who is signed in at once. */
@Component({
  selector: 'app-add-synagogue',
  imports: [FormsModule, RouterLink, AlertsList, FieldError, IntlTelInputDirective, PasswordFields],
  templateUrl: './add-synagogue.html',
})
export class AddSynagogue {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  private readonly router = inject(Router);

  protected site: Draft<Synagogue> = {};
  protected user: Draft<User> = {};
  protected password = '';
  protected readonly loading = signal(false);
  protected readonly showSynagogueHint = signal(true);
  protected readonly showUserHint = signal(true);

  protected save(form: NgForm): void {
    this.loading.set(true);
    this.api.registerSynagogue(this.site, { ...this.user, password: this.password }).subscribe({
      next: (answer) => {
        form.form.markAsPristine();
        this.loading.set(false);
        this.auth.saveTokens(answer);
        void this.router.navigateByUrl('/dashboard/minyan');
      },
      error: (error) => {
        this.loading.set(false);
        const problem = passwordProblem(error);
        if (fieldErrors(error, 'email').length) {
          this.alerts.add('danger', 'That email is already in use.');
          form.controls['userEmail']?.setValue(undefined);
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
