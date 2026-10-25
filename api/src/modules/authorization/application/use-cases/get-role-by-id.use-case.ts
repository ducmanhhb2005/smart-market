import { Inject, Injectable } from '@nestjs/common';

import {
  ROLE_REPOSITORY,
  type RoleRepository,
} from '../../domain/repositories/role.repository';

import { Role } from '../../domain/entities/role.entity';
import { RoleNotFoundError } from '../errors/role-not-found.error';

@Injectable()
export class GetRoleByIdUseCase {
  constructor(
    @Inject(ROLE_REPOSITORY)
    private readonly roleRepository: RoleRepository,
  ) {}

  async execute(input: { roleId: string }): Promise<{ role: Role }> {
    const role = await this.roleRepository.findById(input.roleId);

    if (!role) {
      throw new RoleNotFoundError();
    }

    return {
      role,
    };
  }
}
