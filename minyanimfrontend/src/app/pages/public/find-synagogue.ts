import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Alerts, SOMETHING_WENT_WRONG } from '../../core/alerts';
import { Api } from '../../core/api';
import { matchesAnyField } from '../../core/filtering';
import { Synagogue } from '../../core/models';

@Component({
  selector: 'app-find-synagogue',
  imports: [FormsModule, RouterLink],
  templateUrl: './find-synagogue.html',
})
export class FindSynagogue implements OnInit {
  private readonly api = inject(Api);
  private readonly alerts = inject(Alerts);

  protected readonly sites = signal<Synagogue[]>([]);
  protected readonly searchText = signal('');
  /** Matches are laid out round-robin in three columns. */
  protected readonly columns = computed(() => {
    const matches = this.sites().filter((site) => matchesAnyField(site, this.searchText()));
    return [0, 1, 2].map((column) => matches.filter((_, index) => index % 3 === column));
  });

  ngOnInit(): void {
    this.api.synagogues().subscribe({
      next: (sites) => this.sites.set(sites),
      error: (error) => {
        this.alerts.add('danger', SOMETHING_WENT_WRONG);
        console.info(error);
      },
    });
  }
}
