// JSON shapes returned by the Rails API.

export interface UserType {
  id: string;
  name: string;
  created_at?: string;
  updated_at?: string;
}

export interface Synagogue {
  id: string;
  name: string;
  address: string | null;
  phone: string | null;
  /** Default SMS reminder text. */
  message: string | null;
  created_at?: string;
  updated_at?: string;
}

export interface User {
  id: string;
  name: string;
  lastname: string;
  email: string;
  phone: string | null;
  address: string | null;
  active: boolean;
  /** True until the member chooses a password (an invitation not yet used). */
  invited: boolean;
  user_type_id: string;
  synagogue_id: string;
  created_at?: string;
  updated_at?: string;
  // Joined columns on list/show endpoints.
  user_type_name?: string;
  synagogue_name?: string;
  synagogue_message?: string | null;
}

/** A scheduled prayer service ("appointment"). */
export interface Pray {
  id: string;
  synagogue_id: string;
  name: string;
  description: string | null;
  special: boolean;
  /** ISO 8601 timestamp. */
  date: string;
  synagogue_name?: string;
  created_at?: string;
  updated_at?: string;
}

/** Attendance answer: 1 = will be there, 2 = available if needed, 3 = not available. */
export type AttendanceStatus = 1 | 2 | 3;

export interface Attendance {
  id: string;
  user_id: string;
  pray_id: string;
  status: AttendanceStatus;
  user_name: string;
  user_lastname: string;
}

export interface TokenPayload {
  user_id: string;
  user_type_id: string;
  synagogue_id: string;
  session_id: string;
  exp?: number;
}

/** What every route that signs somebody in answers. */
export interface Tokens {
  /** Access token, sent as "Authorization: Bearer <auth_token>". */
  auth_token: string;
  /** Exchanged for new tokens at POST /session/refresh; replaced on every use. */
  refresh_token: string;
  /** Seconds the access token lasts. */
  expires_in: number;
}

/** A member who registers chooses their password. */
export type Registration = Draft<User> & { password: string };

/** Fields shared by the create forms (ids are filled in from the token or a lookup). */
export type Draft<T> = { -readonly [K in keyof T]?: T[K] };
