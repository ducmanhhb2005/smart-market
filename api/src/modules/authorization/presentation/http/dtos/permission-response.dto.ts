import { Permission } from '../../../domain/entities/permission.entity';

export class PermissionResponseDto {
  id: string;
  code: string;
  resource: string;
  action: string;
  description: string | null;
  createdAt: Date;
  updatedAt: Date;

  static fromDomain(permission: Permission): PermissionResponseDto {
    const response = new PermissionResponseDto();

    response.id = permission.getId();
    response.code = permission.getCode();
    response.resource = permission.getResource();
    response.action = permission.getAction();
    response.description = permission.getDescription();
    response.createdAt = permission.getCreatedAt();
    response.updatedAt = permission.getUpdatedAt();

    return response;
  }
}
