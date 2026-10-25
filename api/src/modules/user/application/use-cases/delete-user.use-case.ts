import { Inject, Injectable } from '@nestjs/common';
import {
  UNIT_OF_WORK,
  type UnitOfWork,
} from '../../../../shared/application/transaction/unit-of-work';
import { UserRepository } from '../../domain/repositories/user.repository';
import { USER_REPOSITORY } from '../../domain/repositories/user.repository';
import { UserNotFoundError } from '../errors/user-not-found.error';
import { UserAuthorizationService } from '../services/user-authorization.service';
import { ForbiddenError } from '../../../../shared/application/errors/forbidden.error';

@Injectable()
export class DeleteUserUseCase {
  constructor(
    @Inject(UNIT_OF_WORK)
    private readonly unitOfWork: UnitOfWork,
    private readonly userAuthorizationService: UserAuthorizationService,
  ) {}

  async execute(input: {
    actorUserId: string;
    targetUserId: string;
  }): Promise<void> {
    const allowed = await this.userAuthorizationService.canDeleteUser(
      input.actorUserId,
      input.targetUserId,
    );

    if (!allowed) {
      throw new ForbiddenError();
    }

    await this.unitOfWork.execute(async (repositories) => {
      const user = await repositories.users.findById(input.targetUserId);

      if (!user) {
        throw new UserNotFoundError();
      }

      const sessions = await repositories.sessions.findActiveByUserId(
        input.targetUserId,
      );

      for (const session of sessions) {
        await repositories.sessionTokens.revokeAllBySessionId(session.getId());
      }

      await repositories.sessions.revokeAllByUserId(
        input.targetUserId,
        'user_deleted',
      );

      const devices = await repositories.devices.findByUserId(
        input.targetUserId,
      );

      for (const device of devices) {
        device.revoke();
        await repositories.devices.save(device);
      }

      await repositories.users.delete(input.targetUserId);
    });
  }
}
