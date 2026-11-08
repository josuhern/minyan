import { Component, OnInit, inject } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { Alerts } from '../../core/alerts';
import { Api } from '../../core/api';
import { Auth } from '../../core/auth';
import { hasStatus } from '../../core/http-errors';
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
    if (this.auth.token() !== null) void this.router.navigateByUrl('/dashboard/minyan');
  }

  protected signIn(form: NgForm): void {
    this.api.authenticate(this.email, this.password).subscribe({
      next: ({ auth_token }) => {
        form.form.markAsPristine();
        this.auth.saveToken(auth_token);
        void this.router.navigateByUrl('/dashboard/minyan');
      },
      error: (error) => {
        if (hasStatus(error, 401, 500)) this.alerts.add('danger', 'Email or password are wrong');
      },
    });
  }
}
