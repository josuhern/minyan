# Screen map

The screens of the web app today, from `minyanimfrontend/src/app/app.routes.ts` and the menu of each role in `minyanimfrontend/src/app/layout/dashboard-state.ts`. It is the list the native apps are measured against. Update it in the pull request that adds, removes, or changes a screen.

Paths follow `#/`. A first page load starts at the home page, except on `setPassword` and `login`, which links from emails open.

## Public

| Screen | Path | What it is for |
|---|---|---|
| Home | `/` | What the product is, links to the stores, sign in. |
| Sign in | `login` | Email and password. |
| Register | `registrar` | Choose between joining a synagogue and registering one. |
| Find my synagogue | `findSynagogue` | The public list of synagogues. |
| Join a synagogue | `registerUser<synagogue id>` | The new member's details. |
| Register a synagogue | `addSynagogue` | The synagogue's details and its administrator's. |
| Forgot password | `forgotPassword` | Email to send a password link to. |
| Choose your password | `setPassword?token=<token>` | Opened from an invitation or a password link: the new password, twice. |

## Signed in

Every path below follows `dashboard/`. The menu decides what each role sees; the API decides what each role may do.

| Screen | Path | User | Admin | Root |
|---|---|---|---|---|
| Minyan: today's services, answers, reminder | `minyan` | menu | menu | menu |
| Profile: own details, password (with the current one), list settings | `perfil` | menu | menu | menu |
| Get in touch: choose members, write a message | `sendSms` | menu | menu | menu |
| Welcome | `main` | | | |
| Schedule: list of services | `controlsPray` | | menu | menu |
| Schedule: calendar | `listPray` | | from Schedule | from Schedule |
| Add a service | `addPray` | | from Schedule | from Schedule |
| Edit a service | `updatePray/:id` | | from Schedule | from Schedule |
| View a service | `readPray/:id` | | from Schedule | from Schedule |
| Users: list | `usuariosLista` | | menu | menu |
| Add (sends an invitation), edit (sends a password link), view a user | `usuariosAlta`, `usuariosEditar/:id`, `usuariosVista/:id` | | from Users | from Users |
| My synagogue: edit its details | `miSucursal` | | menu | |
| Synagogues: list | `sucursalLista` | | | menu |
| Add, edit, view a synagogue | `sucursalAlta`, `sucursalEditar/:id`, `sucursalVista/:id` | | | from Synagogues |
| User types: list | `tipoUsuarioLista` | | | menu |
| Add, edit, view a user type | `tipoUsuarioAlta`, `tipoUsuarioEditar/:id`, `tipoUsuarioVista/:id` | | | from User Types |

Notes:

- "Get in touch" appears in the menu only on phone-sized screens.
- Welcome has a route and is in no menu; signing in opens Minyan.
- The route guard checks only that a session exists. A role that opens a path outside its menu sees the page, and the API refuses what it may not do.
