import { toCsv } from './csv';

describe('toCsv', () => {
  it('writes every value of every row, without a header, CRLF after each row', () => {
    expect(
      toCsv([
        { name: 'Root', active: true },
        { name: 'User', active: false },
      ]),
    ).toBe('Root,TRUE\r\nUser,FALSE\r\n');
  });

  it('quotes only strings containing a comma or line break and doubles quotes', () => {
    expect(
      toCsv([{ a: 'Mercer Island, WA', b: 'say "hi"', c: 'line\nbreak', d: 3, e: null }]),
    ).toBe('"Mercer Island, WA",say ""hi"","line\nbreak",3,\r\n');
  });

  it('writes an empty file when there is no data', () => {
    expect(toCsv(undefined)).toBe('');
  });
});
