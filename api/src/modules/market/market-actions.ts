import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import {
  amount,
  change,
  choice,
  dateOnly,
  entry,
  object,
  toggle,
  uuid,
  word,
  type MarketPayload,
} from './market-input';
import type {
  MarketData,
  MarketItem,
  MarketMember,
  MarketNotice,
  MarketPreferences,
  MarketRecipe,
  PantryItem,
} from './market.types';

interface MarketActor {
  id: string;
  isOwner: boolean;
  members: MarketMember[];
}

export function requireOwner(actor: { isOwner: boolean }): void {
  if (!actor.isOwner)
    throw new ForbiddenException('Chức năng dành cho trưởng nhóm.');
}

export function preferences(data: MarketPayload): MarketPreferences {
  return {
    expiry: toggle(data, 'expiry'),
    assignment: toggle(data, 'assignment'),
    meal: toggle(data, 'meal'),
    activity: toggle(data, 'activity'),
    reminderDays: amount(data, 'reminderDays', 1, 30, true),
  };
}

function notice(state: MarketData, data: Omit<MarketNotice, 'id' | 'date'>) {
  state.events.unshift({
    ...data,
    id: randomUUID(),
    date: new Date().toISOString(),
  });
  state.events.length = Math.min(state.events.length, 150);
}

function purchase(state: MarketData, item: MarketItem, purchased: boolean) {
  if (purchased && !item.purchasedAt) {
    item.purchasedAt = new Date().toISOString();
    state.purchases.push({
      itemId: item.id,
      cost: item.cost,
      category: item.category,
      date: item.purchasedAt,
    });
    notice(state, {
      kind: 'activity',
      title: `Đã mua ${item.name}`,
      detail: `${item.quantity} ${item.unit}`,
    });
  } else if (!purchased && item.purchasedAt) {
    state.purchases = state.purchases.filter((row) => row.itemId !== item.id);
    item.purchasedAt = null;
  } else if (item.purchasedAt) {
    const record = state.purchases.find((row) => row.itemId === item.id);
    if (record)
      Object.assign(record, { cost: item.cost, category: item.category });
  }
}

function shopping(
  state: MarketData,
  actor: MarketActor,
  action: string,
  data: MarketPayload,
) {
  if (action === 'list.save') {
    requireOwner(actor);
    change(state.lists, data, {
      name: word(data, 'name'),
      date: dateOnly(data, 'date'),
      note: word(data, 'note', 500, false),
      items: data.id ? entry(state.lists, uuid(data)).items : [],
    });
    return;
  }
  if (action === 'list.delete') {
    requireOwner(actor);
    const id = entry(state.lists, uuid(data)).id;
    state.lists = state.lists.filter((list) => list.id !== id);
    return;
  }
  const list = entry(state.lists, uuid(data, 'listId'));
  if (action === 'item.save') {
    requireOwner(actor);
    const previous = data.id ? entry(list.items, uuid(data)) : undefined;
    const priorAssignee = previous?.assigneeId;
    const assigneeId =
      data.assigneeId == null || data.assigneeId === ''
        ? null
        : uuid(data, 'assigneeId');
    if (
      assigneeId &&
      !actor.members.some((member) => member.id === assigneeId)
    ) {
      throw new BadRequestException(
        'Người phụ trách phải là thành viên gia đình.',
      );
    }
    const item = change(list.items, data, {
      name: word(data, 'name'),
      quantity: amount(data, 'quantity'),
      unit: word(data, 'unit', 30),
      category: word(data, 'category', 60, false) || 'Khác',
      note: word(data, 'note', 500, false),
      assigneeId,
      cost:
        data.cost == null ? null : amount(data, 'cost', 0, 1_000_000_000, true),
      purchasedAt: previous?.purchasedAt ?? null,
    });
    if (assigneeId && assigneeId !== priorAssignee) {
      notice(state, {
        kind: 'assignment',
        title: `Bạn được giao mua ${item.name}`,
        detail: list.name,
        recipientId: assigneeId,
      });
    }
    purchase(
      state,
      item,
      data.purchased === undefined
        ? !!item.purchasedAt
        : toggle(data, 'purchased'),
    );
  } else if (action === 'item.toggle') {
    const item = entry(list.items, uuid(data));
    if (!actor.isOwner && item.assigneeId && item.assigneeId !== actor.id) {
      throw new ForbiddenException('Mặt hàng được giao cho thành viên khác.');
    }
    purchase(state, item, toggle(data, 'purchased'));
  } else if (action === 'item.delete') {
    requireOwner(actor);
    const id = entry(list.items, uuid(data)).id;
    list.items = list.items.filter((item) => item.id !== id);
  } else {
    invalidAction();
  }
}

