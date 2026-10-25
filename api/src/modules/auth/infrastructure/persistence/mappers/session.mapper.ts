import { Session } from '../../../domain/entities/session.entity';
import { SessionStatus } from '../../../domain/enums/session-status.enum';
import { SessionOrmEntity } from '../entities/session.orm-entity';

export class SessionMapper {
  static toDomain(entity: SessionOrmEntity): Session {
    return Session.create({
      id: entity.id,
      userId: entity.userId,
      deviceId: entity.deviceId,
      status: entity.status as SessionStatus,
      ipAddress: entity.ipAddress,
      userAgent: entity.userAgent,
      country: entity.country,
      expiresAt: entity.expiresAt,
      lastActivityAt: entity.lastActivityAt,
      revokedAt: entity.revokedAt,
      revokeReason: entity.revokeReason,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    });
  }

  static toOrm(domain: Session): SessionOrmEntity {
    const entity = new SessionOrmEntity();

    entity.id = domain.getId();
    entity.userId = domain.getUserId();
    entity.deviceId = domain.getDeviceId();
    entity.status = domain.getStatus();
    entity.ipAddress = domain.getIpAddress();
    entity.userAgent = domain.getUserAgent();
    entity.country = domain.getCountry();
    entity.expiresAt = domain.getExpiresAt();
    entity.lastActivityAt = domain.getLastActivityAt();
    entity.revokedAt = domain.getRevokedAt();
    entity.revokeReason = domain.getRevokeReason();
    entity.createdAt = domain.getCreatedAt();
    entity.updatedAt = domain.getUpdatedAt();

    return entity;
  }
}
