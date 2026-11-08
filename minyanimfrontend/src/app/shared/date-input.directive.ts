import { Directive, ElementRef, forwardRef, inject } from '@angular/core';
import { ControlValueAccessor, NG_VALUE_ACCESSOR } from '@angular/forms';

const pad = (n: number) => String(n).padStart(2, '0');

/**
 * Binds `<input type="date">` and `<input type="time">` to a `Date` model (local time).
 * Editing the date keeps the model's time of day and editing the time keeps its date, so a
 * date input and a time input can share one `Date`.
 */
@Directive({
  selector: 'input[type=date][ngModel],input[type=time][ngModel]',
  providers: [
    { provide: NG_VALUE_ACCESSOR, useExisting: forwardRef(() => DateInputDirective), multi: true },
  ],
  host: { '(input)': 'onInput($any($event.target).value)', '(blur)': 'onTouched()' },
})
export class DateInputDirective implements ControlValueAccessor {
  private readonly input = inject<ElementRef<HTMLInputElement>>(ElementRef).nativeElement;
  private value: Date | null = null;
  private onChange: (value: Date | null) => void = () => {};
  protected onTouched: () => void = () => {};

  private get isTime(): boolean {
    return this.input.type === 'time';
  }

  writeValue(value: unknown): void {
    this.value = value instanceof Date && !isNaN(value.getTime()) ? value : null;
    const v = this.value;
    this.input.value = !v
      ? ''
      : this.isTime
        ? `${pad(v.getHours())}:${pad(v.getMinutes())}`
        : `${v.getFullYear()}-${pad(v.getMonth() + 1)}-${pad(v.getDate())}`;
  }

  protected onInput(text: string): void {
    if (!text) {
      this.value = null;
    } else {
      const base = this.value
        ? new Date(this.value)
        : new Date(this.isTime ? 1970 : 0, 0, 1, 0, 0, 0, 0);
      if (this.isTime) {
        const [hours, minutes, seconds] = text.split(':').map(Number);
        base.setHours(hours, minutes, seconds ?? base.getSeconds());
      } else {
        const [year, month, day] = text.split('-').map(Number);
        base.setFullYear(year, month - 1, day);
      }
      this.value = base;
    }
    this.onChange(this.value);
  }

  registerOnChange(fn: (value: Date | null) => void): void {
    this.onChange = fn;
  }
  registerOnTouched(fn: () => void): void {
    this.onTouched = fn;
  }
  setDisabledState(disabled: boolean): void {
    this.input.disabled = disabled;
  }
}
