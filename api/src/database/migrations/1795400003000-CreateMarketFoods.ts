import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateMarketFoods1795400003000 implements MigrationInterface {
  async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TABLE market_foods (
        id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
        name varchar(120) NOT NULL,
        category_id uuid NOT NULL REFERENCES market_catalog(id),
        unit_id uuid NOT NULL REFERENCES market_catalog(id)
      );
      CREATE UNIQUE INDEX idx_market_foods_name ON market_foods (lower(name));
      INSERT INTO market_foods(name, category_id, unit_id)
      SELECT food.name, category.id, unit.id
      FROM (VALUES
        ('Cà chua', 'Rau củ', 'kg'), ('Rau cải', 'Rau củ', 'bó'),
        ('Cà rốt', 'Rau củ', 'kg'), ('Thịt ba chỉ', 'Thịt & cá', 'kg'),
        ('Cá', 'Thịt & cá', 'kg'), ('Trứng gà', 'Sữa & trứng', 'quả'),
        ('Sữa tươi', 'Sữa & trứng', 'hộp'), ('Gạo', 'Đồ khô', 'kg')
      ) AS food(name, category, unit)
      JOIN market_catalog category ON category.kind = 'category' AND category.name = food.category
      JOIN market_catalog unit ON unit.kind = 'unit' AND unit.name = food.unit;
    `);
  }

  async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query('DROP TABLE market_foods');
  }
}
