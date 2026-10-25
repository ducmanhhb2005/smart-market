import { Injectable } from '@nestjs/common';
import { AuthorizationService } from './authorization.service';

@Injectable()
export class UserRoleAuthorizationService {
  constructor(private readonly authorizationService: AuthorizationService) {}

  async canManageRoles(
    actorUserId: string,
    targetUserId: string,
  ): Promise<boolean> {
    if (actorUserId === targetUserId) {
      return true;
    }

    return this.authorizationService.hasPermission(
      actorUserId,
      'users.manage_roles',
    );
  }
}
