import { NgClass } from '@angular/common';
import { Component, inject, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Auth } from '../../../core/auth';
import { AlertsList } from '../../../shared/alerts';
import { DateInputDirective } from '../../../shared/date-input.directive';
import { FieldError } from '../../../shared/field-error';

interface PrayDraft {
  name: string;
  description: string;
  from: Date | null;
  to: Date | null;
  hour: Date | null;
}

const atTime = (day: Date, time: Date) =>
  new Date(day.getFullYear(), day.getMonth(), day.getDate(), time.getHours(), time.getMinutes(), 0);

/**
 * New appointment. A regular appointment is created once per day from "Date to start" to
 * "Date to end" at the chosen time; a special one is a single appointment with a description.
 */
@Component({
  selector: 'app-pray-new',
  imports: [FormsModule, NgClass, RouterLink, AlertsList, FieldError, DateInputDirective],
  templateUrl: './pray-new.html',
})
export class PrayNew {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);

  protected special = false;
  protected readonly loading = signal(false);
  protected pray: PrayDraft = this.defaults();
  /** Dates before this are "in the past". End of yesterday at first, start of today after a save. */
  private earliest: Date;

  constructor() {
    const today = new Date();
    this.earliest = new Date(
      today.getFullYear(),
      today.getMonth(),
      today.getDate() - 1,
      23,
      59,
      59,
    );
  }

  private defaults(): PrayDraft {
    const today = new Date();
    const tomorrow = new Date();
    tomorrow.setDate(today.getDate() + 1);
    const hour = new Date(
      today.getFullYear(),
      today.getMonth(),
      today.getDate(),
      today.getHours(),
      today.getMinutes(),
      0,
    );
    return { name: '', description: '', from: today, to: tomorrow, hour };
  }

  protected save(form: NgForm): void {
    const { from, to, hour } = this.pray;
    if (!from || !to || !hour) return;
    if (from < this.earliest || to < this.earliest) {
      this.alerts.add('warning', 'Sorry the dates selected can not be in the past');
      if (from <= this.earliest) this.pray.from = null;
      if (to <= this.earliest) this.pray.to = null;
      return;
    }

    const synagogueId = this.auth.payload().synagogue_id;
    const created = () => {
      form.form.markAsPristine();
      this.loading.set(false);
      this.alerts.add('success', 'Success! appointment added');
    };
    const failed = (error: unknown) => {
      this.loading.set(false);
      this.alerts.add('danger', SOMETHING_WENT_WRONG);
      console.info(error);
    };

    this.loading.set(true);
    if (!this.special) {
      for (const day = new Date(from); day <= to; day.setDate(day.getDate() + 1)) {
        this.api
          .createPray({
            synagogue_id: synagogueId,
            date: atTime(day, hour),
            name: this.pray.name,
            special: false,
          })
          .subscribe({ next: created, error: failed });
      }
    } else {
      this.api
        .createPray({
          synagogue_id: synagogueId,
          date: atTime(from, hour),
          name: this.pray.name,
          description: this.pray.description,
          special: true,
        })
        .subscribe({ next: created, error: failed });
    }

    this.special = false;
    const today = new Date();
    this.earliest = new Date(today.getFullYear(), today.getMonth(), today.getDate(), 0, 0, 0);
    this.pray = this.defaults();
    this.loading.set(false);
  }
}
