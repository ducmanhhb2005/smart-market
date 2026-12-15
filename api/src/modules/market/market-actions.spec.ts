import { randomUUID } from 'node:crypto';
import {
  ConflictException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { applyMarketAction } from './market-actions';
import { calendarDay } from './market-reports';
import { marketData } from './market.types';

describe('meal planning', () => {
  const actor = { id: randomUUID(), isOwner: true, members: [] };
  const dinner = { date: '2026-12-14', slot: 'dinner' };

  function fixture() {
    const state = marketData();
    for (const name of ['Canh cải', 'Cơm trắng', 'Cá kho', 'Rau luộc']) {
      applyMarketAction(state, actor, 'recipe.save', {
        name,
        minutes: 15,
        servings: 2,
        instructions: 'Nấu chín trước khi dùng.',
        ingredients: [{ name: 'Rau cải', quantity: 1, unit: 'bó' }],
      });
    }
    const [soup, rice, fish, greens] = state.recipes.map((recipe) => recipe.id);
    applyMarketAction(state, actor, 'meal.save', { ...dinner, recipeId: soup });
    return { state, soup, rice, fish, greens };
  }

  it('adds several dishes to an existing meal and safely retries', () => {
    const { state, soup, rice, fish } = fixture();
    const existing = { ...state.meals[0] };
    const request = { ...dinner, recipeIds: [soup, rice, fish, rice] };
    applyMarketAction(state, actor, 'meal.add', request);
    applyMarketAction(state, actor, 'meal.add', request);

    expect(state.meals.map((dish) => dish.recipeId)).toEqual([
      soup,
      rice,
      fish,
    ]);
    expect(state.meals[0]).toEqual(existing);
    expect(new Set(state.meals.map((dish) => dish.id)).size).toBe(3);
  });

  it('changes or removes an individual dish while preserving the other dishes', () => {
    const { state, soup, rice, fish, greens } = fixture();
    applyMarketAction(state, actor, 'meal.add', {
      ...dinner,
      recipeIds: [rice, fish],
    });
    const [, riceDish, fishDish] = state.meals;
    expect(() =>
      applyMarketAction(state, actor, 'meal.save', {
        ...dinner,
        id: riceDish.id,
        recipeId: fish,
      }),
    ).toThrow(ConflictException);
    applyMarketAction(state, actor, 'meal.save', {
      ...dinner,
      id: riceDish.id,
      recipeId: greens,
    });
    applyMarketAction(state, actor, 'meal.delete', { id: fishDish.id });

    expect(state.meals.map((dish) => dish.recipeId)).toEqual([soup, greens]);
    expect(state.meals[1].id).toBe(riceDish.id);
  });

  it('preserves the single-dish save used by old clients', () => {
    const { state, rice } = fixture();
    const oldId = state.meals[0].id;
    applyMarketAction(state, actor, 'meal.save', { ...dinner, recipeId: rice });

    expect(state.meals).toEqual([{ ...dinner, id: oldId, recipeId: rice }]);
  });

  it('leaves the meal unchanged if a dish is invalid or the caller is a member', () => {
    const { state, rice } = fixture();
    const existing = { ...state.meals[0] };
    expect(() =>
      applyMarketAction(state, actor, 'meal.add', {
        ...dinner,
        recipeIds: [rice, randomUUID()],
      }),
    ).toThrow(NotFoundException);
    expect(() =>
      applyMarketAction(state, { ...actor, isOwner: false }, 'meal.add', {
        ...dinner,
        recipeIds: [rice],
      }),
    ).toThrow(ForbiddenException);

    expect(state.meals).toEqual([existing]);
  });
});

describe('integrated shopping', () => {
  const owner = { id: randomUUID(), isOwner: true, members: [] };
  const today = calendarDay();

  function fixture() {
    const state = marketData();
    applyMarketAction(state, owner, 'list.save', {
      name: 'Đi chợ cuối tuần',
      date: today,
      budget: 300_000,
    });
    applyMarketAction(state, owner, 'recipe.save', {
      name: 'Thịt kho',
      minutes: 35,
      servings: 2,
      instructions: 'Kho trên lửa nhỏ.',
      ingredients: [{ name: 'Thịt ba chỉ', quantity: 250, unit: 'g' }],
    });
    applyMarketAction(state, owner, 'fridge.save', {
      name: 'Thịt ba chỉ',
      quantity: 0.2,
      unit: 'kg',
      location: 'chilled',
      storedOn: today,
      expiresOn: calendarDay(2),
      reminderDays: 2,
    });
    return state;
  }

  it('merges the selected shortage once the server has verified quantities and units', () => {
    const state = fixture();
    const [list] = state.lists;
    applyMarketAction(state, owner, 'item.save', {
      listId: list.id,
      name: 'Thịt ba chỉ',
      quantity: 0.1,
      unit: 'kg',
    });
    const dishes = [
      {
        recipeId: state.recipes[0].id,
        date: today,
        slot: 'dinner',
        servings: 4,
      },
    ];
    applyMarketAction(state, owner, 'meal.plan.save', { dishes });
    expect(state.meals[0].servings).toBe(4);
    const request = {
      listId: list.id,
      dishes,
      items: [
        {
          name: 'Thịt ba chỉ',
          unit: 'g',
          quantity: 200,
          inStock: 200,
          onList: 100,
        },
      ],
    };
    applyMarketAction(state, owner, 'item.add-shortages', request);
    expect(list.items).toHaveLength(1);
    expect(list.items[0].quantity).toBe(0.3);
    expect(() =>
      applyMarketAction(state, owner, 'item.add-shortages', request),
    ).toThrow(ConflictException);
    expect(list.items[0].quantity).toBe(0.3);
  });

  it('remembers the amount entered for a personal food when merging quantities', () => {
    const state = fixture();
    const [list] = state.lists;
    const initial = {
      listId: list.id,
      name: 'Cà chua',
      category: 'Rau củ',
      quantity: 1,
      unit: 'kg',
    };
    expect(applyMarketAction(state, owner, 'item.merge', initial)).toEqual({
      name: 'Cà chua',
      category: 'Rau củ',
      quantity: 1,
      unit: 'kg',
    });
    const [item] = list.items;
    const merge = {
      ...initial,
      id: item.id,
      expectedQuantity: 1,
      quantity: 250,
      unit: 'g',
    };
    expect(applyMarketAction(state, owner, 'item.merge', merge)).toEqual({
      name: 'Cà chua',
      category: 'Rau củ',
      quantity: 250,
      unit: 'g',
    });
    expect(item).toMatchObject({ quantity: 1.25, unit: 'kg' });
  });

  it('uses actual prices, permits the assignee, and imports a purchase only once', () => {
    const state = fixture();
    const [list] = state.lists;
    const buyer = { id: randomUUID(), isOwner: false, members: [] };
    applyMarketAction(
      state,
      { ...owner, members: [{ id: buyer.id, name: 'Thành viên' }] },
      'item.save',
      {
        listId: list.id,
        name: 'Cà chua',
        quantity: 1,
        unit: 'kg',
        assigneeId: buyer.id,
      },
    );
    const [item] = list.items;
    const request = {
      listId: list.id,
      id: item.id,
      quantity: 0.5,
      unitPrice: 12000,
      cost: 1,
    };
    expect(() =>
      applyMarketAction(
        state,
        { ...buyer, id: randomUUID() },
        'item.purchase',
        request,
      ),
    ).toThrow(ForbiddenException);
    applyMarketAction(state, buyer, 'item.purchase', request);
    expect(state.purchases[0]).toMatchObject({
      cost: 6000,
      quantity: 0.5,
      listId: list.id,
    });
    const stock = {
      sourcePurchaseId: item.id,
      name: 'Cà chua',
      quantity: 500,
      unit: 'g',
      location: 'chilled',
      storedOn: today,
      expiresOn: calendarDay(3),
    };
    applyMarketAction(state, buyer, 'fridge.save', stock);
    applyMarketAction(state, buyer, 'fridge.save', stock);
    expect(
      state.fridge.filter((row) => row.sourcePurchaseId === item.id),
    ).toHaveLength(1);
    const original = { ...item };
    const edit = {
      listId: list.id,
      id: item.id,
      name: item.name,
      unit: item.unit,
      quantity: item.quantity,
    };
    for (const change of [{ quantity: 1 }, { unit: 'g' }, { purchased: false }]) {
      expect(() =>
        applyMarketAction(state, owner, 'item.save', { ...edit, ...change }),
      ).toThrow(ConflictException);
    }
    expect(item).toEqual(original);
    expect(state.purchases[0]).toMatchObject({ quantity: 0.5, unit: 'kg' });
    applyMarketAction(state, buyer, 'item.purchase', {
      ...request,
      unitPrice: 14000,
    });
    expect(state.purchases[0].cost).toBe(7000);
  });
});
