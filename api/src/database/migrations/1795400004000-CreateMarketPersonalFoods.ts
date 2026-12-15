import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateMarketPersonalFoods1795400004000 implements MigrationInterface {
  async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TABLE market_personal_foods (
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        food_key text NOT NULL,
        name varchar(120) NOT NULL,
        category varchar(60) NOT NULL,
        unit varchar(30) NOT NULL,
        quantity double precision NOT NULL CHECK (quantity >= 0.001 AND quantity <= 1000000000),
        updated_at timestamptz NOT NULL DEFAULT now(),
        PRIMARY KEY (user_id, food_key)
      )
    `);
  }

  async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query('DROP TABLE market_personal_foods');
  }
}
