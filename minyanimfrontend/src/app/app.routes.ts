import { Routes, UrlMatchResult, UrlSegment } from '@angular/router';
import { navigationGuard } from './core/navigation.guard';
import { DashboardLayout } from './layout/dashboard-layout';
import { Home } from './pages/public/home';

/** Matches "/registerUser<synagogue id>" (the id follows the word with no slash). */
export function registerUserMatcher(segments: UrlSegment[]): UrlMatchResult | null {
  const prefix = 'registerUser';
  if (segments.length === 1 && segments[0].path.startsWith(prefix)) {
    return {
      consumed: segments,
      posParams: { id: new UrlSegment(segments[0].path.slice(prefix.length), {}) },
    };
  }
  return null;
}

export const routes: Routes = [
  {
    path: '',
    canActivateChild: [navigationGuard],
    children: [
      { path: '', pathMatch: 'full', component: Home },
      {
        // Opened from the link of the welcome email.
        path: 'login',
        data: { deepLink: true },
        loadComponent: () => import('./pages/public/login').then((m) => m.Login),
      },
      {
        path: 'registrar',
        loadComponent: () => import('./pages/public/register-choice').then((m) => m.RegisterChoice),
      },
      {
        path: 'findSynagogue',
        loadComponent: () => import('./pages/public/find-synagogue').then((m) => m.FindSynagogue),
      },
      {
        matcher: registerUserMatcher,
        loadComponent: () => import('./pages/public/register-user').then((m) => m.RegisterUser),
      },
      {
        path: 'addSynagogue',
        loadComponent: () => import('./pages/public/add-synagogue').then((m) => m.AddSynagogue),
      },
      {
        path: 'forgotPassword',
        loadComponent: () => import('./pages/public/forgot-password').then((m) => m.ForgotPassword),
      },
      {
        // Opened from the link of an invitation or a password email.
        path: 'setPassword',
        data: { deepLink: true },
        loadComponent: () => import('./pages/public/set-password').then((m) => m.SetPassword),
      },
      {
        path: 'dashboard',
        component: DashboardLayout,
        data: { requireLogin: true },
        children: [
          {
            path: 'main',
            loadComponent: () => import('./pages/dashboard/welcome').then((m) => m.Welcome),
          },
          {
            path: 'perfil',
            loadComponent: () => import('./pages/dashboard/profile').then((m) => m.Profile),
          },
          {
            path: 'minyan',
            loadComponent: () => import('./pages/dashboard/minyan').then((m) => m.MinyanPage),
          },
          {
            path: 'sendSms',
            loadComponent: () => import('./pages/dashboard/send-sms').then((m) => m.SendSms),
          },

          {
            path: 'usuariosLista',
            loadComponent: () =>
              import('./pages/dashboard/users/user-list').then((m) => m.UserList),
          },
          {
            path: 'usuariosAlta',
            loadComponent: () => import('./pages/dashboard/users/user-new').then((m) => m.UserNew),
          },
          {
            path: 'usuariosEditar/:id',
            loadComponent: () =>
              import('./pages/dashboard/users/user-edit').then((m) => m.UserEdit),
          },
          {
            path: 'usuariosVista/:id',
            loadComponent: () =>
              import('./pages/dashboard/users/user-view').then((m) => m.UserView),
          },

          {
            path: 'tipoUsuarioLista',
            loadComponent: () =>
              import('./pages/dashboard/user-types/user-type-list').then((m) => m.UserTypeList),
          },
          {
            path: 'tipoUsuarioAlta',
            loadComponent: () =>
              import('./pages/dashboard/user-types/user-type-new').then((m) => m.UserTypeNew),
          },
          {
            path: 'tipoUsuarioEditar/:id',
            loadComponent: () =>
              import('./pages/dashboard/user-types/user-type-edit').then((m) => m.UserTypeEdit),
          },
          {
            path: 'tipoUsuarioVista/:id',
            loadComponent: () =>
              import('./pages/dashboard/user-types/user-type-view').then((m) => m.UserTypeView),
          },

          {
            path: 'sucursalLista',
            loadComponent: () =>
              import('./pages/dashboard/synagogues/synagogue-list').then((m) => m.SynagogueList),
          },
          {
            path: 'sucursalAlta',
            loadComponent: () =>
              import('./pages/dashboard/synagogues/synagogue-new').then((m) => m.SynagogueNew),
          },
          {
            path: 'sucursalEditar/:id',
            loadComponent: () =>
              import('./pages/dashboard/synagogues/synagogue-edit').then((m) => m.SynagogueEdit),
          },
          {
            path: 'sucursalVista/:id',
            loadComponent: () =>
              import('./pages/dashboard/synagogues/synagogue-view').then((m) => m.SynagogueView),
          },
          {
            path: 'miSucursal',
            loadComponent: () =>
              import('./pages/dashboard/synagogues/my-synagogue').then((m) => m.MySynagogue),
          },

          {
            path: 'controlsPray',
            loadComponent: () =>
              import('./pages/dashboard/prays/pray-list').then((m) => m.PrayList),
          },
          {
            path: 'listPray',
            loadComponent: () =>
              import('./pages/dashboard/prays/pray-calendar').then((m) => m.PrayCalendar),
          },
          {
            path: 'addPray',
            loadComponent: () => import('./pages/dashboard/prays/pray-new').then((m) => m.PrayNew),
          },
          {
            path: 'updatePray/:id',
            loadComponent: () =>
              import('./pages/dashboard/prays/pray-edit').then((m) => m.PrayEdit),
          },
          {
            path: 'readPray/:id',
            loadComponent: () =>
              import('./pages/dashboard/prays/pray-view').then((m) => m.PrayView),
          },
        ],
      },
      { path: '**', redirectTo: '' },
    ],
  },
];
