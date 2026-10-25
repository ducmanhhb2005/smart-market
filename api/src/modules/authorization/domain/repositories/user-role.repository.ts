import { Role } from '../entities/role.entity';

export const USER_ROLE_REPOSITORY = Symbol('USER_ROLE_REPOSITORY');

export interface UserRoleRepository {
  assign(userId: string, roleId: string): Promise<void>;

  exists(userId: string, roleId: string): Promise<boolean>;

  findRolesByUserId(userId: string): Promise<Role[]>;

  remove(userId: string, roleId: string): Promise<void>;
}
