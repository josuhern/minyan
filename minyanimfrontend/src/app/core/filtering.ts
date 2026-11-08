// Text matching with the semantics of the previous app's list filters:
// case-insensitive substring match on the string form of the value. `undefined`, `null`
// and nested objects never match a non-empty filter.

export function matchesValue(actual: unknown, expected: string): boolean {
  if (actual === undefined || actual === null || typeof actual === 'object') return false;
  return String(actual).toLowerCase().includes(expected.toLowerCase());
}

/** True when any property of `item` (recursively) matches `text`; an empty text matches all. */
export function matchesAnyField(item: unknown, text: string | undefined): boolean {
  if (!text) return true;
  if (item !== null && typeof item === 'object') {
    return Object.entries(item).some(
      ([key, value]) => !key.startsWith('$') && matchesAnyField(value, text),
    );
  }
  return matchesValue(item, text);
}
