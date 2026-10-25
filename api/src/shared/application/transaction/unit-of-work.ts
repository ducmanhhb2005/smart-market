import { DeviceRepository } from '../../../modules/auth/domain/repositories/device.repository';
import { SessionTokenRepository } from '../../../modules/auth/domain/repositories/session-token.repository';
import { SessionRepository } from '../../../modules/auth/domain/repositories/session.repository';
import { PermissionRepository } from '../../../modules/authorization/domain/repositories/permission.repository';
import { RolePermissionRepository } from '../../../modules/authorization/domain/repositories/role-permission.repository';
import { RoleRepository } from '../../../modules/authorization/domain/repositories/role.repository';
import { UserRoleRepository } from '../../../modules/authorization/domain/repositories/user-role.repository';
import { UserProfileRepository } from '../../../modules/user/domain/repositories/user-profile.repository';
import { UserRepository } from '../../../modules/user/domain/repositories/user.repository';

export interface TransactionRepositories {
  users: UserRepository;
  userProfiles: UserProfileRepository;

  roles: RoleRepository;
  permissions: PermissionRepository;

  userRoles: UserRoleRepository;
  rolePermissions: RolePermissionRepository;

  devices: DeviceRepository;
  sessions: SessionRepository;
  sessionTokens: SessionTokenRepository;
}

export const UNIT_OF_WORK = Symbol('UNIT_OF_WORK');

export interface UnitOfWork {
  execute<T>(
    work: (repositories: TransactionRepositories) => Promise<T>,
  ): Promise<T>;
}
