import { Injectable, inject, signal } from '@angular/core';
import { Api } from '../core/api';
import { Auth } from '../core/auth';

export interface Permissions {
  write: boolean;
  read: boolean;
  edit: boolean;
  delete: boolean;
}

export interface MenuItem {
  name: string;
  icon: string;
  url: string;
  /** "reminder" items only show on phone-sized screens. */
  class?: string;
}

const MINYAN: MenuItem = { name: 'Minyan', icon: 'fa-solid fa-torah', url: '/dashboard/minyan' };
const GET_IN_TOUCH: MenuItem = {
  name: 'Get in touch',
  icon: 'fa-solid fa-comment-dots',
  url: '/dashboard/sendSms',
  class: 'reminder',
};
const SCHEDULE: MenuItem = {
  name: 'Schedule',
  icon: 'fa-solid fa-clock',
  url: '/dashboard/controlsPray',
};
const USERS: MenuItem = {
  name: 'Users',
  icon: 'fa-solid fa-users',
  url: '/dashboard/usuariosLista',
};
const FULL_ACCESS: Permissions = { write: true, read: true, edit: true, delete: true };

/** Menu and permissions per user type name. */
const ROLES: Record<string, { permissions: Permissions; menu: MenuItem[] }> = {
  Root: {
    permissions: FULL_ACCESS,
    menu: [
      MINYAN,
      { name: 'Profile', icon: 'fa-regular fa-circle-user', url: '/dashboard/perfil' },
      { name: 'Synagogues', icon: 'fa-solid fa-synagogue', url: '/dashboard/sucursalLista' },
      USERS,
      { name: 'User Types', icon: 'fa-solid fa-cubes', url: '/dashboard/tipoUsuarioLista' },
      SCHEDULE,
      GET_IN_TOUCH,
    ],
  },
  Admin: {
    permissions: FULL_ACCESS,
    menu: [
      MINYAN,
      { name: 'Profile', icon: 'fa-solid fa-user', url: '/dashboard/perfil' },
      USERS,
      { name: 'Synagogue', icon: 'fa-solid fa-synagogue', url: '/dashboard/miSucursal' },
      SCHEDULE,
      GET_IN_TOUCH,
    ],
  },
  User: {
    permissions: { write: true, read: true, edit: false, delete: false },
    menu: [
      MINYAN,
      { name: 'Profile', icon: 'fa-solid fa-user', url: '/dashboard/perfil' },
      GET_IN_TOUCH,
    ],
  },
};

/**
 * State shared by the dashboard and every page inside it. Provided by the dashboard layout,
 * so it starts fresh each time the dashboard is entered.
 */
@Injectable()
export class DashboardState {
  private readonly api = inject(Api);
  private readonly auth = inject(Auth);

  /** The signed-in user's type name ("Root", "Admin", "User"). */
  readonly allow = signal<string | undefined>(undefined);
  readonly permissions = signal<Permissions | undefined>(undefined);
  readonly menu = signal<MenuItem[]>([]);
  /** Toggled on the profile page; show delete buttons / CSV downloads on list pages. */
  readonly deleteEnable = signal(false);
  readonly downloadEnable = signal(false);
  readonly navOpen = signal(false);

  load(): void {
    this.api.userType(this.auth.payload().user_type_id).subscribe((type) => {
      this.allow.set(type.name);
      const role = ROLES[type.name];
      if (role) this.permissions.set(role.permissions);
      this.menu.set(role?.menu ?? []);
    });
  }

  canDelete(): boolean {
    return !!this.permissions()?.delete && this.deleteEnable();
  }

  canDownload(): boolean {
    return !!this.permissions()?.delete && this.downloadEnable();
  }
}
