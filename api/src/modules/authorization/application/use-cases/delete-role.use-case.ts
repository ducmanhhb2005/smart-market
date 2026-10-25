import { Inject, Injectable } from '@nestjs/common';

import {
  ROLE_REPOSITORY,
  type RoleRepository,
} from '../../domain/repositories/role.repository';

import { RoleNotFoundError } from '../errors/role-not-found.error';
import { SystemRoleError } from '../errors/system-role.error';

@Injectable()
export class DeleteRoleUseCase {
  constructor(
    @Inject(ROLE_REPOSITORY)
    private readonly roleRepository: RoleRepository,
  ) {}

  async execute(input: { roleId: string }): Promise<void> {
    const role = await this.roleRepository.findById(input.roleId);

    if (!role) {
      throw new RoleNotFoundError();
    }

    if (role.isSystemRole()) {
      throw new SystemRoleError();
    }

    await this.roleRepository.delete(input.roleId);
  }
}
