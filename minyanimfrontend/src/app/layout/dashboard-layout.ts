import { Component, OnInit, inject } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { NavigationEnd, Router, RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { filter } from 'rxjs';
import { Auth } from '../core/auth';
import { DashboardState } from './dashboard-state';

@Component({
  selector: 'app-dashboard-layout',
  imports: [RouterOutlet, RouterLink, RouterLinkActive],
  providers: [DashboardState],
  templateUrl: './dashboard-layout.html',
})
export class DashboardLayout implements OnInit {
  protected readonly state = inject(DashboardState);
  private readonly auth = inject(Auth);
  private readonly router = inject(Router);

  constructor() {
    this.router.events
      .pipe(
        filter((event) => event instanceof NavigationEnd),
        takeUntilDestroyed(),
      )
      .subscribe(() => this.closeNav());
  }

  ngOnInit(): void {
    this.state.load();
  }

  protected openNav(): void {
    this.state.navOpen.set(true);
  }

  protected closeNav(): void {
    this.state.navOpen.set(false);
  }

  protected logout(): void {
    this.state.menu.set([]);
    this.auth.clearToken();
    void this.router.navigateByUrl('/');
  }
}
