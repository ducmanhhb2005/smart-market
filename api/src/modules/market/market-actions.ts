import { BadRequestException, ConflictException } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import {
  invalidAction,
  requireOwner,
  type MarketActor,
} from './market-action-rules';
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
import { applyPantryAction } from './market-pantry';
import { saveMarketPlan } from './market-planning';
import { applyShoppingAction } from './market-shopping';
import type {
  MarketData,
  MarketPreferences,
  MarketRecipe,
  PersonalMarketFood,
} from './market.types';

export function preferences(data: MarketPayload): MarketPreferences {
  return {
    expiry: toggle(data, 'expiry'),
    assignment: toggle(data, 'assignment'),
    meal: toggle(data, 'meal'),
    activity: toggle(data, 'activity'),
    reminderDays: amount(data, 'reminderDays', 1, 30, true),
  };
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

function planMeal(
  state: MarketData,
  actor: MarketActor,
  action: string,
  data: MarketPayload,
) {
  requireOwner(actor);
  if (action === 'meal.plan.save') {
    saveMarketPlan(state, data, randomUUID);
    return;
  }
  if (action === 'meal.delete') {
    const id = entry(state.meals, uuid(data)).id;
    state.meals = state.meals.filter((row) => row.id !== id);
    return;
  }
  if (action !== 'meal.add' && action !== 'meal.save') invalidAction();

  const date = dateOnly(data, 'date');
  const slot = choice(data, 'slot', ['breakfast', 'lunch', 'dinner']);
  const dishes = state.meals.filter(
    (meal) => meal.date === date && meal.slot === slot,
  );
  const servings =
    data.servings === undefined
      ? undefined
      : amount(data, 'servings', 1, 100, true);

  if (action === 'meal.add') {
    if (!Array.isArray(data.recipeIds) || !data.recipeIds.length) {
      throw new BadRequestException('Vui lòng chọn ít nhất một món ăn.');
    }
    const recipeIds = new Set(
      data.recipeIds.map(
        (id: unknown) => entry(state.recipes, uuid({ id })).id,
      ),
    );
    for (const dish of dishes) {
      if (recipeIds.delete(dish.recipeId) && servings !== undefined)
        dish.servings = servings;
    }
    for (const recipeId of recipeIds) {
      change(
        state.meals,
        {},
        {
          date,
          slot,
          recipeId,
          ...(servings === undefined ? {} : { servings }),
        },
      );
    }
    return;
  }

  const recipeId = entry(state.recipes, uuid(data, 'recipeId')).id;
  // Older clients save a slot as a single dish. New clients edit a specific dish.
  const current = data.id == null ? dishes[0] : entry(state.meals, uuid(data));
  if (
    dishes.some((dish) => dish.recipeId === recipeId && dish.id !== current?.id)
  ) {
    throw new ConflictException('Món này đã có trong bữa ăn.');
  }
  change(
    state.meals,
    { id: current?.id },
    {
      date,
      slot,
      recipeId,
      servings:
        servings ??
        (current?.recipeId === recipeId ? current.servings : undefined),
    },
  );
}

export function applyMarketAction(
  state: MarketData,
  actor: MarketActor,
  action: string,
  data: MarketPayload,
): PersonalMarketFood | undefined {
  const [section] = action.split('.');
  switch (section) {
    case 'list':
    case 'item':
      return applyShoppingAction(state, actor, action, data);
    case 'fridge':
      applyPantryAction(state, action, data);
      return undefined;
    case 'recipe':
      recipes(state, actor, action, data);
      return undefined;
    case 'meal':
      planMeal(state, actor, action, data);
      return undefined;
    default:
      invalidAction();
  }
}
