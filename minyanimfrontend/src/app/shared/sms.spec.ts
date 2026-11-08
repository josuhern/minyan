import { joinPhoneNumbers } from './sms';

describe('joinPhoneNumbers', () => {
  it('joins numbers with at least 10 characters', () => {
    expect(
      joinPhoneNumbers([{ phone: '+12065550101' }, { phone: '123' }, { phone: '+12065550102' }]),
    ).toBe('+12065550101,+12065550102');
  });

  it('keeps the leading comma when the first number is skipped (previous behavior)', () => {
    expect(joinPhoneNumbers([{ phone: '123' }, { phone: '+12065550102' }])).toBe(',+12065550102');
  });

  it('throws for a member without a phone, which the pages report as an error', () => {
    expect(() => joinPhoneNumbers([{ phone: null }])).toThrow();
  });
});
