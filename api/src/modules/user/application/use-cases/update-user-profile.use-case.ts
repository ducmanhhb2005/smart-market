import { Inject, Injectable } from '@nestjs/common';
import {
  USER_PROFILE_REPOSITORY,
  type UserProfileRepository,
} from '../../domain/repositories/user-profile.repository';
import { UserProfile } from '../../domain/entities/user-profile.entity';
import { UserProfileNotFoundError } from '../errors/user-profile-not-found.error';
import { UserAuthorizationService } from '../services/user-authorization.service';
import { ForbiddenError } from '../../../../shared/application/errors/forbidden.error';

@Injectable()
export class UpdateUserProfileUseCase {
  constructor(
    @Inject(USER_PROFILE_REPOSITORY)
    private readonly userProfileRepository: UserProfileRepository,
    private readonly userAuthorizationService: UserAuthorizationService,
  ) {}

  async execute(input: {
    actorUserId: string;
    targetUserId: string;
    firstName?: string | null;
    lastName?: string | null;
    displayName?: string | null;
    avatarUrl?: string | null;
    phone?: string | null;
    timezone?: string | null;
    locale?: string | null;
    dateOfBirth?: string | null;
    gender?: string | null;
  }): Promise<{ profile: UserProfile }> {
    const allowed = await this.userAuthorizationService.canUpdateUser(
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

    profile.updateProfile({
      firstName: input.firstName,
      lastName: input.lastName,
      displayName: input.displayName,
      avatarUrl: input.avatarUrl,
      phone: input.phone,
      timezone: input.timezone,
      locale: input.locale,
      dateOfBirth: input.dateOfBirth,
      gender: input.gender,
    });

    const savedProfile = await this.userProfileRepository.save(profile);

    return {
      profile: savedProfile,
    };
  }
}
