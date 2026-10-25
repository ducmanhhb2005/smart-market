import { Inject, Injectable } from '@nestjs/common';

import {
  ROLE_REPOSITORY,
  type RoleRepository,
} from '../../domain/repositories/role.repository';

import { Role } from '../../domain/entities/role.entity';

@Injectable()
export class ListRolesUseCase {
  constructor(
    @Inject(ROLE_REPOSITORY)
    private readonly roleRepository: RoleRepository,
  ) {}

  async execute(input: { page: number; limit: number }): Promise<{
    items: Role[];
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  }> {
    const offset = (input.page - 1) * input.limit;

    const result = await this.roleRepository.findMany({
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
