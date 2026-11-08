// Bridge to the SMS helpers in public/scripts (they call the Cordova SMS plugin, so they
// only work inside the mobile app; in a browser they throw and the caller reports an error).

type SmsSender = (numbers: string, message: string) => boolean;

export function sendIosSms(numbers: string, message: string | null | undefined): boolean {
  const send = (window as unknown as { sendIOSSMS?: SmsSender }).sendIOSSMS;
  if (!send) throw new Error('SMS sending is only available in the mobile app');
  return send(numbers, message as string);
}

/** Comma-separated numbers of users whose phone has at least 10 characters. */
export function joinPhoneNumbers(users: readonly { phone: string | null }[]): string {
  let numbers = '';
  users.forEach((user, index) => {
    const phone = user.phone as string; // a user without a phone makes the send fail, as before
    if (phone.length >= 10) numbers = index === 0 ? phone : `${numbers},${phone}`;
  });
  return numbers;
}
