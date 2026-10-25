import { Role } from '../../../domain/entities/role.entity';

export class RoleResponseDto {
  id: string;
  code: string;
  name: string;
  description: string | null;
  isSystem: boolean;
  createdAt: Date;
  updatedAt: Date;

  static fromDomain(role: Role): RoleResponseDto {
    const response = new RoleResponseDto();

    response.id = role.getId();
    response.code = role.getCode();
    response.name = role.getName();
    response.description = role.getDescription();
    response.isSystem = role.isSystemRole();
    response.createdAt = role.getCreatedAt();
    response.updatedAt = role.getUpdatedAt();

    return response;
  }
}
