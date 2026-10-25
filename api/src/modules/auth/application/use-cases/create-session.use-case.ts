import { Inject, Injectable } from '@nestjs/common';
import { Session } from '../../domain/entities/session.entity';
import {
  SESSION_REPOSITORY,
  type SessionRepository,
} from '../../domain/repositories/session.repository';
import { ID_GENERATOR, type IdGenerator } from '../ports/id-generator.port';

export interface CreateSessionInput {
  userId: string;
  deviceId: string;
  expiresAt: Date;
  ipAddress?: string | null;
  userAgent?: string | null;
  country?: string | null;
}

@Injectable()
export class CreateSessionUseCase {
  constructor(
    @Inject(SESSION_REPOSITORY)
    private readonly sessionRepository: SessionRepository,

    @Inject(ID_GENERATOR)
    private readonly idGenerator: IdGenerator,
  ) {}

  async execute(input: CreateSessionInput): Promise<Session> {
    const session = Session.create({
      id: this.idGenerator.generate(),
      userId: input.userId,
      deviceId: input.deviceId,
      expiresAt: input.expiresAt,
      ipAddress: input.ipAddress,
      userAgent: input.userAgent,
      country: input.country,
    });

    return this.sessionRepository.save(session);
  }
}
