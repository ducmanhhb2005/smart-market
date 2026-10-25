import { Inject, Injectable } from '@nestjs/common';

import {
  USER_REPOSITORY,
  type UserRepository,
} from '../../domain/repositories/user.repository';

import { User } from '../../domain/entities/user.entity';

export interface ListUsersInput {
  page: number;
  limit: number;
}

export interface ListUsersOutput {
  items: User[];
  page: number;
  limit: number;
  total: number;
  totalPages: number;
}

@Injectable()
export class ListUsersUseCase {
  constructor(
    @Inject(USER_REPOSITORY)
    private readonly userRepository: UserRepository,
  ) {}

  async execute(input: ListUsersInput): Promise<ListUsersOutput> {
    const offset = (input.page - 1) * input.limit;

    const result = await this.userRepository.findMany({
      offset,
      limit: input.limit,
    });

    return {
      items: result.items,
      page: input.page,
      limit: input.limit,
      total: result.total,
      totalPages: Math.ceil(result.total / input.limit),
    };
  }
}
