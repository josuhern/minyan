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
