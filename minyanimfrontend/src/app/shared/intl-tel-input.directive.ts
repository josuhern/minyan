import { Directive, ElementRef, OnDestroy, OnInit, forwardRef, inject } from '@angular/core';
import {
  AbstractControl,
  ControlValueAccessor,
  NG_VALIDATORS,
  NG_VALUE_ACCESSOR,
  ValidationErrors,
  Validator,
} from '@angular/forms';
// The "WithUtils" build bundles the formatting/validation utilities, so they are ready at once.
import intlTelInput, { Iti } from 'intl-tel-input/intlTelInputWithUtils';

/**
 * International phone input (flag dropdown + formatting). The model holds the number in
 * E.164 form ("+12065550101"); a non-empty value must be a valid number for its country.
 */
@Directive({
  selector: 'input[appIntlTel]',
  providers: [
    {
      provide: NG_VALUE_ACCESSOR,
      useExisting: forwardRef(() => IntlTelInputDirective),
      multi: true,
    },
    { provide: NG_VALIDATORS, useExisting: forwardRef(() => IntlTelInputDirective), multi: true },
  ],
  host: {
    // Only the user's typing updates the model. The widget dispatches its own (untrusted)
    // input events when it sets a value, and those must not mark the field as edited.
    '(input)': '$event.isTrusted && emit()',
    '(blur)': 'onTouched()',
  },
})
export class IntlTelInputDirective implements ControlValueAccessor, Validator, OnInit, OnDestroy {
  private readonly input = inject<ElementRef<HTMLInputElement>>(ElementRef).nativeElement;
  private iti?: Iti;
  private pending: string | null = null;
  private onChange: (value: string) => void = () => {};
  protected onTouched: () => void = () => {};
  private onValidatorChange: () => void = () => {};

  ngOnInit(): void {
    // As before: the full international number ("+1 206 ...") is typed into the field and the
    // country is detected from its dial code (no separate dial-code box, no input filtering).
    this.iti = intlTelInput(this.input, {
      initialCountry: 'us',
      numberDisplayFormat: 'INTERNATIONAL',
      separateDialCode: false,
      strictMode: false,
    });
    if (this.pending !== null) this.iti.setNumber(this.pending);
    void this.iti.promise.then(() => this.onValidatorChange());
  }

  ngOnDestroy(): void {
    this.iti?.destroy();
  }

  writeValue(value: unknown): void {
    let number = value ? String(value) : '';
    if (number && !number.startsWith('+')) number = '+' + number;
    if (!this.iti) {
      this.pending = number;
      this.input.value = number;
    } else {
      this.iti.setNumber(number);
    }
  }

  protected emit(): void {
    let number = '';
    try {
      number = this.iti?.getNumber() ?? '';
    } catch {
      // Utilities not ready: fall back to what was typed.
    }
    this.onChange(number || this.input.value);
  }

  validate(control: AbstractControl): ValidationErrors | null {
    if (!control.value && this.input.value.length === 0) return null;
    return this.iti?.isValidNumber() ? null : { intlTel: true };
  }

  registerOnChange(fn: (value: string) => void): void {
    this.onChange = fn;
  }
  registerOnTouched(fn: () => void): void {
    this.onTouched = fn;
  }
  registerOnValidatorChange(fn: () => void): void {
    this.onValidatorChange = fn;
  }
  setDisabledState(disabled: boolean): void {
    this.iti?.setDisabled(disabled);
  }
}
