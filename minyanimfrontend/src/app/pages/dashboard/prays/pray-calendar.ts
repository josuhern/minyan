import { DatePipe } from '@angular/common';
import { Component, OnInit, inject, signal } from '@angular/core';
import { Router, RouterLink } from '@angular/router';
import {
  CalendarDayViewComponent,
  CalendarEvent,
  CalendarMonthViewComponent,
  CalendarNextViewDirective,
  CalendarPreviousViewDirective,
  CalendarTodayDirective,
  CalendarView,
  CalendarWeekViewComponent,
  DateAdapter,
  provideCalendar,
} from 'angular-calendar';
import { adapterFactory } from 'angular-calendar/date-adapters/date-fns';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Auth } from '../../../core/auth';
import { downloadCsv } from '../../../core/csv';
import { DashboardState } from '../../../layout/dashboard-state';

const EVENT_COLOR = { primary: '#215c5f', secondary: '#3f7073' };

/** The schedule as a day / week / month calendar; clicking an appointment opens it for editing. */
@Component({
  selector: 'app-pray-calendar',
  imports: [
    DatePipe,
    RouterLink,
    CalendarPreviousViewDirective,
    CalendarTodayDirective,
    CalendarNextViewDirective,
    CalendarMonthViewComponent,
    CalendarWeekViewComponent,
    CalendarDayViewComponent,
  ],
  providers: [provideCalendar({ provide: DateAdapter, useFactory: adapterFactory })],
  templateUrl: './pray-calendar.html',
})
export class PrayCalendar implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  private readonly router = inject(Router);
  protected readonly state = inject(DashboardState);

  protected readonly CalendarView = CalendarView;
  protected readonly view = signal<CalendarView>(CalendarView.Day);
  protected readonly viewDate = signal(new Date());
  protected readonly events = signal<CalendarEvent<{ id: string }>[]>([]);

  ngOnInit(): void {
    this.api.praysBySynagogue(this.auth.payload().synagogue_id).subscribe({
      next: (prays) =>
        this.events.set(
          prays.map((pray) => {
            const start = new Date(pray.date);
            const end = new Date(
              start.getFullYear(),
              start.getMonth(),
              start.getDate(),
              start.getHours() + 1,
              start.getMinutes(),
              0,
            );
            return { title: pray.name, start, end, color: EVENT_COLOR, meta: { id: pray.id } };
          }),
        ),
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }

  protected open(event: CalendarEvent<{ id: string }>): void {
    void this.router.navigate(['/dashboard/updatePray', event.meta!.id]);
  }

  /** The calendar page's download has no data bound, so it saves an empty file (as before). */
  protected download(): void {
    downloadCsv(undefined, 'Prays.csv');
  }
}
