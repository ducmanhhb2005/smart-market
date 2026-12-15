import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import {
  invalidAction,
  requireOwner,
  type MarketActor,
} from './market-action-rules';
import {
  amount,
  change,
  dateOnly,
  entry,
  toggle,
  uuid,
  word,
  type MarketPayload,
} from './market-input';
import { addMarketShortages, convertAmount, foodName } from './market-planning';
import type {
  MarketData,
  MarketItem,
  MarketList,
  MarketNotice,
  PersonalMarketFood,
} from './market.types';

function notice(state: MarketData, data: Omit<MarketNotice, 'id' | 'date'>) {
  state.events.unshift({
    ...data,
    id: randomUUID(),
    date: new Date().toISOString(),
  });
  state.events.length = Math.min(state.events.length, 150);
}

function listHistory(
  state: MarketData,
  list: MarketList,
  title: string,
  detail = '',
) {
  state.listHistory.unshift({
    listId: list.id,
    title,
    detail,
    date: new Date().toISOString(),
  });
  state.listHistory.length = Math.min(state.listHistory.length, 1000);
}

function purchase(
  state: MarketData,
  list: MarketList,
  item: MarketItem,
  purchased: boolean,
) {
  const details = {
    listId: list.id,
    listName: list.name,
    name: item.name,
    quantity: item.quantity,
    unit: item.unit,
    unitPrice: item.unitPrice ?? null,
    store: item.store ?? '',
    cost: item.cost,
    category: item.category,
  };
  if (purchased && !item.purchasedAt) {
    item.purchasedAt = new Date().toISOString();
    state.purchases.push({
      itemId: item.id,
      ...details,
      date: item.purchasedAt,
    });
    listHistory(
      state,
      list,
      `Đã mua ${item.name}`,
      `${item.quantity} ${item.unit}`,
    );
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
    if (record) Object.assign(record, details);
  }
}

function requireShopper(actor: MarketActor, item: MarketItem) {
  if (!actor.isOwner && item.assigneeId && item.assigneeId !== actor.id) {
    throw new ForbiddenException('Mặt hàng được giao cho thành viên khác.');
  }
}

function ensurePurchaseEditable(
  state: MarketData,
  item: MarketItem,
  purchased: boolean,
  values: Partial<Pick<MarketItem, 'name' | 'quantity' | 'unit'>> = {},
) {
  if (!state.importedPurchases.includes(item.id)) return;
  if (!purchased) {
    throw new ConflictException(
      'Mặt hàng đã nhập tủ lạnh. Không thể bỏ trạng thái đã mua.',
    );
  }
  if (
    (values.quantity !== undefined && values.quantity !== item.quantity) ||
    (values.unit !== undefined && values.unit !== item.unit) ||
    (values.name !== undefined && values.name !== item.name)
  ) {
    throw new ConflictException(
      'Mặt hàng đã nhập tủ lạnh. Không thể sửa tên, đơn vị hoặc số lượng mua.',
    );
  }
}

