import { Inject, Injectable } from '@nestjs/common';

import {
  UNIT_OF_WORK,
  type UnitOfWork,
} from '../../../../shared/application/transaction/unit-of-work';

export interface LogoutSessionInput {
  sessionId: string;
}

@Injectable()
export class LogoutSessionUseCase {
  constructor(
    @Inject(UNIT_OF_WORK)
    private readonly unitOfWork: UnitOfWork,
  ) {}

  async execute(input: LogoutSessionInput): Promise<void> {
    await this.unitOfWork.execute(async (repositories) => {
      const session = await repositories.sessions.findById(input.sessionId);

      if (!session) {
        return;
      }

      if (!session.isActive()) {
        return;
      }

      await repositories.sessions.revoke(session.getId(), 'logout');

      await repositories.sessionTokens.revokeAllBySessionId(session.getId());
    });
  }
}
