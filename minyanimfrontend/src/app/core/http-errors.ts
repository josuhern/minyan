import { HttpErrorResponse } from '@angular/common/http';

/**
 * The API rejects a duplicate email (and similar conflicts) with 422. Older backends answered
 * 400 or 500 for the same cases, so all three show the "already in use" style messages.
 */
export function isConflict(error: unknown): boolean {
  return error instanceof HttpErrorResponse && [400, 422, 500].includes(error.status);
}

export function hasStatus(error: unknown, ...statuses: number[]): boolean {
  return error instanceof HttpErrorResponse && statuses.includes(error.status);
}

/** The messages of one field in a 422 that carries a model's errors (`{ "password": [...] }`). */
export function fieldErrors(error: unknown, field: string): string[] {
  if (!hasStatus(error, 422)) return [];
  const body = (error as HttpErrorResponse).error as Record<string, unknown> | null;
  const messages = body?.[field];
  return Array.isArray(messages) ? messages.filter((m): m is string => typeof m === 'string') : [];
}

/** "The password is too short (minimum is 8 characters)." for a password the API refused. */
export function passwordProblem(error: unknown): string | null {
  const messages = fieldErrors(error, 'password');
  return messages.length ? `The password ${messages.join(' and ')}.` : null;
}

/** The `error` text of a refusal such as `{ "error": "This link is no longer valid" }`. */
export function errorText(error: unknown): unknown {
  return error instanceof HttpErrorResponse
    ? (error.error as { error?: unknown } | null)?.error
    : undefined;
}
