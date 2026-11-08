import { DatePipe } from '@angular/common';
import { Component, OnInit, inject, input, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../../core/alerts';
import { Api } from '../../../core/api';
import { Pray } from '../../../core/models';
import { AlertsList } from '../../../shared/alerts';

@Component({
  selector: 'app-pray-view',
  imports: [DatePipe, RouterLink, AlertsList],
  template: `
    <div class="row">
      <div class="col-md-12">
        <div class="page-header text-center">
          <h2><i class="fa-solid fa-clock"></i> More {{ pray()?.name }}</h2>
        </div>
      </div>
      <div class="col-md-12">
        <app-alerts />
        <ul class="list-group">
          <li class="list-group-item"><strong>Name: </strong> {{ pray()?.name }}</li>
          @if (pray()?.special) {
            <li class="list-group-item">
              <strong>Description: </strong> {{ pray()?.description }}
            </li>
          }
          <li class="list-group-item">
            <strong>Date: </strong> {{ pray()?.date | date: 'EEEE, MMMM d, y' }}
          </li>
          <li class="list-group-item">
            <strong>Hour: </strong> {{ pray()?.date | date: 'HH:mma' }}
          </li>
          <li class="list-group-item"><strong>Special service: </strong> {{ pray()?.special }}</li>
        </ul>
      </div>
      <div class="col-md-12">
        <a routerLink="/dashboard/controlsPray" class="btn btn-danger"
          ><i class="fa-solid fa-arrow-left"></i> Back</a
        >
      </div>
    </div>
  `,
})
export class PrayView implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);
  readonly id = input.required<string>();
  protected readonly pray = signal<Pray | null>(null);

  ngOnInit(): void {
    this.api.pray(this.id()).subscribe({
      next: (pray) => this.pray.set(pray),
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }
}
