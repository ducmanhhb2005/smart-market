import { User } from '../../../domain/entities/user.entity';
import { UserStatus } from '../../../domain/enums/user-status.enum';
import { UserOrmEntity } from '../entities/user.orm-entity';

export class UserMapper {
  static toDomain(entity: UserOrmEntity): User {
    return User.reconstitute({
      id: entity.id,
      email: entity.email,
      username: entity.username,
      passwordHash: entity.passwordHash,
      status: entity.status as UserStatus,
      emailVerified: entity.emailVerified,
      emailVerifiedAt: entity.emailVerifiedAt,
      lastLoginAt: entity.lastLoginAt,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    });
  }

  static toOrm(user: User): UserOrmEntity {
    const entity = new UserOrmEntity();

    entity.id = user.getId();
    entity.email = user.getEmail();
    entity.username = user.getUsername();
    entity.passwordHash = user.getPasswordHash();
    entity.status = user.getStatus();
    entity.emailVerified = user.isEmailVerified();
    entity.emailVerifiedAt = user.getEmailVerifiedAt();
    entity.lastLoginAt = user.getLastLoginAt();

    return entity;
  }
}
