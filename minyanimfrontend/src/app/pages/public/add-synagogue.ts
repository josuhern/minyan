import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { isConflict } from '../../core/http-errors';
import { Draft, Synagogue, User } from '../../core/models';
import { AlertsList } from '../../shared/alerts';
import { FieldError } from '../../shared/field-error';
import { IntlTelInputDirective } from '../../shared/intl-tel-input.directive';

/** Registers a new synagogue together with its administrator account. */
@Component({
  selector: 'app-add-synagogue',
  imports: [FormsModule, RouterLink, AlertsList, FieldError, IntlTelInputDirective],
  templateUrl: './add-synagogue.html',
})
export class AddSynagogue implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  private readonly router = inject(Router);

  protected site: Draft<Synagogue> = {};
  protected user: Draft<User> = {};
  protected readonly loading = signal(false);
  protected readonly showSynagogueHint = signal(true);
  protected readonly showUserHint = signal(true);

  ngOnInit(): void {
    this.api.adminUserType().subscribe({
      next: (type) => (this.user.user_type_id = type?.id),
      error: (error) => this.fail(error),
    });
  }

  protected save(form: NgForm): void {
    this.loading.set(true);
    this.api.checkEmail(this.user.email ?? '').subscribe({
      next: ({ exist }) => {
        if (exist) {
          this.alerts.add('danger', 'That user is already in use');
          form.controls['userEmail']?.setValue(undefined);
          this.loading.set(false);
          return;
        }
        this.api.createSynagogue(this.site).subscribe({
          next: (site) => {
            this.user.synagogue_id = site.id;
            this.api.createUser(this.user).subscribe({
              next: () => {
                form.form.markAsPristine();
                this.loading.set(false);
                this.alerts.add(
                  'success',
                  'Success! Synagogue and admin user added, your password has been seed to your email',
                );
                void this.router.navigateByUrl('/login');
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
          },
          error: (error) => {
            this.loading.set(false);
            this.fail(error);
          },
        });
      },
      error: (error) => this.fail(error),
    });
  }

  private fail(error: unknown): void {
    this.alerts.add('danger', SOMETHING_WENT_WRONG);
    console.info(error);
  }
}
