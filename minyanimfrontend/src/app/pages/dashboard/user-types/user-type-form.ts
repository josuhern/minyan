import { Component, input, output } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Draft, UserType } from '../../../core/models';
import { AlertsList } from '../../../shared/alerts';
import { FieldError } from '../../../shared/field-error';

/** Name form shared by the new and edit user type pages. */
@Component({
  selector: 'app-user-type-form',
  imports: [FormsModule, RouterLink, AlertsList, FieldError],
  template: `
    <div class="row">
      <div class="col-md-12">
        <div class="page-header text-center">
          <h2><i class="fa-solid fa-cubes"></i> {{ title() }}</h2>
        </div>
      </div>
      <div class="col-md-12">
        <form
          class="form-style"
          #userTypeForm="ngForm"
          (ngSubmit)="userTypeForm.valid && save.emit(userTypeForm)"
        >
          <app-alerts />
          <div class="col-md-12">
            <div class="form-group">
              <input
                type="text"
                [(ngModel)]="userType().name"
                #name="ngModel"
                placeholder="Name"
                class="form-control"
                id="name"
                name="name"
                required
              />
              <app-field-error [control]="name">Please, Write a name.</app-field-error>
            </div>
          </div>
          <div class="text-center">
            @if (userTypeForm.valid || loading()) {
              <button class="btn btn-oscuro" [disabled]="loading()">
                @if (loading()) {
                  <i class="fa-solid fa-circle-notch fa-spin"></i>
                }
                Save
              </button>
            }
          </div>
        </form>
      </div>
      <div class="col-md-12">
        <a routerLink="/dashboard/tipoUsuarioLista" class="btn btn-danger"
          ><i class="fa-solid fa-arrow-left"></i> Back</a
        >
      </div>
    </div>
  `,
})
export class UserTypeForm {
  readonly title = input.required<string>();
  readonly userType = input.required<Draft<UserType>>();
  readonly loading = input(false);
  readonly save = output<NgForm>();
}
