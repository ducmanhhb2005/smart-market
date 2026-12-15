import type { DataSource, EntityManager } from 'typeorm';
import type { PersonalMarketFood } from './market.types';
import { foodName } from './market-planning';

export function marketFoods(database: DataSource | EntityManager) {
  return database.query<
    {
      id: string;
      name: string;
      category: string;
      unit: string;
      categoryId: string;
      unitId: string;
    }[]
  >(`
    SELECT food.id, food.name, category.name AS category, unit.name AS unit,
      category.id AS "categoryId", unit.id AS "unitId"
    FROM market_foods food
    JOIN market_catalog category ON category.id = food.category_id
    JOIN market_catalog unit ON unit.id = food.unit_id
    ORDER BY food.name, food.id
  `);
}

export function personalMarketFoods(manager: EntityManager, userId: string) {
  return manager.query<PersonalMarketFood[]>(
    `SELECT name, category, unit, quantity
      FROM market_personal_foods WHERE user_id = $1
      ORDER BY updated_at DESC, food_key`,
    [userId],
  );
}

export async function rememberMarketFood(
  manager: EntityManager,
  userId: string,
  { name, category, unit, quantity }: PersonalMarketFood,
) {
  await manager.query(
    `
    INSERT INTO market_personal_foods (user_id, food_key, name, category, unit, quantity)
    VALUES ($1, $2, $3, $4, $5, $6)
    ON CONFLICT (user_id, food_key) DO UPDATE SET name = EXCLUDED.name,
      category = EXCLUDED.category, unit = EXCLUDED.unit,
      quantity = EXCLUDED.quantity, updated_at = now()
    `,
    [userId, foodName(name), name, category, unit, quantity],
  );
}
