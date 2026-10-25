import { Injectable } from '@nestjs/common';
import { AuthorizationService } from '../../../authorization/application/services/authorization.service';

@Injectable()
export class UserAuthorizationService {
  constructor(private readonly authorizationService: AuthorizationService) {}

  async canReadUser(
    actorUserId: string,
    targetUserId: string,
  ): Promise<boolean> {
    if (actorUserId === targetUserId) {
      return true;
    }

    return this.authorizationService.hasPermission(actorUserId, 'users.read');
  }

  async canUpdateUser(
    actorUserId: string,
    targetUserId: string,
  ): Promise<boolean> {
    if (actorUserId === targetUserId) {
      return true;
    }

    return this.authorizationService.hasPermission(actorUserId, 'users.update');
  }

  async canDeleteUser(
    actorUserId: string,
    targetUserId: string,
  ): Promise<boolean> {
    if (actorUserId === targetUserId) {
      return true;
    }

    return this.authorizationService.hasPermission(actorUserId, 'users.delete');
  }
}
