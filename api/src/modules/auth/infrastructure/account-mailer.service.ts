import { Injectable, ServiceUnavailableException } from '@nestjs/common';

@Injectable()
export class AccountMailer {
  async sendCode(
    email: string,
    code: string,
    purpose: 'verify' | 'reset',
  ): Promise<void> {
    const subject =
      purpose === 'verify'
        ? 'Xác thực tài khoản Đi chợ thông minh'
        : 'Đặt lại mật khẩu Đi chợ thông minh';
    const text = `Mã của bạn: ${code}. Mã có hiệu lực trong 5 phút và chỉ dùng được một lần.`;
    return this.send(email, subject, text);
  }

  async send(email: string, subject: string, text: string): Promise<void> {
    const apiKey = process.env.MARKET_RESEND_API_KEY;
    const configuredFrom = process.env.MARKET_MAIL_FROM;
    const signal = AbortSignal.timeout(7000);
    try {
      if (apiKey && configuredFrom) {
        const response = await fetch('https://api.resend.com/emails', {
          method: 'POST',
          signal,
          headers: {
            'Content-Type': 'application/json',
            Authorization: `Bearer ${apiKey}`,
          },
          body: JSON.stringify({
            from: configuredFrom,
            to: [email],
            subject,
            text,
          }),
        });
        if (response.ok) return;
      } else if (
        process.env.APP_ENV === 'development' ||
        process.env.APP_ENV === 'test'
      ) {
        const endpoint =
          process.env.MARKET_MAILPIT_URL ?? 'http://127.0.0.1:8025';
        const response = await fetch(new URL('/api/v1/send', endpoint), {
          method: 'POST',
          signal,
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            From: { Email: 'smart-market@example.test' },
            To: [{ Email: email }],
            Subject: subject,
            Text: text,
          }),
        });
        if (response.ok) return;
      }
    } catch {
      // Delivery errors must not reveal the OTP or credentials.
    }
    throw new ServiceUnavailableException(
      'Dịch vụ email chưa sẵn sàng. Vui lòng thử lại.',
    );
  }
}
