import { UserProfile } from '../../../domain/entities/user-profile.entity';
import { UserProfileOrmEntity } from '../entities/user-profile.orm-entity';

export class UserProfileMapper {
  static toDomain(entity: UserProfileOrmEntity): UserProfile {
    return UserProfile.create({
      id: entity.id,
      userId: entity.userId,
      firstName: entity.firstName,
      lastName: entity.lastName,
      displayName: entity.displayName,
      avatarUrl: entity.avatarUrl,
      phone: entity.phone,
      timezone: entity.timezone,
      locale: entity.locale,
      dateOfBirth: entity.dateOfBirth,
      gender: entity.gender,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    });
  }

  static toOrm(profile: UserProfile): UserProfileOrmEntity {
    const entity = new UserProfileOrmEntity();

    entity.id = profile.getId();
    entity.userId = profile.getUserId();
    entity.firstName = profile.getFirstName();
    entity.lastName = profile.getLastName();
    entity.displayName = profile.getDisplayName();
    entity.avatarUrl = profile.getAvatarUrl();
    entity.phone = profile.getPhone();
    entity.timezone = profile.getTimezone();
    entity.locale = profile.getLocale();
    entity.dateOfBirth = profile.getDateOfBirth();
    entity.gender = profile.getGender();

    return entity;
  }
}