function pantry(state: MarketData, action: string, data: MarketPayload) {
  if (action === 'fridge.save') {
    const storedOn = dateOnly(data, 'storedOn');
    const expiresOn = dateOnly(data, 'expiresOn');
    if (expiresOn < storedOn)
      throw new BadRequestException('Hạn sử dụng phải từ ngày nhập trở đi.');
    const item: Omit<PantryItem, 'id'> = {
      name: word(data, 'name'),
      quantity: amount(data, 'quantity'),
      unit: word(data, 'unit', 30),
      category: word(data, 'category', 60, false) || 'Khác',
      location: choice(data, 'location', ['chilled', 'frozen', 'shelf']),
      storedOn,
      expiresOn,
    };
    change(state.fridge, data, item);
    return;
  }
  const item = entry(state.fridge, uuid(data));
  if (action === 'fridge.consume') {
    const quantity = amount(data, 'quantity', 0.001, item.quantity);
    state.usage.push({
      category: item.category,
      quantity,
      unit: item.unit,
      kind: choice(data, 'kind', ['used', 'waste']),
      date: new Date().toISOString(),
    });
    item.quantity = Number((item.quantity - quantity).toFixed(3));
    if (item.quantity > 0) return;
  } else if (action !== 'fridge.delete') {
    invalidAction();
  }
  state.fridge = state.fridge.filter((row) => row.id !== item.id);
}

function recipes(
  state: MarketData,
  actor: MarketActor,
  action: string,
  data: MarketPayload,
) {
  const recipe = data.id ? entry(state.recipes, uuid(data)) : undefined;
  if (action === 'recipe.save') {
    if (recipe && recipe.creatorId !== actor.id) requireOwner(actor);
    if (
      !Array.isArray(data.ingredients) ||
      !data.ingredients.length ||
      data.ingredients.length > 50
    ) {
      throw new BadRequestException('Cần nhập từ 1 đến 50 nguyên liệu.');
    }
    const imageUrl = word(data, 'imageUrl', 2000, false);
    if (imageUrl) {
      let valid = false;
      try {
        const image = new URL(imageUrl);
        valid =
          image.protocol === 'https:' && !image.username && !image.password;
      } catch {
        valid = false;
      }
      if (!valid) throw new BadRequestException('Địa chỉ ảnh phải dùng HTTPS.');
    }
    const values: Omit<MarketRecipe, 'id'> = {
      creatorId: recipe?.creatorId ?? actor.id,
      savedBy: recipe?.savedBy ?? [actor.id],
      name: word(data, 'name'),
      minutes: amount(data, 'minutes', 1, 1440, true),
      servings: amount(data, 'servings', 1, 100, true),
      instructions: word(data, 'instructions', 8000),
      imageUrl,
      imageId: data.removeImage === true ? undefined : recipe?.imageId,
      ingredients: data.ingredients.map((row: unknown) => {
        const ingredient = object(row);
        return {
          name: word(ingredient, 'name'),
          quantity: amount(ingredient, 'quantity'),
          unit: word(ingredient, 'unit', 30),
        };
      }),
    };
    change(state.recipes, data, values);
  } else if (recipe && action === 'recipe.favorite') {
    const saved = toggle(data, 'saved');
    recipe.savedBy = recipe.savedBy.filter((id) => id !== actor.id);
    if (saved) recipe.savedBy.push(actor.id);
  } else if (recipe && action === 'recipe.delete') {
    if (recipe.creatorId !== actor.id) requireOwner(actor);
    state.recipes = state.recipes.filter((row) => row.id !== recipe.id);
    state.meals = state.meals.filter((row) => row.recipeId !== recipe.id);
  } else {
    invalidAction();
  }
}

function invalidAction(): never {
  throw new BadRequestException('Thao tác không hợp lệ.');
}

export function applyMarketAction(
  state: MarketData,
  actor: MarketActor,
  action: string,
  data: MarketPayload,
) {
  const [section] = action.split('.');
  switch (section) {
    case 'list':
    case 'item':
      return shopping(state, actor, action, data);
    case 'fridge':
      return pantry(state, action, data);
    case 'recipe':
      return recipes(state, actor, action, data);
    case 'meal':
      requireOwner(actor);
      if (action === 'meal.save') {
        const date = dateOnly(data, 'date');
        const slot = choice(data, 'slot', ['breakfast', 'lunch', 'dinner']);
        const recipeId = entry(state.recipes, uuid(data, 'recipeId')).id;
        const current = state.meals.find(
          (meal) => meal.date === date && meal.slot === slot,
        );
        change(state.meals, { id: current?.id }, { date, slot, recipeId });
        return;
      }
      if (action === 'meal.delete') {
        const id = entry(state.meals, uuid(data)).id;
        state.meals = state.meals.filter((row) => row.id !== id);
        return;
      }
      invalidAction();
      break;
    default:
      invalidAction();
  }
}
