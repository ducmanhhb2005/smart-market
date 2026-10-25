import { Inject, Injectable } from '@nestjs/common';

import {
  UNIT_OF_WORK,
  type UnitOfWork,
} from '../../../../shared/application/transaction/unit-of-work';

import { RoleNotFoundError } from '../errors/role-not-found.error';
import { SystemRoleError } from '../errors/system-role.error';
import { PermissionNotFoundError } from '../errors/permission-not-found';

@Injectable()
export class UpdateRolePermissionsUseCase {
  constructor(
    @Inject(UNIT_OF_WORK)
    private readonly unitOfWork: UnitOfWork,
  ) {}

  async execute(input: {
    roleId: string;
    permissionIds: string[];
  }): Promise<void> {
    const permissionIds = [...new Set(input.permissionIds)];

    await this.unitOfWork.execute(async (repositories) => {
      const role = await repositories.roles.findById(input.roleId);

      if (!role) {
        throw new RoleNotFoundError();
      }

      if (role.isSystemRole()) {
        throw new SystemRoleError();
      }

      for (const permissionId of permissionIds) {
        const permission =
          await repositories.permissions.findById(permissionId);

        if (!permission) {
          throw new PermissionNotFoundError();
        }
      }

      await repositories.rolePermissions.removeAllByRoleId(input.roleId);

      for (const permissionId of permissionIds) {
        await repositories.rolePermissions.assign(input.roleId, permissionId);
      }
    });
  }
}
