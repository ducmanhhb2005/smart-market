import { Inject, Injectable } from '@nestjs/common';

import {
  ROLE_REPOSITORY,
  type RoleRepository,
} from '../../domain/repositories/role.repository';

import { Role } from '../../domain/entities/role.entity';
import { RoleNotFoundError } from '../errors/role-not-found.error';
import { SystemRoleError } from '../errors/system-role.error';

@Injectable()
export class UpdateRoleUseCase {
  constructor(
    @Inject(ROLE_REPOSITORY)
    private readonly roleRepository: RoleRepository,
  ) {}

  async execute(input: {
    roleId: string;
    name?: string;
    description?: string | null;
  }): Promise<{ role: Role }> {
    const role = await this.roleRepository.findById(input.roleId);

    if (!role) {
      throw new RoleNotFoundError();
    }

    if (role.isSystemRole()) {
      throw new SystemRoleError();
    }

    if (input.name !== undefined) {
      role.updateName(input.name);
    }

    if (input.description !== undefined) {
      role.updateDescription(input.description);
    }

    const savedRole = await this.roleRepository.save(role);

    return {
      role: savedRole,
    };
  }
}
