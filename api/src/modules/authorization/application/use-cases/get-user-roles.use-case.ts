import { Inject, Injectable } from '@nestjs/common';

import {
  USER_ROLE_REPOSITORY,
  type UserRoleRepository,
} from '../../domain/repositories/user-role.repository';

import { ForbiddenError } from '../../../../shared/application/errors/forbidden.error';
import { Role } from '../../domain/entities/role.entity';
import { UserRoleAuthorizationService } from '../services/user-role-authorization.service';

@Injectable()
export class GetUserRolesUseCase {
  constructor(
    @Inject(USER_ROLE_REPOSITORY)
    private readonly userRoleRepository: UserRoleRepository,

    private readonly authorizationService: UserRoleAuthorizationService,
  ) {}

  async execute(input: {
    actorUserId: string;
    targetUserId: string;
  }): Promise<{ roles: Role[] }> {
    const allowed = await this.authorizationService.canManageRoles(
      input.actorUserId,
      input.targetUserId,
    );

    if (!allowed) {
      throw new ForbiddenError();
    }

    const roles = await this.userRoleRepository.findRolesByUserId(
      input.targetUserId,
    );

    return {
      roles,
    };
  }
}
