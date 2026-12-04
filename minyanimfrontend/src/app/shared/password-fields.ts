import { Component, input, model, signal } from '@angular/core';
import { ControlContainer, FormsModule, NgForm } from '@angular/forms';
import { FieldError } from './field-error';
import { MatchesDirective } from './matches.directive';

/**
 * "Password" and "Repeat password" for a form where a member chooses a password. The two fields
 * join the enclosing form, which stays invalid until the password has 8 characters and both match.
 */
@Component({
  selector: 'app-password-fields',
  imports: [FormsModule, FieldError, MatchesDirective],
  viewProviders: [{ provide: ControlContainer, useExisting: NgForm }],
  host: { style: 'display: contents' },
  template: `
    <div [class]="columnClass()">
      <div class="form-group required">
        <label for="password">{{ label() }}</label>
        <input
          type="password"
          [(ngModel)]="password"
          id="password"
          name="password"
          [placeholder]="label()"
          class="form-control"
          autocomplete="new-password"
          minlength="8"
          required
        />
        <small class="form-text text-muted">At least 8 characters.</small>
      </div>
    </div>
    <div [class]="columnClass()">
      <div class="form-group required">
        <label for="password_confirmation">Repeat password</label>
        <input
          type="password"
          [(ngModel)]="repeat"
          #confirmation="ngModel"
          [appMatches]="password()"
          id="password_confirmation"
          name="password_confirmation"
          placeholder="Repeat password"
          class="form-control"
          autocomplete="new-password"
          minlength="8"
          required
        />
        <app-field-error [control]="confirmation">Passwords don't match.</app-field-error>
      </div>
    </div>
  `,
})
export class PasswordFields {
  readonly password = model('');
  readonly label = input('Password');
  /** Bootstrap column class of each field, e.g. "col-md-6" inside a form row. */
  readonly columnClass = input('');
  protected readonly repeat = signal('');
}
