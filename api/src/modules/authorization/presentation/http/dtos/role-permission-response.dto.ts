import { Permission } from '../../../domain/entities/permission.entity';
import { PermissionResponseDto } from './permission-response.dto';

export class RolePermissionResponseDto {
  permissions: PermissionResponseDto[];

  static fromDomain(permissions: Permission[]): RolePermissionResponseDto {
    const response = new RolePermissionResponseDto();

    response.permissions = permissions.map(
      (item) => PermissionResponseDto.fromDomain(item),
    );

    return response;
  }
}
