import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateMarketWorkspace1795400000000 implements MigrationInterface {
  async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TABLE market_groups (
        id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
        name varchar(100) NOT NULL,
        owner_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        invite_code varchar(16) NOT NULL UNIQUE,
        data jsonb NOT NULL DEFAULT '{}'::jsonb
      );
      CREATE TABLE market_members (
        user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        group_id uuid NOT NULL REFERENCES market_groups(id) ON DELETE CASCADE,
        joined_at timestamptz NOT NULL DEFAULT now()
      );
      CREATE INDEX idx_market_members_group ON market_members (group_id);
      CREATE TABLE market_join_requests (
        user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        group_id uuid NOT NULL REFERENCES market_groups(id) ON DELETE CASCADE,
        requested_at timestamptz NOT NULL DEFAULT now()
      );
      CREATE INDEX idx_market_requests_group ON market_join_requests (group_id);
      CREATE TABLE market_preferences (
        user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        data jsonb NOT NULL
      );
      CREATE TABLE market_catalog (
        id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
        kind varchar(12) NOT NULL CHECK (kind IN ('category', 'unit')),
        name varchar(60) NOT NULL,
        UNIQUE (kind, name)
      );
      INSERT INTO market_catalog(kind, name) VALUES
        ('category','Rau củ'), ('category','Thịt & cá'), ('category','Sữa & trứng'),
        ('category','Đồ khô'), ('category','Khác'),
        ('unit','kg'), ('unit','g'), ('unit','lít'), ('unit','ml'), ('unit','quả'),
        ('unit','bó'), ('unit','hộp'), ('unit','gói');
      CREATE TABLE market_audit (
        id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
        user_id uuid REFERENCES users(id) ON DELETE SET NULL,
        action varchar(50) NOT NULL,
        created_at timestamptz NOT NULL DEFAULT now()
      );
      CREATE INDEX idx_market_audit_recent ON market_audit (created_at DESC);
    `);
  }

  async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(
      'DROP TABLE market_audit, market_catalog, market_preferences, market_join_requests, market_members, market_groups',
    );
  }
}
