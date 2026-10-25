import { Injectable } from '@nestjs/common';
import { randomUUID } from 'crypto';

export const ID_GENERATOR = Symbol('ID_GENERATOR');

export interface IdGenerator {
  generate(): string;
}

@Injectable()
export class UuidIdGeneratorService implements IdGenerator {
  generate(): string {
    return randomUUID();
  }
}
