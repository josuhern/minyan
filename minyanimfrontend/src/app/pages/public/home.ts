import { Component, signal } from '@angular/core';
import { AlertsList } from '../../shared/alerts';

@Component({
  selector: 'app-home',
  imports: [AlertsList],
  templateUrl: './home.html',
})
export class Home {
  protected readonly collapsed = signal(true);
}
