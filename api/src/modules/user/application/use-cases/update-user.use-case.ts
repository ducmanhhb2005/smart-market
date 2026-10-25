import { Inject, Injectable } from '@nestjs/common';
import {
  USER_REPOSITORY,
  type UserRepository,
} from '../../domain/repositories/user.repository';
import { User } from '../../domain/entities/user.entity';
import { UserNotFoundError } from '../errors/user-not-found.error';
import { UserAuthorizationService } from '../services/user-authorization.service';
import { ForbiddenError } from '../../../../shared/application/errors/forbidden.error';

@Injectable()
export class UpdateUserUseCase {
  constructor(
    @Inject(USER_REPOSITORY)
    private readonly userRepository: UserRepository,
    private readonly userAuthorizationService: UserAuthorizationService,
  ) {}

  async execute(input: {
    actorUserId: string;
    targetUserId: string;
    username?: string;
  }): Promise<{ user: User }> {
    const allowed = await this.userAuthorizationService.canUpdateUser(
      input.actorUserId,
      input.targetUserId,
    );

    if (!allowed) {
      throw new ForbiddenError();
    }

    const user = await this.userRepository.findById(input.targetUserId);

    if (!user) {
      throw new UserNotFoundError();
    }

    if (input.username !== undefined) {
      user.changeUsername(input.username);
    }

    const savedUser = await this.userRepository.save(user);

    return {
      user: savedUser,
    };
  }
}
