import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateAccountChallenges1795400001000 implements MigrationInterface {
  async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TABLE account_challenges (
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        purpose varchar(12) NOT NULL CHECK (purpose IN ('verify', 'reset')),
        digest char(64) NOT NULL,
        created_at timestamptz NOT NULL DEFAULT now(),
        expires_at timestamptz NOT NULL,
        attempts integer NOT NULL DEFAULT 0,
        PRIMARY KEY (user_id, purpose)
      );
      INSERT INTO user_profiles(user_id, display_name)
        SELECT id, username FROM users WHERE deleted_at IS NULL
        ON CONFLICT (user_id) DO NOTHING;
      ALTER TABLE user_profiles ADD COLUMN gender varchar(20);
    `);
  }

  async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query('ALTER TABLE user_profiles DROP COLUMN gender');
    await queryRunner.query('DROP TABLE account_challenges');
  }
}
