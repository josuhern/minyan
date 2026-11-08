import { Component, inject } from '@angular/core';
import { Alerts } from '../core/alerts';

@Component({
  selector: 'app-alerts',
  template: `
    @for (alert of alerts.list(); track $index) {
      <div class="alert alert-{{ alert.type }}">
        <strong>{{ alert.msg }}</strong>
      </div>
    }
  `,
})
export class AlertsList {
  protected readonly alerts = inject(Alerts);
}
