import { SessionToken } from '../../../domain/entities/session-token.entity';
import { SessionTokenType } from '../../../domain/enums/session-token-type.enum';
import { SessionTokenOrmEntity } from '../entities/session-token.orm-entity';

export class SessionTokenMapper {
  static toDomain(entity: SessionTokenOrmEntity): SessionToken {
    return SessionToken.create({
      id: entity.id,
      sessionId: entity.sessionId,
      tokenHash: entity.tokenHash,
      type: entity.type as SessionTokenType,
      expiresAt: entity.expiresAt,
      issuedAt: entity.issuedAt,
      revokedAt: entity.revokedAt,
      replacedByTokenId: entity.replacedByTokenId,
      reuseDetectedAt: entity.reuseDetectedAt,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    });
  }

  static toOrm(domain: SessionToken): SessionTokenOrmEntity {
    const entity = new SessionTokenOrmEntity();

    entity.id = domain.getId();
    entity.sessionId = domain.getSessionId();
    entity.tokenHash = domain.getTokenHash();
    entity.type = domain.getType();
    entity.expiresAt = domain.getExpiresAt();
    entity.issuedAt = domain.getIssuedAt();
    entity.revokedAt = domain.getRevokedAt();
    entity.replacedByTokenId = domain.getReplacedByTokenId();
    entity.reuseDetectedAt = domain.getReuseDetectedAt();
    entity.createdAt = domain.getCreatedAt();
    entity.updatedAt = domain.getUpdatedAt();

    return entity;
  }
}
