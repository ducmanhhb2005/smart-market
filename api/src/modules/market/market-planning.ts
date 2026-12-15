import { BadRequestException, ConflictException } from '@nestjs/common';
import {
  amount,
  choice,
  dateOnly,
  entry,
  object,
  uuid,
  word,
  type MarketPayload,
} from './market-input';
import { calendarDay } from './market-reports';
import type {
  Ingredient,
  MarketData,
  MarketItem,
  MarketMeal,
} from './market.types';

const slots = ['breakfast', 'lunch', 'dinner'] as const;

export function foodName(name: string) {
  return name
    .normalize('NFC')
    .trim()
    .toLocaleLowerCase('vi')
    .replace(/\s+/g, ' ');
}

function scale(unit: string): [string, number] {
  const normalized = foodName(unit);
  if (normalized === 'g' || normalized === 'gram') return ['g', 1];
  if (normalized === 'kg' || normalized === 'kilogram') return ['g', 1000];
  if (normalized === 'ml') return ['ml', 1];
  if (normalized === 'l' || normalized === 'lít') return ['ml', 1000];
  return [normalized, 1];
}

export function convertAmount(quantity: number, from: string, to: string) {
  const [source, multiplier] = scale(from);
  const [target, divisor] = scale(to);
  return source && source === target
    ? (quantity * multiplier) / divisor
    : undefined;
}

function key(name: string, unit: string) {
  return JSON.stringify([foodName(name), scale(unit)[0]]);
}

function quantity(value: number) {
  return Number(value.toFixed(3));
}

function submittedDishes(state: MarketData, input: MarketPayload) {
  if (
    !Array.isArray(input.dishes) ||
    !input.dishes.length ||
    input.dishes.length > 100
  ) {
    throw new BadRequestException('Chọn từ 1 đến 100 món trong thực đơn.');
  }
  const dishes = input.dishes.map((raw: unknown) => {
    const row = object(raw);
    const recipe = entry(state.recipes, uuid(row, 'recipeId'));
    return {
      recipe,
      date: dateOnly(row, 'date'),
      slot: choice(row, 'slot', slots),
      servings: amount(row, 'servings', 1, 100, true),
    };
  });
  const distinct = new Set(
    dishes.map((dish) =>
      JSON.stringify([dish.date, dish.slot, dish.recipe.id]),
    ),
  );
  if (distinct.size !== dishes.length)
    throw new BadRequestException('Món ăn bị trùng trong một bữa.');
  return dishes;
}

export function saveMarketPlan(
  state: MarketData,
  input: MarketPayload,
  makeId: () => string,
) {
  for (const dish of submittedDishes(state, input)) {
    const match = state.meals.find(
      (row) =>
        row.date === dish.date &&
        row.slot === dish.slot &&
        row.recipeId === dish.recipe.id,
    );
    const data: MarketMeal = {
      id: match?.id ?? makeId(),
      recipeId: dish.recipe.id,
      date: dish.date,
      slot: dish.slot,
      servings: dish.servings,
    };
    if (match) Object.assign(match, data);
    else state.meals.push(data);
  }
}

export function addMarketShortages(
  state: MarketData,
  input: MarketPayload,
  makeId: () => string,
) {
  const list = entry(state.lists, uuid(input, 'listId'));
  const totals = new Map<string, Ingredient>();
  for (const dish of submittedDishes(state, input)) {
    for (const ingredient of dish.recipe.ingredients) {
      const id = key(ingredient.name, ingredient.unit);
      const current = totals.get(id);
      const required =
        (ingredient.quantity * dish.servings) / dish.recipe.servings;
      if (!current) totals.set(id, { ...ingredient, quantity: required });
      else
        current.quantity +=
          convertAmount(required, ingredient.unit, current.unit) ?? 0;
    }
  }
  if (
    !Array.isArray(input.items) ||
    !input.items.length ||
    input.items.length > 100
  ) {
    throw new BadRequestException('Chọn từ 1 đến 100 nguyên liệu cần mua.');
  }
  const today = calendarDay();
  const selected = new Set<string>();
  const changes: {
    current?: MarketItem;
    name: string;
    unit: string;
    added: number;
  }[] = [];
  for (const raw of input.items as unknown[]) {
    const row = object(raw);
    const name = word(row, 'name');
    const unit = word(row, 'unit', 30);
    const id = key(name, unit);
    const needed = totals.get(id);
    if (!needed || selected.has(id))
      throw new BadRequestException(
        'Nguyên liệu không thuộc thực đơn hoặc bị trùng.',
      );
    selected.add(id);
    const stock = state.fridge.filter(
      (item) =>
        item.expiresOn >= today && foodName(item.name) === foodName(name),
    );
    const existing = list.items.filter(
      (item) => !item.purchasedAt && foodName(item.name) === foodName(name),
    );
    const amountInUnit = (items: Ingredient[]) =>
      quantity(
        items.reduce(
          (sum, item) =>
            sum + (convertAmount(item.quantity, item.unit, unit) ?? 0),
          0,
        ),
      );
    const stockAmount = amountInUnit(stock);
    const onList = amountInUnit(existing);
    const wanted = convertAmount(needed.quantity, needed.unit, unit) ?? 0;
    if (
      [...stock, ...existing].some(
        (item) => convertAmount(1, item.unit, unit) === undefined,
      ) ||
      stockAmount !== amount(row, 'inStock', 0) ||
      onList !== amount(row, 'onList', 0) ||
      quantity(wanted - stockAmount - onList) <= 0
    ) {
      throw new ConflictException(
        'Tồn kho hoặc danh sách đã thay đổi. Hãy kiểm tra lại nguyên liệu.',
      );
    }
    const current = existing[0];
    const outputUnit = current?.unit ?? unit;
    const added = quantity(
      convertAmount(amount(row, 'quantity'), unit, outputUnit) ?? 0,
    );
    if (added <= 0)
      throw new BadRequestException(
        'Số lượng sau quy đổi dưới giới hạn cho phép. Hãy dùng đơn vị nhỏ hơn.',
      );
    changes.push({ current, name: needed.name, unit: outputUnit, added });
  }
  for (const { current, name, unit, added } of changes) {
    if (current) current.quantity = quantity(current.quantity + added);
    else
      list.items.push({
        id: makeId(),
        name,
        unit,
        quantity: added,
        category:
          state.fridge.find((item) => foodName(item.name) === foodName(name))
            ?.category ?? 'Khác',
        note: '',
        assigneeId: null,
        cost: null,
        purchasedAt: null,
      });
  }
  return list;
}
