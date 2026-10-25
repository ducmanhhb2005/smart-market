import { Inject, Injectable } from '@nestjs/common';

import {
  PERMISSION_REPOSITORY,
  type PermissionRepository,
} from '../../domain/repositories/permission.repository';

import { Permission } from '../../domain/entities/permission.entity';
import { PermissionNotFoundError } from '../errors/permission-not-found';

@Injectable()
export class GetPermissionByIdUseCase {
  constructor(
    @Inject(PERMISSION_REPOSITORY)
    private readonly permissionRepository: PermissionRepository,
  ) {}

  async execute(input: {
    permissionId: string;
  }): Promise<{ permission: Permission }> {
    const permission = await this.permissionRepository.findById(
      input.permissionId,
    );

    if (!permission) {
      throw new PermissionNotFoundError();
    }

    return {
      permission,
    };
  }
}
