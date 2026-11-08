import { Injectable, inject, signal } from '@angular/core';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Synagogue, UserType } from '../../../core/models';

/** User types and synagogues for the user forms' dropdowns. */
@Injectable()
export class UserFormData {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  readonly userTypes = signal<UserType[]>([]);
  readonly sites = signal<Synagogue[]>([]);

  constructor() {
    const fail = (error: unknown) => {
      this.alerts.add('danger', SOMETHING_WENT_WRONG);
      console.info(error);
    };
    this.api.userTypes().subscribe({ next: (types) => this.userTypes.set(types), error: fail });
    this.api.synagogues().subscribe({ next: (sites) => this.sites.set(sites), error: fail });
  }
}
