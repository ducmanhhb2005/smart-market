import { Inject, Injectable } from '@nestjs/common';

import {
  ROLE_PERMISSION_REPOSITORY,
  type RolePermissionRepository,
} from '../../domain/repositories/role-permission.repository';

import {
  ROLE_REPOSITORY,
  type RoleRepository,
} from '../../domain/repositories/role.repository';

import { RoleNotFoundError } from '../errors/role-not-found.error';
import { Permission } from '../../domain/entities/permission.entity';

@Injectable()
export class GetRolePermissionsUseCase {
  constructor(
    @Inject(ROLE_PERMISSION_REPOSITORY)
    private readonly rolePermissionRepository: RolePermissionRepository,

    @Inject(ROLE_REPOSITORY)
    private readonly roleRepository: RoleRepository,
  ) {}

  async execute(input: { roleId: string }): Promise<{
    permissions: Permission[];
  }> {
    const role = await this.roleRepository.findById(input.roleId);

    if (!role) {
      throw new RoleNotFoundError();
    }

    const permissions =
      await this.rolePermissionRepository.findPermissionsByRoleId(input.roleId);

    return {
      permissions,
    };
  }
}
