import { Component, input } from '@angular/core';
import { NgModel } from '@angular/forms';

/** Shows its message once the user has edited and left an invalid field. */
@Component({
  selector: 'app-field-error',
  template: `@if (control().dirty && control().touched && control().invalid) {
    <span><ng-content /></span>
  }`,
})
export class FieldError {
  readonly control = input.required<NgModel>();
}
