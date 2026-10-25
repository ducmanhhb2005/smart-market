import { Inject, Injectable } from '@nestjs/common';

import {
  AUTHORIZATION_REPOSITORY,
  type AuthorizationRepository,
} from '../../domain/repositories/authorization.repository';

@Injectable()
export class AuthorizationService {
  constructor(
    @Inject(AUTHORIZATION_REPOSITORY)
    private readonly authorizationRepository: AuthorizationRepository,
  ) {}

  async hasPermission(
    userId: string,
    permissionCode: string,
  ): Promise<boolean> {
    return this.authorizationRepository.userHasPermission(
      userId,
      permissionCode,
    );
  }
}