function saveItem(
  state: MarketData,
  list: MarketList,
  actor: MarketActor,
  data: MarketPayload,
): PersonalMarketFood | undefined {
  const previous = data.id ? entry(list.items, uuid(data)) : undefined;
  const priorAssignee = previous?.assigneeId;
  const assigneeId =
    data.assigneeId == null || data.assigneeId === ''
      ? null
      : uuid(data, 'assigneeId');
  if (assigneeId && !actor.members.some((member) => member.id === assigneeId)) {
    throw new BadRequestException(
      'Người phụ trách phải là thành viên gia đình.',
    );
  }
  const name = word(data, 'name');
  if (
    list.items.some(
      (item) =>
        item.id !== previous?.id &&
        !item.purchasedAt &&
        !previous?.purchasedAt &&
        foodName(item.name) === foodName(name),
    )
  ) {
    throw new ConflictException('Mặt hàng này đã có trong danh sách.');
  }
  const quantity = amount(data, 'quantity');
  const unit = word(data, 'unit', 30);
  const purchased =
    data.purchased === undefined
      ? Boolean(previous?.purchasedAt)
      : toggle(data, 'purchased');
  if (previous) {
    ensurePurchaseEditable(state, previous, purchased, {
      name,
      quantity,
      unit,
    });
  }
  const item = change(list.items, data, {
    name,
    quantity,
    unit,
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
  purchase(state, list, item, purchased);
  if (!item.purchasedAt)
    listHistory(
      state,
      list,
      previous ? `Đã sửa ${name}` : `Đã thêm ${name}`,
      `${item.quantity} ${item.unit}`,
    );
  if (!previous && !purchased) {
    return { name, quantity, unit, category: item.category };
  }
}

export function applyShoppingAction(
  state: MarketData,
  actor: MarketActor,
  action: string,
  data: MarketPayload,
): PersonalMarketFood | undefined {
  if (action === 'list.save') {
    requireOwner(actor);
    const current = data.id ? entry(state.lists, uuid(data)) : undefined;
    const list = change(state.lists, data, {
      name: word(data, 'name'),
      date: dateOnly(data, 'date'),
      note: word(data, 'note', 500, false),
      items: current?.items ?? [],
      budget:
        data.budget === undefined
          ? current?.budget
          : data.budget === null
            ? null
            : amount(data, 'budget', 0, 1_000_000_000, true),
    });
    listHistory(
      state,
      list,
      current ? 'Đã sửa danh sách' : 'Đã tạo danh sách',
      list.name,
    );
    return;
  }
  if (action === 'list.delete') {
    requireOwner(actor);
    const id = entry(state.lists, uuid(data)).id;
    state.lists = state.lists.filter((list) => list.id !== id);
    return;
  }
  if (action === 'item.add-shortages') {
    requireOwner(actor);
    const list = addMarketShortages(state, data, randomUUID);
    listHistory(state, list, 'Đã cập nhật nguyên liệu từ thực đơn');
    return;
  }
  const list = entry(state.lists, uuid(data, 'listId'));
  if (action === 'item.purchase') {
    const item = entry(list.items, uuid(data));
    requireShopper(actor, item);
    const quantity = amount(data, 'quantity');
    ensurePurchaseEditable(state, item, true, { quantity });
    const unitPrice =
      data.unitPrice == null ? null : amount(data, 'unitPrice', 0);
    const store = word(data, 'store', 120, false);
    const cost = unitPrice === null ? null : Math.round(quantity * unitPrice);
    if (cost !== null && cost > 1_000_000_000) {
      throw new BadRequestException('Thành tiền vượt quá giới hạn cho phép.');
    }
    const wasPurchased = Boolean(item.purchasedAt);
    if (
      wasPurchased &&
      item.quantity === quantity &&
      item.unitPrice === unitPrice &&
      item.cost === cost &&
      (item.store ?? '') === store
    )
      return;
    item.plannedQuantity ??= item.quantity;
    Object.assign(item, { quantity, unitPrice, cost, store });
    purchase(state, list, item, true);
    if (wasPurchased)
      listHistory(
        state,
        list,
        `Đã cập nhật lần mua ${item.name}`,
        `${quantity} ${item.unit}`,
      );
  } else if (action === 'item.merge') {
    requireOwner(actor);
    const name = word(data, 'name');
    const unit = word(data, 'unit', 30);
    const sameName = list.items.filter(
      (item) => !item.purchasedAt && foodName(item.name) === foodName(name),
    );
    const current = sameName[0];
    const quantity = amount(data, 'quantity');
    const added = convertAmount(quantity, unit, current?.unit ?? unit);
    if (
      !added ||
      sameName.some((item) => convertAmount(1, unit, item.unit) === undefined)
    ) {
      throw new ConflictException('Đơn vị trong danh sách chưa tương thích.');
    }
    const actual = Number(((current?.quantity ?? 0) + added).toFixed(3));
    if (actual <= (current?.quantity ?? 0) || actual > 1_000_000_000) {
      throw new BadRequestException('Số lượng sau quy đổi không hợp lệ.');
    }
    const category = word(data, 'category', 60, false) || 'Khác';
    if (current) {
      if (
        data.expectedQuantity !== current.quantity ||
        data.id !== current.id
      ) {
        throw new ConflictException(
          'Mặt hàng đã thay đổi. Vui lòng kiểm tra lại.',
        );
      }
      current.quantity = actual;
      listHistory(state, list, `Đã gộp ${name}`, `${actual} ${current.unit}`);
    } else {
      if (data.id != null)
        throw new ConflictException(
          'Mặt hàng đã thay đổi. Vui lòng kiểm tra lại.',
        );
      saveItem(state, list, actor, { ...data, quantity: actual });
    }
    return { name, unit, category, quantity };
  } else if (action === 'item.save') {
    requireOwner(actor);
    return saveItem(state, list, actor, data);
  } else if (action === 'item.toggle') {
    const item = entry(list.items, uuid(data));
    requireShopper(actor, item);
    const requested = toggle(data, 'purchased');
    ensurePurchaseEditable(state, item, requested);
    purchase(state, list, item, requested);
  } else if (action === 'item.delete') {
    requireOwner(actor);
    const removed = entry(list.items, uuid(data));
    list.items = list.items.filter((item) => item.id !== removed.id);
    listHistory(state, list, `Đã xóa ${removed.name}`);
  } else {
    invalidAction();
  }
}
