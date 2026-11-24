import {
  BadRequestException,
  HttpException,
  Inject,
  Injectable,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createHmac, randomInt, timingSafeEqual } from 'node:crypto';
import { DataSource, EntityManager } from 'typeorm';
import { AccountMailer } from '../../infrastructure/account-mailer.service';
import {
  PASSWORD_HASHER,
  type PasswordHasher,
} from '../ports/password-hasher.port';

type Purpose = 'verify' | 'reset';
type Account = { id: string; status: string; passwordHash: string | null };
type Challenge = {
  digest: string;
  attempts: number;
  expires_at: Date;
  created_at: Date;
};

@Injectable()
export class AccountSecurityService {
  constructor(
    private readonly database: DataSource,
    private readonly config: ConfigService,
    private readonly mail: AccountMailer,
    @Inject(PASSWORD_HASHER) private readonly hasher: PasswordHasher,
  ) {}

  private digest(id: string, purpose: Purpose, code: string): string {
    return createHmac(
      'sha256',
      this.config.getOrThrow<string>('jwt.accessSecret'),
    )
      .update(`${id}:${purpose}:${code}`)
      .digest('hex');
  }

  private async account(
    manager: EntityManager,
    email: string,
  ): Promise<Account | undefined> {
    const results = await manager.query<Account[]>(
      `
      SELECT id, status, password_hash AS "passwordHash"
      FROM users WHERE email = $1 AND deleted_at IS NULL FOR UPDATE
    `,
      [email.trim().toLowerCase()],
    );
    return results[0];
  }

  async send(email: string, purpose: Purpose): Promise<void> {
    const code = randomInt(0, 1_000_000).toString().padStart(6, '0');
    const pending = await this.database.transaction(async (transaction) => {
      const account = await this.account(transaction, email);
      if (
        !account ||
        account.status !== (purpose === 'verify' ? 'pending' : 'active')
      )
        return null;
      const existing = await transaction.query<Challenge[]>(
        'SELECT created_at FROM account_challenges WHERE user_id = $1 AND purpose = $2',
        [account.id, purpose],
      );
      if (
        existing[0] &&
        Date.now() - existing[0].created_at.getTime() < 60_000
      ) {
        throw new HttpException(
          'Vui lòng đợi một phút trước khi yêu cầu mã mới.',
          429,
        );
      }
      const digest = this.digest(account.id, purpose, code);
      await transaction.query(
        `
        INSERT INTO account_challenges(user_id, purpose, digest, expires_at)
        VALUES ($1, $2, $3, now() + interval '5 minutes')
        ON CONFLICT (user_id, purpose) DO UPDATE
        SET digest = EXCLUDED.digest, created_at = now(), expires_at = EXCLUDED.expires_at, attempts = 0
      `,
        [account.id, purpose, digest],
      );
      return { id: account.id, digest };
    });
    if (pending) {
      try {
        await this.mail.sendCode(email.trim().toLowerCase(), code, purpose);
      } catch (error) {
        await this.database.query(
          'DELETE FROM account_challenges WHERE user_id = $1 AND purpose = $2 AND digest = $3',
          [pending.id, purpose, pending.digest],
        );
        throw error;
      }
    }
  }

  async confirm(
    email: string,
    code: string,
    purpose: Purpose,
    password?: string,
  ): Promise<void> {
    const accepted = await this.database.transaction(async (transaction) => {
      const account = await this.account(transaction, email);
      if (
        !account ||
        account.status !== (purpose === 'verify' ? 'pending' : 'active')
      )
        return false;
      const [challenge] = await transaction.query<Challenge[]>(
        `
        SELECT digest, attempts, expires_at FROM account_challenges
        WHERE user_id = $1 AND purpose = $2 FOR UPDATE
      `,
        [account.id, purpose],
      );
      if (
        !challenge ||
        challenge.expires_at.getTime() <= Date.now() ||
        challenge.attempts >= 5
      )
        return false;
      const actual = this.digest(account.id, purpose, code);
      if (
        !timingSafeEqual(
          Buffer.from(actual, 'hex'),
          Buffer.from(challenge.digest, 'hex'),
        )
      ) {
        await transaction.query(
          'UPDATE account_challenges SET attempts = attempts + 1 WHERE user_id = $1 AND purpose = $2',
          [account.id, purpose],
        );
        return false;
      }
      if (purpose === 'verify') {
        await transaction.query(
          `UPDATE users SET status = 'active', email_verified = true, email_verified_at = now(), updated_at = now() WHERE id = $1`,
          [account.id],
        );
      } else if (password !== undefined) {
        await this.replacePassword(transaction, account.id, password);
      } else {
        return false;
      }
      await transaction.query(
        'DELETE FROM account_challenges WHERE user_id = $1 AND purpose = $2',
        [account.id, purpose],
      );
      return true;
    });
    if (!accepted)
      throw new BadRequestException('Mã xác minh sai hoặc đã hết hạn.');
  }

  async change(
    userId: string,
    currentPassword: string,
    password: string,
  ): Promise<void> {
    await this.database.transaction(async (transaction) => {
      const [account] = await transaction.query<Account[]>(
        'SELECT password_hash AS "passwordHash" FROM users WHERE id = $1 AND deleted_at IS NULL FOR UPDATE',
        [userId],
      );
      if (
        !account?.passwordHash ||
        !(await this.hasher.verify(currentPassword, account.passwordHash))
      ) {
        throw new BadRequestException('Mật khẩu hiện tại không đúng.');
      }
      await this.replacePassword(transaction, userId, password);
      await transaction.query(
        `DELETE FROM account_challenges WHERE user_id = $1 AND purpose = 'reset'`,
        [userId],
      );
    });
  }

  private async replacePassword(
    transaction: EntityManager,
    userId: string,
    password: string,
  ) {
    const hash = await this.hasher.hash(password);
    await transaction.query(
      'UPDATE users SET password_hash = $2, updated_at = now() WHERE id = $1',
      [userId, hash],
    );
    await transaction.query(
      `UPDATE sessions SET status = 'revoked', revoked_at = now(), revoke_reason = 'password_changed' WHERE user_id = $1 AND status = 'active'`,
      [userId],
    );
  }
}
