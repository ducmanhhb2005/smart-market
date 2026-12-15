import { Repository } from 'typeorm';
import { SessionRepository } from '../../../domain/repositories/session.repository';
import { Session } from '../../../domain/entities/session.entity';
import { SessionOrmEntity } from '../entities/session.orm-entity';
import { SessionMapper } from '../mappers/session.mapper';
import { SessionStatus } from '../../../domain/enums/session-status.enum';

export class SessionRepositoryImpl implements SessionRepository {
  constructor(private readonly repository: Repository<SessionOrmEntity>) {}

  async findById(id: string): Promise<Session | null> {
    const entity = await this.repository.findOne({
      where: { id },
    });

    return entity ? SessionMapper.toDomain(entity) : null;
  }

  async findByUserId(userId: string): Promise<Session[]> {
    const entities = await this.repository.find({
      where: { userId },
      order: {
        lastActivityAt: 'DESC',
      },
    });

    return entities.map((entity) => SessionMapper.toDomain(entity));
  }

  async findActiveByUserId(userId: string): Promise<Session[]> {
    const entities = await this.repository.find({
      where: {
        userId,
        status: SessionStatus.ACTIVE,
      },
      order: {
        lastActivityAt: 'DESC',
      },
    });

    return entities.map((entity) => SessionMapper.toDomain(entity));
  }

  async findActiveByDeviceId(deviceId: string): Promise<Session[]> {
    const entities = await this.repository.find({
      where: {
        deviceId,
        status: SessionStatus.ACTIVE,
      },
      order: {
        lastActivityAt: 'DESC',
      },
    });

    return entities.map((entity) => SessionMapper.toDomain(entity));
  }

  async save(session: Session): Promise<Session> {
    const entity = SessionMapper.toOrm(session);

    const savedEntity = await this.repository.save(entity);

    return SessionMapper.toDomain(savedEntity);
  }

  async revoke(id: string, reason?: string): Promise<void> {
    await this.repository.update(
      { id },
      {
        status: SessionStatus.REVOKED,
        revokedAt: new Date(),
        revokeReason: reason ?? null,
      },
    );
  }

  async revokeAllByUserId(userId: string, reason?: string): Promise<void> {
    await this.repository.update(
      {
        userId,
        status: SessionStatus.ACTIVE,
      },
      {
        status: SessionStatus.REVOKED,
        revokedAt: new Date(),
        revokeReason: reason ?? null,
      },
    );
  }

  async delete(id: string): Promise<void> {
    await this.repository.softDelete(id);
  }
}
