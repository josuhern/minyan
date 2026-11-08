import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { Auth } from '../../core/auth';
import { User } from '../../core/models';
import { AlertsList } from '../../shared/alerts';
import { joinPhoneNumbers, sendIosSms } from '../../shared/sms';

/** "Get in touch": text a custom message to the synagogue's active members (mobile app only). */
@Component({
  selector: 'app-send-sms',
  imports: [FormsModule, AlertsList],
  templateUrl: './send-sms.html',
})
export class SendSms implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);

  protected readonly users = signal<User[]>([]);
  protected readonly selected = signal<ReadonlySet<string>>(new Set());
  protected readonly allSelected = signal(true);
  protected message = '';

  ngOnInit(): void {
    this.api.activeUsers(this.auth.payload().user_id).subscribe({
      next: (users) => {
        this.users.set(users);
        this.selected.set(new Set(users.map((u) => u.id)));
      },
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }

  protected toggleAll(): void {
    const all = !this.allSelected();
    this.allSelected.set(all);
    this.selected.set(new Set(all ? this.users().map((u) => u.id) : []));
  }

  protected toggle(user: User): void {
    this.selected.update((selected) => {
      const next = new Set(selected);
      if (!next.delete(user.id)) next.add(user.id);
      return next;
    });
  }

  protected send(form: NgForm): void {
    try {
      // Sends to every active member listed; the selection is not applied (as before).
      if (sendIosSms(joinPhoneNumbers(this.users()), this.message)) {
        this.alerts.add('success', 'All right, reminders sent');
        form.resetForm();
      } else {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
      }
    } catch (error) {
      console.error(error);
    }
  }
}
