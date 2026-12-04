import { Component, OnInit, inject, input, signal } from '@angular/core';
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

/** Self-registration into an existing synagogue (as a "User"), signed in at once. */
@Component({
  selector: 'app-register-user',
  imports: [FormsModule, RouterLink, AlertsList, FieldError, IntlTelInputDirective, PasswordFields],
  templateUrl: './register-user.html',
})
export class RegisterUser implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  private readonly router = inject(Router);

  /** Synagogue id from the URL. */
  readonly id = input.required<string>();

  protected user: Draft<User> = {};
  protected password = '';
  protected readonly site = signal<Synagogue | null>(null);
  protected readonly loading = signal(false);

  ngOnInit(): void {
    const fail = (error: unknown) => {
      this.alerts.add('danger', SOMETHING_WENT_WRONG);
      console.info(error);
    };
    this.api
      .defaultUserType()
      .subscribe({ next: (type) => (this.user.user_type_id = type?.id), error: fail });
    this.api.synagogue(this.id()).subscribe({
      next: (site) => {
        this.site.set(site);
        this.user.synagogue_id = site.id;
      },
      error: fail,
    });
  }

  protected save(form: NgForm): void {
    this.loading.set(true);
    this.api.register({ ...this.user, password: this.password }).subscribe({
      next: (tokens) => {
        form.form.markAsPristine();
        this.loading.set(false);
        this.auth.saveTokens(tokens);
        void this.router.navigateByUrl('/dashboard/minyan');
      },
      error: (error) => {
        this.loading.set(false);
        const problem = passwordProblem(error);
        if (fieldErrors(error, 'email').length) {
          this.alerts.add('danger', 'Looks like you already have an account.');
          form.controls['email']?.setValue(undefined);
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
