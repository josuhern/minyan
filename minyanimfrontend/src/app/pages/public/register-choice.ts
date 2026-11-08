import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';

@Component({
  selector: 'app-register-choice',
  imports: [RouterLink],
  template: `
    <div class="container">
      <div class="row">
        <div class="col-md-12">
          <div class="page-header">
            <h1 class="text-center"><i class="fa-solid fa-synagogue"></i> <br />Welcome!</h1>
          </div>
        </div>
        <div class="col-md-4 offset-md-1 register">
          <p>If your Synagogue is already using Minyanim. you can add yourself as user</p>
          <a routerLink="/findSynagogue" class="btn btn-block btn-claro">
            <i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i> Find my Synagogue</a
          >
        </div>
        <div class="col-md-4 offset-md-2 register marginbottom">
          <p>Your Synagogue wants to use this app, create an account it is Free!</p>
          <a routerLink="/addSynagogue" class="btn btn-block btn-claro">
            <i class="fa-solid fa-plus" aria-hidden="true"></i> Register Synagogue</a
          >
        </div>
        <div class="col-md-12">
          <a routerLink="/login" class="btn btn-danger"
            ><i class="fa-solid fa-arrow-left"></i> Back</a
          >
        </div>
      </div>
    </div>
  `,
})
export class RegisterChoice {}
