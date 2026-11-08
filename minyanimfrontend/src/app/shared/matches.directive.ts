import { Directive, forwardRef, input } from '@angular/core';
import { AbstractControl, NG_VALIDATORS, ValidationErrors, Validator } from '@angular/forms';

/** Valid only when the value equals `appMatches` (used for "repeat password"). */
@Directive({
  selector: '[appMatches][ngModel]',
  providers: [
    { provide: NG_VALIDATORS, useExisting: forwardRef(() => MatchesDirective), multi: true },
  ],
})
export class MatchesDirective implements Validator {
  readonly appMatches = input<string | null | undefined>();

  validate(control: AbstractControl): ValidationErrors | null {
    return !control.value || control.value === this.appMatches() ? null : { matches: true };
  }
}
