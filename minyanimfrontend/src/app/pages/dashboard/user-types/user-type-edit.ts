import { Component, OnInit, inject, input, signal } from '@angular/core';
import { NgForm } from '@angular/forms';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { UserType } from '../../../core/models';
import { UserTypeForm } from './user-type-form';

@Component({
  selector: 'app-user-type-edit',
  imports: [UserTypeForm],
  template: `
    @if (userType(); as type) {
      <app-user-type-form
        [title]="'Edit ' + type.name"
        [userType]="type"
        (save)="save($event, type)"
      />
    }
  `,
})
export class UserTypeEdit implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  readonly id = input.required<string>();
  protected readonly userType = signal<UserType | null>(null);

  ngOnInit(): void {
    this.api
      .userType(this.id())
      .subscribe({ next: (type) => this.userType.set(type), error: (e) => this.fail(e) });
  }

  protected save(form: NgForm, type: UserType): void {
    this.api.updateUserType(type).subscribe({
      next: (response) => {
        form.form.markAsPristine();
        this.alerts.add('success', 'Success! User type edited');
        console.info(response);
      },
      error: (e) => this.fail(e),
    });
  }

  private fail(error: unknown): void {
    this.alerts.add('danger', SOMETHING_WENT_WRONG);
    console.info(error);
  }
}
