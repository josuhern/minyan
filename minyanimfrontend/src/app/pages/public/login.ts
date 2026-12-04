import { Component, OnInit, inject } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { Alerts } from '../../core/alerts';
import { Api } from '../../core/api';
import { Auth } from '../../core/auth';
import { errorText, hasStatus } from '../../core/http-errors';
import { AlertsList } from '../../shared/alerts';
import { FieldError } from '../../shared/field-error';

@Component({
  selector: 'app-login',
  imports: [FormsModule, RouterLink, AlertsList, FieldError],
  templateUrl: './login.html',
})
export class Login implements OnInit {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);
  private readonly alerts = inject(Alerts);
  private readonly router = inject(Router);

  protected email = '';
  protected password = '';

  ngOnInit(): void {
    if (this.auth.isLoggedIn()) void this.router.navigateByUrl('/dashboard/minyan');
  }

  protected signIn(form: NgForm): void {
    this.api.authenticate(this.email, this.password).subscribe({
      next: (tokens) => {
        form.form.markAsPristine();
        this.auth.saveTokens(tokens);
        void this.router.navigateByUrl('/dashboard/minyan');
      },
      error: (error) => {
        const reason = (errorText(error) as { user_authentication?: string } | undefined)
          ?.user_authentication;
        if (reason === 'password renewal required') {
          this.alerts.add(
            'warning',
            'Your password must be renewed. We sent a link to your email.',
            10000,
          );
        } else if (hasStatus(error, 429)) {
          this.alerts.add('danger', 'Too many attempts. Wait a few minutes.');
        } else if (hasStatus(error, 401, 500)) {
          this.alerts.add('danger', 'Email or password are wrong');
        }
      },
    });
  }
}
