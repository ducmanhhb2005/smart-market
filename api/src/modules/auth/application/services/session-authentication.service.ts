import { Inject, Injectable } from '@nestjs/common';

import {
  SESSION_REPOSITORY,
  type SessionRepository,
} from '../../domain/repositories/session.repository';

import { InvalidAccessTokenError } from '../errors/invalid-access-token.error';

@Injectable()
export class SessionAuthenticationService {
  constructor(
    @Inject(SESSION_REPOSITORY)
    private readonly sessionRepository: SessionRepository,
  ) {}

  async validateSession(sessionId: string, userId: string): Promise<void> {
    const session = await this.sessionRepository.findById(sessionId);

    if (!session) {
      throw new InvalidAccessTokenError();
    }

    if (session.getUserId() !== userId) {
      throw new InvalidAccessTokenError();
    }

    if (!session.isActive()) {
      throw new InvalidAccessTokenError();
    }

    if (session.isExpired()) {
      throw new InvalidAccessTokenError();
    }
  }
}
