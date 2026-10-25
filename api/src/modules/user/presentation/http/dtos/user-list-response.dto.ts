import { User } from '../../../domain/entities/user.entity';
import { UserResponseDto } from './user-response.dto';

export class UserListResponseDto {
  items: UserResponseDto[];
  page: number;
  limit: number;
  total: number;
  totalPages: number;

  static fromResult(result: {
    items: User[];
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  }): UserListResponseDto {
    const response = new UserListResponseDto();

    response.items = result.items.map(UserResponseDto.fromDomain);

    response.page = result.page;
    response.limit = result.limit;
    response.total = result.total;
    response.totalPages = result.totalPages;

    return response;
  }
}
