import { BadRequestException, ForbiddenException } from '@nestjs/common';
import type { MarketMember } from './market.types';

export interface MarketActor {
  id: string;
  isOwner: boolean;
  members: MarketMember[];
}

export function requireOwner(actor: { isOwner: boolean }): void {
  if (!actor.isOwner)
    throw new ForbiddenException('Chức năng dành cho trưởng nhóm.');
}

export function invalidAction(): never {
  throw new BadRequestException('Thao tác không hợp lệ.');
}
