import { Inject, Injectable } from '@nestjs/common';

import {
  PERMISSION_REPOSITORY,
  type PermissionRepository,
} from '../../domain/repositories/permission.repository';

import { Permission } from '../../domain/entities/permission.entity';

@Injectable()
export class ListPermissionsUseCase {
  constructor(
    @Inject(PERMISSION_REPOSITORY)
    private readonly permissionRepository: PermissionRepository,
  ) {}

  async execute(input: { page: number; limit: number }): Promise<{
    items: Permission[];
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  }> {
    const offset = (input.page - 1) * input.limit;

    const result = await this.permissionRepository.findMany({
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
