import { Component, OnInit, inject, input, signal } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Pray } from '../../../core/models';
import { AlertsList } from '../../../shared/alerts';
import { DateInputDirective } from '../../../shared/date-input.directive';

type EditablePray = Omit<Pray, 'date'> & { date: Date };

@Component({
  selector: 'app-pray-edit',
  imports: [FormsModule, RouterLink, AlertsList, DateInputDirective],
  templateUrl: './pray-edit.html',
})
export class PrayEdit implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  private readonly router = inject(Router);
  readonly id = input.required<string>();
  protected readonly pray = signal<EditablePray | null>(null);

  ngOnInit(): void {
    this.api.pray(this.id()).subscribe({
      next: (pray) => this.pray.set({ ...pray, date: new Date(pray.date) }),
      error: (e) => this.fail(e),
    });
  }

  protected update(form: NgForm, pray: EditablePray): void {
    this.api.updatePray(pray.id, pray).subscribe({
      next: (response) => {
        form.form.markAsPristine();
        this.alerts.add('success', 'Success! appointment edited');
        console.info(response);
      },
      error: (e) => this.fail(e),
    });
  }

  protected delete(pray: EditablePray): void {
    this.api.deletePray(pray.id).subscribe({
      next: () => {
        this.alerts.add('success', 'Pray deleted');
        void this.router.navigateByUrl('/dashboard/listPray');
      },
      error: (e) => this.fail(e),
    });
  }

  private fail(error: unknown): void {
    this.alerts.add('danger', SOMETHING_WENT_WRONG);
    console.info(error);
  }
}
