import { BadRequestException, NotFoundException } from '@nestjs/common';
import { randomUUID } from 'node:crypto';

export type MarketPayload = Record<string, unknown>;

export function object(value: unknown): MarketPayload {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    throw new BadRequestException('Dữ liệu không hợp lệ.');
  }
  return value as MarketPayload;
}

export function word(
  data: MarketPayload,
  field: string,
  max = 120,
  required = true,
): string {
  const value = data[field];
  if (value === undefined && !required) return '';
  if (
    typeof value !== 'string' ||
    value.trim().length > max ||
    (required && !value.trim())
  ) {
    throw new BadRequestException(`Trường ${field} không hợp lệ.`);
  }
  return value.trim();
}

export function uuid(data: MarketPayload, field = 'id'): string {
  const value = word(data, field, 36);
  if (!/^[a-f\d]{8}-(?:[a-f\d]{4}-){3}[a-f\d]{12}$/i.test(value)) {
    throw new BadRequestException(`Mã ${field} không hợp lệ.`);
  }
  return value;
}

export function amount(
  data: MarketPayload,
  field: string,
  low = 0.001,
  high = 1_000_000_000,
  integer = false,
): number {
  const value = data[field];
  if (
    typeof value !== 'number' ||
    !Number.isFinite(value) ||
    value < low ||
    value > high ||
    (integer && !Number.isInteger(value))
  ) {
    throw new BadRequestException(`Giá trị ${field} không hợp lệ.`);
  }
  return value;
}

export function toggle(data: MarketPayload, field: string): boolean {
  const value = data[field];
  if (typeof value !== 'boolean')
    throw new BadRequestException(`Trường ${field} phải là đúng hoặc sai.`);
  return value;
}

export function choice<T extends string>(
  data: MarketPayload,
  field: string,
  values: readonly T[],
): T {
  const value = values.find((entry) => entry === data[field]);
  if (value === undefined)
    throw new BadRequestException(`Lựa chọn ${field} không hợp lệ.`);
  return value;
}

export function dateOnly(data: MarketPayload, field: string): string {
  const value = word(data, field, 10);
  const parsed = new Date(`${value}T00:00:00Z`);
  if (
    !/^\d{4}-\d{2}-\d{2}$/.test(value) ||
    !Number.isFinite(parsed.getTime()) ||
    parsed.toISOString().slice(0, 10) !== value
  ) {
    throw new BadRequestException(`Ngày ${field} không hợp lệ.`);
  }
  return value;
}

export function entry<T extends { id: string }>(items: T[], id: string): T {
  const found = items.find((item) => item.id === id);
  if (!found) throw new NotFoundException('Không tìm thấy mục này.');
  return found;
}

export function change<T extends { id: string }>(
  items: T[],
  payload: MarketPayload,
  values: Omit<T, 'id'>,
): T {
  if (payload.id) {
    const current = entry(items, uuid(payload));
    return Object.assign(current, values);
  }
  const created = { ...values, id: randomUUID() } as T;
  items.push(created);
  return created;
}
