import { Component, inject, signal } from '@angular/core';
import { NgForm } from '@angular/forms';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Draft, UserType } from '../../../core/models';
import { UserTypeForm } from './user-type-form';

@Component({
  selector: 'app-user-type-new',
  imports: [UserTypeForm],
  template: `<app-user-type-form
    title="New User Type"
    [userType]="userType()"
    [loading]="loading()"
    (save)="save($event)"
  />`,
})
export class UserTypeNew {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  protected readonly userType = signal<Draft<UserType>>({});
  protected readonly loading = signal(false);

  protected save(form: NgForm): void {
    this.loading.set(true);
    this.api.createUserType(this.userType()).subscribe({
      next: () => {
        form.resetForm();
        this.userType.set({});
        this.loading.set(false);
        this.alerts.add('success', 'Success! User type added');
      },
      error: (error) => {
        this.loading.set(false);
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }
}
