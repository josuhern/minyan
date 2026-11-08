import { Injectable, signal } from '@angular/core';

export type AlertType = 'success' | 'info' | 'warning' | 'danger';

export interface Alert {
  type: AlertType;
  msg: string;
}

/**
 * App-wide alert messages. They persist across navigation (a page can add one and then
 * navigate), every page renders the same list, and each timeout removes the oldest alert.
 */
@Injectable({ providedIn: 'root' })
export class Alerts {
  readonly list = signal<Alert[]>([]);

  add(type: AlertType, msg: string, timeout = 4000): void {
    window.scrollTo({ top: 0, behavior: 'smooth' });
    this.list.update((alerts) => [...alerts, { type, msg }]);
    if (timeout) setTimeout(() => this.close(0), timeout);
  }

  close(index: number): void {
    this.list.update((alerts) => alerts.filter((_, i) => i !== index));
  }
}

/** Generic failure message used throughout the app (wording kept as users know it). */
export const SOMETHING_WENT_WRONG = 'Sorry, Something went wrog';
