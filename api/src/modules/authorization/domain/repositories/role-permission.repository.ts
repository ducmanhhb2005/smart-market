import { Permission } from '../entities/permission.entity';

export const ROLE_PERMISSION_REPOSITORY = Symbol('ROLE_PERMISSION_REPOSITORY');

export interface RolePermissionRepository {
  findPermissionsByRoleId(roleId: string): Promise<Permission[]>;

  exists(roleId: string, permissionId: string): Promise<boolean>;

  assign(roleId: string, permissionId: string): Promise<void>;

  remove(roleId: string, permissionId: string): Promise<void>;

  removeAllByRoleId(roleId: string): Promise<void>;
}
