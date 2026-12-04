import { HttpClient, HttpContext, HttpContextToken } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';
import { environment } from '../../environments/environment';
import {
  Attendance,
  AttendanceStatus,
  Draft,
  Pray,
  Registration,
  Synagogue,
  Tokens,
  User,
  UserType,
} from './models';

/**
 * Marks a request that must go out without the session, e.g. registering: with an Admin's token,
 * POST /users would invite a member instead of registering the person at the keyboard.
 */
export const WITHOUT_SESSION = new HttpContextToken<boolean>(() => false);

/** Typed client for every Rails API endpoint the app uses. */
@Injectable({ providedIn: 'root' })
export class Api {
  private readonly http = inject(HttpClient);
  private readonly base = environment.apiUrl;

  private get<T>(path: string, params?: Record<string, string>): Observable<T> {
    return this.http.get<T>(this.base + path, { params });
  }
  private post<T>(path: string, body: unknown, context?: HttpContext): Observable<T> {
    return this.http.post<T>(this.base + path, body, { context });
  }
  private put<T>(path: string, body: unknown): Observable<T> {
    return this.http.put<T>(this.base + path, body);
  }
  private delete(path: string): Observable<unknown> {
    return this.http.delete(this.base + path);
  }

  // Sessions and passwords
  authenticate(email: string, password: string) {
    return this.post<Tokens>('/authenticate', { email, password });
  }
  /** New tokens for a refresh token; the one sent stops working. */
  refreshSession(refreshToken: string) {
    return this.post<Tokens>('/session/refresh', { refresh_token: refreshToken });
  }
  /** Ends the session of this browser only. */
  signOut() {
    return this.delete('/session');
  }
  /** Always succeeds, whether the email has an account or not. */
  forgotPassword(email: string) {
    return this.post<null>('/forgotPassword', { email });
  }
  /** Chooses a password with the token of a password link (invitation or reset). */
  setPassword(token: string, password: string) {
    return this.post<null>('/setPassword', { token, password });
  }
  /** Changes the signed-in member's own password; ends their other sessions. */
  updatePassword(currentPassword: string, newPassword: string) {
    return this.post<null>('/updatePassword', {
      current_password: currentPassword,
      new_password: newPassword,
    });
  }
  /** Mails a member an invitation (if invited) or a password link. */
  sendPasswordLink(userId: string) {
    return this.post<null>(`/users/${userId}/password_link`, {});
  }

  // Registration (public)
  defaultUserType() {
    return this.get<UserType | null>('/defaultUserType');
  }
  /** Registers a member (always a User) with the password they chose, and signs them in. */
  register(user: Registration) {
    return this.post<Tokens>('/users', { user }, new HttpContext().set(WITHOUT_SESSION, true));
  }
  /** Creates a synagogue together with its administrator account, and signs the administrator in. */
  registerSynagogue(synagogue: Draft<Synagogue>, user: Registration) {
    return this.post<{ synagogue: Synagogue } & Tokens>('/registerSynagogue', { synagogue, user });
  }

  // Synagogues
  synagogues() {
    return this.get<Synagogue[]>('/synagogues');
  }
  synagogue(id: string) {
    return this.get<Synagogue>(`/synagogues/${id}`);
  }
  createSynagogue(synagogue: Draft<Synagogue>) {
    return this.post<Synagogue>('/synagogues', { synagogue });
  }
  updateSynagogue(synagogue: Synagogue) {
    return this.put<Synagogue>(`/synagogues/${synagogue.id}`, synagogue);
  }
  deleteSynagogue(id: string) {
    return this.delete(`/synagogues/${id}`);
  }

  // Users
  user(id: string) {
    return this.get<User | null>(`/users/${id}`);
  }
  /** An Admin or Root adds a member, who receives an invitation to choose a password. */
  inviteUser(user: Draft<User>) {
    return this.post<null>('/users', { user });
  }
  /** Sends the whole object back, as the forms edit the object returned by `user()`. */
  updateUser(user: User) {
    return this.put<User>(`/users/${user.id}`, user);
  }
  deleteUser(id: string) {
    return this.delete(`/users/${id}`);
  }
  /** Users the signed-in user manages: everyone for Root, the own synagogue for Admins. */
  usersByUser() {
    return this.get<User[]>('/usersByUser');
  }
  /** Active members of the signed-in user's synagogue. */
  activeUsers() {
    return this.get<User[]>('/activeUsers');
  }

  // User types
  userTypes() {
    return this.get<UserType[]>('/user_types');
  }
  userType(id: string) {
    return this.get<UserType>(`/user_types/${id}`);
  }
  createUserType(userType: Draft<UserType>) {
    return this.post<UserType>('/user_types', { user_type: userType });
  }
  updateUserType(userType: UserType) {
    return this.put<UserType>(`/user_types/${userType.id}`, userType);
  }
  deleteUserType(id: string) {
    return this.delete(`/user_types/${id}`);
  }

  // Prays (scheduled services)
  pray(id: string) {
    return this.get<Pray>(`/prays/${id}`);
  }
  createPray(pray: Omit<Draft<Pray>, 'date'> & { date: Date }) {
    return this.post<Pray>('/prays', { pray });
  }
  updatePray(id: string, pray: Omit<Pray, 'date'> & { date: Date }) {
    return this.put<Pray>(`/prays/${id}`, pray);
  }
  deletePray(id: string) {
    return this.delete(`/prays/${id}`);
  }
  praysBySynagogue(synagogueId: string) {
    return this.get<Pray[]>('/praysBySynagogue', { synagogue_id: synagogueId });
  }
  /** Today's prays, where "today" is in the browser's time zone. */
  todayPrays(synagogueId: string) {
    return this.get<Pray[]>('/todayPrays', {
      synagogue_id: synagogueId,
      timezome: Intl.DateTimeFormat().resolvedOptions().timeZone,
    });
  }

  // Attendance
  saveAttendance(minyanim: { user_id: string; pray_id: string; status: AttendanceStatus }) {
    return this.post<Attendance>('/minyanims', { minyanim });
  }
  attendance(prayId: string) {
    return this.get<Attendance[]>('/getAttendance', { pray_id: prayId });
  }
}
