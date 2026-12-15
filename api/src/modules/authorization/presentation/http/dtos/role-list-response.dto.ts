import { Role } from '../../../domain/entities/role.entity';
import { RoleResponseDto } from './role-response.dto';

export class RoleListResponseDto {
  items: RoleResponseDto[];
  page: number;
  limit: number;
  total: number;
  totalPages: number;

  static fromResult(result: {
    items: Role[];
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  }): RoleListResponseDto {
    const response = new RoleListResponseDto();

    response.items = result.items.map(
      (item) => RoleResponseDto.fromDomain(item),
    );

    response.page = result.page;
    response.limit = result.limit;
    response.total = result.total;
    response.totalPages = result.totalPages;

    return response;
  }
}
