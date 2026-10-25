import { Inject, Injectable } from '@nestjs/common';

import {
  USER_ROLE_REPOSITORY,
  type UserRoleRepository,
} from '../../domain/repositories/user-role.repository';

import { AuthorizationService } from '../services/authorization.service';

import {
  ROLE_REPOSITORY,
  type RoleRepository,
} from '../../domain/repositories/role.repository';

import { RoleNotFoundError } from '../errors/role-not-found.error';
import { ForbiddenError } from '../../../../shared/application/errors/forbidden.error';

@Injectable()
export class RemoveRoleFromUserUseCase {
  constructor(
    @Inject(USER_ROLE_REPOSITORY)
    private readonly userRoleRepository: UserRoleRepository,

    @Inject(ROLE_REPOSITORY)
    private readonly roleRepository: RoleRepository,

    private readonly authorizationService: AuthorizationService,
  ) {}

  async execute(input: {
    actorUserId: string;
    targetUserId: string;
    roleId: string;
  }): Promise<void> {
    const allowed = await this.authorizationService.hasPermission(
      input.actorUserId,
      'users.manage_roles',
    );

    if (!allowed) {
      throw new ForbiddenError();
    }

    const role = await this.roleRepository.findById(input.roleId);

    if (!role) {
      throw new RoleNotFoundError();
    }

    await this.userRoleRepository.remove(input.targetUserId, input.roleId);
  }
}
