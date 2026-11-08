import { Component, input, output } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Draft, Synagogue } from '../../../core/models';
import { AlertsList } from '../../../shared/alerts';
import { FieldError } from '../../../shared/field-error';
import { IntlTelInputDirective } from '../../../shared/intl-tel-input.directive';

/** Synagogue fields shared by the new, edit and "my synagogue" pages. */
@Component({
  selector: 'app-synagogue-form',
  imports: [FormsModule, AlertsList, FieldError, IntlTelInputDirective],
  template: `
    <form class="form-style" #siteForm="ngForm" (ngSubmit)="siteForm.valid && save.emit(siteForm)">
      <app-alerts />
      <div class="col-md-12">
        <div class="form-group" [class.required]="markRequired()">
          <label for="name">Name</label>
          <input
            type="text"
            [(ngModel)]="site().name"
            #name="ngModel"
            id="name"
            name="name"
            placeholder="Name"
            class="form-control"
            required
          />
          <app-field-error [control]="name">Please, write a name.</app-field-error>
        </div>
      </div>
      <div class="col-md-12">
        <div class="form-group" [class.required]="markRequired()">
          <label for="address">Address</label>
          <input
            type="text"
            [(ngModel)]="site().address"
            #address="ngModel"
            placeholder="Address"
            class="form-control"
            id="address"
            name="address"
            required
          />
          <app-field-error [control]="address">Please, write an address.</app-field-error>
        </div>
      </div>
      <div class="col-md-12">
        <div class="form-group" [class.required]="markRequired()">
          <label for="phone">Phone</label>
          <input
            type="text"
            appIntlTel
            [(ngModel)]="site().phone"
            #phone="ngModel"
            placeholder="Phone"
            class="form-control"
            id="phone"
            name="phone"
            required
          />
          <app-field-error [control]="phone">Please, write a phone number.</app-field-error>
        </div>
      </div>
      @if (withMessage()) {
        <div class="col-md-12">
          <div class="form-group required">
            <label for="message">SMS Reminder</label>
            <input
              type="text"
              [(ngModel)]="site().message"
              #message="ngModel"
              placeholder="SMS Reminder"
              class="form-control"
              id="message"
              name="message"
              required
            />
            <app-field-error [control]="message"
              >Please, write a default SMS reminder to send.</app-field-error
            >
          </div>
        </div>
      }
      <div class="text-center">
        @if (siteForm.valid || loading()) {
          <button class="btn btn-oscuro" [disabled]="loading()">
            @if (loading()) {
              <i class="fa-solid fa-circle-notch fa-spin"></i>
            }
            Save
          </button>
        }
      </div>
    </form>
  `,
})
export class SynagogueForm {
  readonly site = input.required<Draft<Synagogue>>();
  readonly loading = input(false);
  /** The admin's own-synagogue page has no reminder field and no required markers. */
  readonly withMessage = input(true);
  readonly markRequired = input(true);
  readonly save = output<NgForm>();
}
