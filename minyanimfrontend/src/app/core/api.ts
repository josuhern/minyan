import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';
import { environment } from '../../environments/environment';
import { Attendance, AttendanceStatus, Draft, Pray, Synagogue, User, UserType } from './models';

/** Typed client for every Rails API endpoint the app uses. */
@Injectable({ providedIn: 'root' })
export class Api {
  private readonly http = inject(HttpClient);
  private readonly base = environment.apiUrl;

  private get<T>(path: string, params?: Record<string, string>): Observable<T> {
    return this.http.get<T>(this.base + path, { params });
  }
  private post<T>(path: string, body: unknown): Observable<T> {
    return this.http.post<T>(this.base + path, body);
  }
  private put<T>(path: string, body: unknown): Observable<T> {
    return this.http.put<T>(this.base + path, body);
  }
  private delete(path: string): Observable<unknown> {
    return this.http.delete(this.base + path);
  }

  // Authentication and registration (public)
  authenticate(email: string, password: string) {
    return this.post<{ auth_token: string }>('/authenticate', { email, password });
  }
  forgotPassword(email: string) {
    return this.post<null>('/forgotPassword', { email });
  }
  checkEmail(email: string) {
    return this.get<{ exist: boolean }>('/checkEmail', { email });
  }
  defaultUserType() {
    return this.get<UserType | null>('/defaultUserType');
  }
  /** Creates a synagogue together with its administrator account. */
  registerSynagogue(synagogue: Draft<Synagogue>, user: Draft<User>) {
    return this.post<Synagogue>('/registerSynagogue', { synagogue, user });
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
  createUser(user: Draft<User>) {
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
  updatePassword(id: string, newpassword: string) {
    return this.post<User>('/updatePassword', { id, newpassword });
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
