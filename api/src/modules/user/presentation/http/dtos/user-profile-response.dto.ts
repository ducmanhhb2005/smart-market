import { UserProfile } from '../../../domain/entities/user-profile.entity';

export class UserProfileResponseDto {
  userId: string;
  firstName: string | null;
  lastName: string | null;
  displayName: string | null;
  avatarUrl: string | null;
  phone: string | null;
  timezone: string | null;
  locale: string | null;
  dateOfBirth: string | null;
  gender: string | null;
  createdAt: Date;
  updatedAt: Date;

  static fromDomain(profile: UserProfile): UserProfileResponseDto {
    const response = new UserProfileResponseDto();

    response.userId = profile.getUserId();
    response.firstName = profile.getFirstName();
    response.lastName = profile.getLastName();
    response.displayName = profile.getDisplayName();
    response.avatarUrl = profile.getAvatarUrl();
    response.phone = profile.getPhone();
    response.timezone = profile.getTimezone();
    response.locale = profile.getLocale();
    response.dateOfBirth = profile.getDateOfBirth();
    response.gender = profile.getGender();
    response.createdAt = profile.getCreatedAt();
    response.updatedAt = profile.getUpdatedAt();

    return response;
  }
}
