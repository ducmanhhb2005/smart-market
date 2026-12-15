import { IsNull, Repository } from 'typeorm';
import { SessionTokenRepository } from '../../../domain/repositories/session-token.repository';
import { SessionToken } from '../../../domain/entities/session-token.entity';
import { SessionTokenType } from '../../../domain/enums/session-token-type.enum';
import { SessionTokenOrmEntity } from '../entities/session-token.orm-entity';
import { SessionTokenMapper } from '../mappers/session-token.mapper';

export class SessionTokenRepositoryImpl implements SessionTokenRepository {
  constructor(private readonly repository: Repository<SessionTokenOrmEntity>) {}

  async findById(id: string): Promise<SessionToken | null> {
    const entity = await this.repository.findOne({
      where: { id },
    });

    return entity ? SessionTokenMapper.toDomain(entity) : null;
  }

  async findByTokenHash(tokenHash: string): Promise<SessionToken | null> {
    const entity = await this.repository.findOne({
      where: { tokenHash },
    });

    return entity ? SessionTokenMapper.toDomain(entity) : null;
  }

  async findActiveBySessionId(
    sessionId: string,
    type?: SessionTokenType,
  ): Promise<SessionToken[]> {
    const where = {
      sessionId,
      ...(type ? { type } : {}),
      revokedAt: IsNull(),
    };

    const entities = await this.repository.find({
      where,
      order: {
        issuedAt: 'DESC',
      },
    });

    return entities.map((entity) => SessionTokenMapper.toDomain(entity));
  }

  async save(token: SessionToken): Promise<SessionToken> {
    const entity = SessionTokenMapper.toOrm(token);

    const savedEntity = await this.repository.save(entity);

    return SessionTokenMapper.toDomain(savedEntity);
  }

  async consumeForRotation(
    id: string,
    replacedByTokenId: string,
  ): Promise<boolean> {
    const result = await this.repository.update(
      {
        id,
        revokedAt: IsNull(),
      },
      {
        revokedAt: new Date(),
        replacedByTokenId,
      },
    );

    return result.affected === 1;
  }

  async revoke(id: string, replacedByTokenId?: string): Promise<void> {
    await this.repository.update(
      { id },
      {
        revokedAt: new Date(),
        replacedByTokenId: replacedByTokenId ?? null,
      },
    );
  }

  async revokeAllBySessionId(sessionId: string): Promise<void> {
    await this.repository.update(
      {
        sessionId,
        revokedAt: IsNull(),
      },
      {
        revokedAt: new Date(),
      },
    );
  }

  async markReuseDetected(id: string): Promise<void> {
    await this.repository.update(
      { id },
      {
        reuseDetectedAt: new Date(),
      },
    );
  }

  async delete(id: string): Promise<void> {
    await this.repository.softDelete(id);
  }
}
