import { User } from '../../../domain/entities/user.entity';

export class UserResponseDto {
  id: string;
  email: string;
  username: string | null;
  status: string;
  emailVerified: boolean;
  emailVerifiedAt: Date | null;
  lastLoginAt: Date | null;
  createdAt: Date;
  updatedAt: Date;

  static fromDomain(user: User): UserResponseDto {
    const response = new UserResponseDto();

    response.id = user.getId();
    response.email = user.getEmail();
    response.username = user.getUsername();

    response.status = user.getStatus();

    response.emailVerified = user.isEmailVerified();

    response.emailVerifiedAt = user.getEmailVerifiedAt();

    response.lastLoginAt = user.getLastLoginAt();

    response.createdAt = user.getCreatedAt();

    response.updatedAt = user.getUpdatedAt();

    return response;
  }
}
