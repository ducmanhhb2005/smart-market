import { User } from '../../../user/domain/entities/user.entity';

export class RegisterResponseDto {
  id: string;
  email: string;
  username: string | null;
  status: string;
  emailVerified: boolean;
  createdAt: Date;

  static fromDomain(user: User): RegisterResponseDto {
    const response = new RegisterResponseDto();

    response.id = user.getId();
    response.email = user.getEmail();
    response.username = user.getUsername();
    response.status = user.getStatus();
    response.emailVerified = user.isEmailVerified();
    response.createdAt = user.getCreatedAt();

    return response;
  }
}
