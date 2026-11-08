import { DatePipe } from '@angular/common';
import { Component, DestroyRef, OnInit, inject, signal } from '@angular/core';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { Auth } from '../../core/auth';
import { Attendance, AttendanceStatus, Pray, User } from '../../core/models';
import { AlertsList } from '../../shared/alerts';
import { joinPhoneNumbers, sendIosSms } from '../../shared/sms';

/** A pray with its attendance, as shown in the accordion. */
interface PrayPanel extends Pray {
  open: boolean;
  /** Past prays cannot be answered any more. */
  disabled: boolean;
  panelClass: 'panel-claro' | 'panel-oscuro';
  attendance: Attendance[];
  /** Number of confirmed ("I will be there") answers. */
  minyan: number;
}

/** Ten confirmed answers make a minyan. */
export const MINYAN_SIZE = 10;
const REFRESH_MS = 5000;

@Component({
  selector: 'app-minyan',
  imports: [DatePipe, AlertsList],
  templateUrl: './minyan.html',
})
export class MinyanPage implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  private readonly token = this.auth.payload();

  protected readonly MINYAN_SIZE = MINYAN_SIZE;
  protected readonly viewDate = signal(new Date());
  protected readonly user = signal<User | null>(null);
  protected readonly prays = signal<PrayPanel[] | null>(null);

  constructor() {
    const timer = setInterval(() => {
      this.viewDate.set(new Date());
      this.updateAttendance();
    }, REFRESH_MS);
    inject(DestroyRef).onDestroy(() => clearInterval(timer));
  }

  ngOnInit(): void {
    this.api.todayPrays(this.token.synagogue_id).subscribe({
      next: (prays) => {
        const now = this.viewDate();
        this.prays.set(
          prays.map((pray) => {
            const past = now > new Date(pray.date);
            return {
              ...pray,
              open: !past,
              disabled: past,
              panelClass: past ? 'panel-claro' : 'panel-oscuro',
              attendance: [],
              minyan: 0,
            };
          }),
        );
        this.updateAttendance();
      },
      error: (error) => this.fail(error),
    });
    this.api.user(this.token.user_id).subscribe({
      next: (user) => this.user.set(user),
      error: (error) => this.fail(error),
    });
  }

  protected updateAttendance(): void {
    for (const pray of this.prays() ?? []) {
      this.api
        .attendance(pray.id)
        .subscribe((attendance) =>
          this.prays.update((prays) =>
            (prays ?? []).map((p) =>
              p.id === pray.id
                ? { ...p, attendance, minyan: attendance.filter((a) => a.status === 1).length }
                : p,
            ),
          ),
        );
    }
  }

  protected toggle(pray: PrayPanel): void {
    this.prays.update((prays) =>
      (prays ?? []).map((p) => (p.id === pray.id ? { ...p, open: !p.open } : p)),
    );
  }

  protected answer(prayId: string, status: AttendanceStatus): void {
    this.api.saveAttendance({ user_id: this.token.user_id, pray_id: prayId, status }).subscribe({
      next: () => this.updateAttendance(),
      error: (error) => this.fail(error),
    });
  }

  protected withStatus(pray: PrayPanel, status: AttendanceStatus): Attendance[] {
    return pray.attendance.filter((a) => a.status === status);
  }

  /** Texts every active member the synagogue's reminder (mobile app only). */
  protected sendReminder(): void {
    this.api.activeUsers(this.token.user_id).subscribe({
      next: (users) => {
        try {
          const sent = sendIosSms(joinPhoneNumbers(users), this.user()?.synagogue_message);
          if (sent) this.alerts.add('success', 'All right, reminders were sent');
          else this.alerts.add('danger', SOMETHING_WENT_WRONG);
        } catch (error) {
          this.fail(error);
        }
      },
      error: (error) => this.fail(error),
    });
  }

  private fail(error: unknown): void {
    this.alerts.add('danger', SOMETHING_WENT_WRONG);
    console.info(error);
  }
}
