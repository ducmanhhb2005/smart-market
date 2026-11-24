import { hash } from 'argon2';
import dataSource from '../data-source';

async function createAdmin(): Promise<void> {
  const email = process.env.MARKET_ADMIN_EMAIL?.trim().toLowerCase();
  const password = process.env.MARKET_ADMIN_PASSWORD;
  if (
    !email ||
    !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) ||
    !password ||
    password.length < 12 ||
    password.length > 128
  ) {
    throw new Error(
      'Provide MARKET_ADMIN_EMAIL and MARKET_ADMIN_PASSWORD of 12–128 characters.',
    );
  }
  const passwordHash = await hash(password);
  await dataSource.initialize();
  try {
    await dataSource.transaction(async (manager) => {
      const roles = await manager.query<{ id: string }[]>(
        `SELECT id FROM roles WHERE code = 'admin'`,
      );
      if (!roles.length)
        throw new Error(
          'Run the authorization seed before creating an administrator.',
        );
      const users = await manager.query<{ id: string }[]>(
        `
        INSERT INTO users(email, password_hash, status, email_verified, email_verified_at)
        VALUES ($1, $2, 'active', true, now()) ON CONFLICT (email) DO NOTHING RETURNING id
      `,
        [email, passwordHash],
      );
      if (!users.length)
        throw new Error(
          'That email already exists. Use a new email for the administrator.',
        );
      await manager.query(
        'INSERT INTO user_roles(user_id, role_id) VALUES ($1, $2)',
        [users[0].id, roles[0].id],
      );
      await manager.query(
        'INSERT INTO user_profiles(user_id, display_name) VALUES ($1, $2)',
        [users[0].id, 'Quản trị viên'],
      );
    });
    process.stdout.write('Administrator account created.\n');
  } finally {
    await dataSource.destroy();
  }
}

void createAdmin().catch((error: unknown) => {
  process.stderr.write(
    error instanceof Error
      ? `${error.message}\n`
      : 'Administrator creation failed.\n',
  );
  process.exitCode = 1;
});
