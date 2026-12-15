import { Permission } from '../../../domain/entities/permission.entity';
import { PermissionResponseDto } from './permission-response.dto';

export class PermissionListResponseDto {
  items: PermissionResponseDto[];
  page: number;
  limit: number;
  total: number;
  totalPages: number;

  static fromResult(result: {
    items: Permission[];
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  }): PermissionListResponseDto {
    const response = new PermissionListResponseDto();

    response.items = result.items.map(
      (item) => PermissionResponseDto.fromDomain(item),
    );

    response.page = result.page;
    response.limit = result.limit;
    response.total = result.total;
    response.totalPages = result.totalPages;

    return response;
  }
}
