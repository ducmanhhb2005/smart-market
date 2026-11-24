import type { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateMarketRecipeImages1795400002000 implements MigrationInterface {
  async up(runner: QueryRunner): Promise<void> {
    await runner.query(`
      CREATE TABLE market_recipe_images (
        id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
        group_id uuid NOT NULL REFERENCES market_groups(id) ON DELETE CASCADE,
        content bytea NOT NULL CHECK (octet_length(content) BETWEEN 1 AND 2097152)
      );
    `);
  }

  async down(runner: QueryRunner): Promise<void> {
    await runner.query('DROP TABLE market_recipe_images');
  }
}
