import { Role } from '../../../domain/entities/role.entity';
import { RoleResponseDto } from './role-response.dto';

export class UserRoleResponseDto {
  roles: RoleResponseDto[];

  static fromDomain(roles: Role[]): UserRoleResponseDto {
    const response = new UserRoleResponseDto();

    response.roles = roles.map((item) => RoleResponseDto.fromDomain(item));

    return response;
  }
}
