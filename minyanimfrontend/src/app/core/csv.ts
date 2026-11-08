// CSV export with the same output as the previous app's exporter (ng-csv): no header row,
// every property of every row in order, CRLF after each row, booleans as TRUE/FALSE, and
// strings quoted only when they contain a comma or a line break (quotes doubled).

function field(value: unknown): string {
  if (typeof value === 'string') {
    const escaped = value.replace(/"/g, '""');
    return /[,\n\r]/.test(escaped) ? `"${escaped}"` : escaped;
  }
  if (typeof value === 'boolean') return value ? 'TRUE' : 'FALSE';
  if (value === null || value === undefined) return '';
  return String(value);
}

export function toCsv(rows: readonly object[] | undefined): string {
  return (rows ?? []).map((row) => Object.values(row).map(field).join(',') + '\r\n').join('');
}

export function downloadCsv(rows: readonly object[] | undefined, filename: string): void {
  const url = URL.createObjectURL(new Blob([toCsv(rows)], { type: 'text/csv;charset=utf-8;' }));
  const link = Object.assign(document.createElement('a'), { href: url, download: filename });
  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(url);
}
