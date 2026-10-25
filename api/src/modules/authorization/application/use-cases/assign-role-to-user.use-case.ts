import { Inject, Injectable } from '@nestjs/common';

import {
  USER_ROLE_REPOSITORY,
  type UserRoleRepository,
} from '../../domain/repositories/user-role.repository';

import {
  ROLE_REPOSITORY,
  type RoleRepository,
} from '../../domain/repositories/role.repository';

import {
  USER_REPOSITORY,
  type UserRepository,
} from '../../../user/domain/repositories/user.repository';

import { UserNotFoundError } from '../../../user/application/errors/user-not-found.error';
import { RoleNotFoundError } from '../errors/role-not-found.error';
import { ConflictError } from '../../../../shared/application/errors/conflict.error';
import { ForbiddenError } from '../../../../shared/application/errors/forbidden.error';

import { AuthorizationService } from '../services/authorization.service';

@Injectable()
export class AssignRoleToUserUseCase {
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

    const exists = await this.userRoleRepository.exists(
      input.targetUserId,
      input.roleId,
    );

    if (exists) {
      throw new ConflictError('Role is already assigned to this user');
    }

    await this.userRoleRepository.assign(input.targetUserId, input.roleId);
  }
}
