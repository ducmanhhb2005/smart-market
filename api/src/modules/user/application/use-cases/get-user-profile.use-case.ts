import { Inject, Injectable } from '@nestjs/common';
import {
  USER_PROFILE_REPOSITORY,
  type UserProfileRepository,
} from '../../domain/repositories/user-profile.repository';
import { UserProfile } from '../../domain/entities/user-profile.entity';
import { UserAuthorizationService } from '../services/user-authorization.service';
import { ForbiddenError } from '../../../../shared/application/errors/forbidden.error';
import { UserProfileNotFoundError } from '../errors/user-profile-not-found.error';

@Injectable()
export class GetUserProfileUseCase {
  constructor(
    @Inject(USER_PROFILE_REPOSITORY)
    private readonly userProfileRepository: UserProfileRepository,
    private readonly userAuthorizationService: UserAuthorizationService,
  ) {}

  async execute(input: {
    actorUserId: string;
    targetUserId: string;
  }): Promise<{ profile: UserProfile }> {
    const allowed = await this.userAuthorizationService.canReadUser(
      input.actorUserId,
      input.targetUserId,
    );

    if (!allowed) {
      throw new ForbiddenError();
    }

    const profile = await this.userProfileRepository.findByUserId(
      input.targetUserId,
    );

    if (!profile) {
      throw new UserProfileNotFoundError();
    }

    return {
      profile,
    };
  }
}
