import type {
  MarketData,
  MarketNotice,
  MarketPreferences,
  MarketRecipe,
} from './market.types';

export function calendarDay(offset = 0): string {
  // Keep expiry and report boundaries aligned with Vietnamese calendar days.
  return new Date(Date.now() + (7 + offset * 24) * 3_600_000)
    .toISOString()
    .slice(0, 10);
}

function eventDay(value: string): string {
  return new Date(Date.parse(value) + 7 * 3_600_000).toISOString().slice(0, 10);
}

export function recipeCoverage(
  recipe: MarketRecipe,
  fridge: MarketData['fridge'],
  today = calendarDay(),
) {
  const available = new Map<string, number>();
  const key = (name: string, unit: string) =>
    `${name.trim().toLocaleLowerCase('vi')}:\0${unit.trim().toLocaleLowerCase('vi')}`;
  for (const item of fridge) {
    if (item.expiresOn < today) continue;
    const normalized = key(item.name, item.unit);
    available.set(normalized, (available.get(normalized) ?? 0) + item.quantity);
  }
  const ingredients = recipe.ingredients.map((ingredient) => {
    const normalized = key(ingredient.name, ingredient.unit);
    const stock = available.get(normalized) ?? 0;
    available.set(normalized, Math.max(0, stock - ingredient.quantity));
    return { ...ingredient, available: stock >= ingredient.quantity };
  });
  const match = ingredients.length
    ? Math.round(
        (100 * ingredients.filter((row) => row.available).length) /
          ingredients.length,
      )
    : 0;
  return { ingredients, match };
}

export function marketNotices(
  state: MarketData,
  userId: string,
  preferences: MarketPreferences,
): MarketNotice[] {
  const today = calendarDay();
  const reminders: MarketNotice[] = [];
  if (preferences.expiry) {
    for (const item of state.fridge) {
      const threshold = calendarDay(
        item.reminderDays ?? preferences.reminderDays,
      );
      if (item.expiresOn <= threshold) {
        reminders.push({
          id: `expiry-${item.id}`,
          kind: 'expiry',
          title:
            item.expiresOn < today
              ? `${item.name} đã quá hạn`
              : `${item.name} sắp hết hạn`,
          detail: `Hạn sử dụng: ${item.expiresOn}`,
          date: today,
        });
      }
    }
  }
  if (preferences.meal) {
    for (const meal of state.meals.filter((row) => row.date === today)) {
      const recipe = state.recipes.find((row) => row.id === meal.recipeId);
      if (recipe)
        reminders.push({
          id: `meal-${meal.id}`,
          kind: 'meal',
          title: recipe.name,
          detail: 'Có trong thực đơn hôm nay',
          date: today,
        });
    }
  }
  return [
    ...reminders,
    ...state.events.filter(
      (item) =>
        preferences[item.kind] &&
        (!item.recipientId || item.recipientId === userId),
    ),
  ].sort((a, b) => b.date.localeCompare(a.date));
}

export function marketReport(state: MarketData, from: string, to: string) {
  const inRange = (date: string) =>
    eventDay(date) >= from && eventDay(date) <= to;
  const purchases = state.purchases.filter((row) => inRange(row.date));
  const usage = state.usage.filter((row) => inRange(row.date));
  const total = purchases.reduce((sum, row) => sum + (row.cost ?? 0), 0);
  const dayMs = 86_400_000;
  const start = Date.parse(from);
  const previousStart = new Date(start - (Date.parse(to) - start + dayMs))
    .toISOString()
    .slice(0, 10);
  const previousTotal = state.purchases.reduce((sum, row) => {
    const date = eventDay(row.date);
    return date >= previousStart && date < from ? sum + (row.cost ?? 0) : sum;
  }, 0);
  const spending = new Map<string, number>();
  for (const row of purchases) {
    if (row.cost !== null)
      spending.set(row.category, (spending.get(row.category) ?? 0) + row.cost);
  }
  const consumption = new Map<
    string,
    { category: string; unit: string; used: number; waste: number }
  >();
  for (const row of usage) {
    const key = `${row.category}\0${row.unit}`;
    const group = consumption.get(key) ?? {
      category: row.category,
      unit: row.unit,
      used: 0,
      waste: 0,
    };
    group[row.kind] += row.quantity;
    consumption.set(key, group);
  }
  return {
    from,
    to,
    total,
    comparison:
      previousTotal > 0 ? Math.round((total / previousTotal - 1) * 100) : null,
    missingPrices: purchases.filter((row) => row.cost === null).length,
    purchaseHistory: purchases,
    usageHistory: usage,
    spending: Array.from(spending, ([category, total]) => ({
      category,
      total,
    })),
    usedCount: usage.filter((row) => row.kind === 'used').length,
    wasteCount: usage.filter((row) => row.kind === 'waste').length,
    consumption: Array.from(consumption.values()),
  };
}
