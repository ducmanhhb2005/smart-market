import { BadRequestException } from '@nestjs/common';
import { invalidAction } from './market-action-rules';
import {
  amount,
  change,
  choice,
  dateOnly,
  entry,
  uuid,
  word,
  type MarketPayload,
} from './market-input';
import { convertAmount, foodName } from './market-planning';
import { calendarDay } from './market-reports';
import type { MarketData, PantryItem } from './market.types';

export function applyPantryAction(
  state: MarketData,
  action: string,
  data: MarketPayload,
) {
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
      reminderDays:
        data.reminderDays == null
          ? null
          : amount(data, 'reminderDays', 1, 30, true),
    };
    if (data.id && data.reminderDays === undefined) {
      item.reminderDays = entry(state.fridge, uuid(data)).reminderDays;
    }
    if (data.sourcePurchaseId != null) {
      const sourceId = uuid(data, 'sourcePurchaseId');
      if (state.importedPurchases.includes(sourceId)) return;
      const source = entry(
        state.lists.flatMap((list) => list.items),
        sourceId,
      );
      const imported = convertAmount(item.quantity, item.unit, source.unit);
      if (
        data.id ||
        !source.purchasedAt ||
        foodName(item.name) !== foodName(source.name) ||
        imported === undefined ||
        imported > source.quantity + 1e-9
      ) {
        throw new BadRequestException(
          'Mặt hàng hoặc số lượng nhập kho không khớp giao dịch đã mua.',
        );
      }
      item.sourcePurchaseId = sourceId;
      state.importedPurchases.push(sourceId);
    }
    change(state.fridge, data, item);
    return;
  }
  const item = entry(state.fridge, uuid(data));
  if (action === 'fridge.consume') {
    const quantity = amount(data, 'quantity', 0.001, item.quantity);
    const kind = choice(data, 'kind', ['used', 'waste']);
    const day =
      data.date === undefined ? calendarDay() : dateOnly(data, 'date');
    const reason = word(data, 'reason', 400, false);
    if (day < item.storedOn || day > calendarDay()) {
      throw new BadRequestException(
        'Ngày ghi nhận phải từ ngày nhập đến hôm nay.',
      );
    }
    if (kind === 'waste' && data.date !== undefined && !reason) {
      throw new BadRequestException('Vui lòng ghi lý do bỏ thực phẩm.');
    }
    state.usage.push({
      name: item.name,
      category: item.category,
      quantity,
      unit: item.unit,
      kind,
      date: day,
      reason,
    });
    item.quantity = Number((item.quantity - quantity).toFixed(3));
    if (item.quantity > 0) return;
  } else if (action !== 'fridge.delete') {
    invalidAction();
  }
  state.fridge = state.fridge.filter((row) => row.id !== item.id);
}
