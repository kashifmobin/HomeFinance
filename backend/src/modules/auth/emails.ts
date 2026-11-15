import type { MailMessage } from '../../utils/mailer.js';

// Emails are bilingual (English then Urdu) because the language isn't known before sign-in.
// Server-side copy, not app UI, so it lives here rather than in the app's .arb files.

export function otpEmail(to: string, code: string): MailMessage {
  return {
    to,
    subject: `Your Home Ledger sign-in code: ${code}`,
    text: [
      `Your Home Ledger sign-in code is ${code}. It expires in 5 minutes.`,
      `If you didn't ask for this, you can ignore this email.`,
      ``,
      `آپ کا ہوم لیجر سائن اِن کوڈ ${code} ہے۔ یہ 5 منٹ میں ختم ہو جائے گا۔`,
      `اگر آپ نے یہ کوڈ نہیں مانگا تو اس ای میل کو نظر انداز کر دیں۔`,
    ].join('\n'),
  };
}

export function accountLockedEmail(to: string): MailMessage {
  return {
    to,
    subject: 'Home Ledger: sign-in paused after failed attempts',
    text: [
      `Someone entered wrong sign-in codes for your Home Ledger account several times.`,
      `Sign-in is paused for 15 minutes. If this wasn't you, no action is needed; your data is safe.`,
      ``,
      `آپ کے ہوم لیجر اکاؤنٹ کے لیے کئی بار غلط سائن اِن کوڈ درج کیا گیا۔`,
      `سائن اِن 15 منٹ کے لیے روک دیا گیا ہے۔ اگر یہ آپ نہیں تھے تو کچھ کرنے کی ضرورت نہیں؛ آپ کا ڈیٹا محفوظ ہے۔`,
    ].join('\n'),
  };
}
