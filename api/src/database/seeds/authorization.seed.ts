import { DataSource } from 'typeorm';
import { randomUUID } from 'crypto';

const permissions = [
  {
    code: 'market.admin',
    resource: 'market',
    action: 'admin',
    description: 'Manage Smart Market accounts, catalog and activity',
  },
  {
    code: 'users.read',
    resource: 'users',
    action: 'read',
    description: 'Read users',
  },
  {
    code: 'users.create',
    resource: 'users',
    action: 'create',
    description: 'Create users',
  },
  {
    code: 'users.update',
    resource: 'users',
    action: 'update',
    description: 'Update users',
  },
  {
    code: 'users.delete',
    resource: 'users',
    action: 'delete',
    description: 'Delete users',
  },
  {
    code: 'users.manage_roles',
    resource: 'users',
    action: 'manage_roles',
    description: 'Manage user roles',
  },
  {
    code: 'roles.read',
    resource: 'roles',
    action: 'read',
  },
  {
    code: 'roles.create',
    resource: 'roles',
    action: 'create',
  },
  {
    code: 'roles.update',
    resource: 'roles',
    action: 'update',
  },
  {
    code: 'roles.delete',
    resource: 'roles',
    action: 'delete',
  },
  {
    code: 'sessions.read',
    resource: 'sessions',
    action: 'read',
    description: 'Read sessions',
  },
  {
    code: 'sessions.revoke',
    resource: 'sessions',
    action: 'revoke',
    description: 'Revoke sessions',
  },
  {
    code: 'audit_logs.read',
    resource: 'audit_logs',
    action: 'read',
    description: 'Read audit logs',
  },
];

const roles = [
  {
    code: 'user',
    name: 'User',
    description: 'Default application user',
    isSystem: true,
  },
  {
    code: 'admin',
    name: 'Administrator',
    description: 'System administrator',
    isSystem: true,
  },
];

export async function seedAuthorization(dataSource: DataSource): Promise<void> {
  const permissionRepository = dataSource.getRepository('permissions');

  const roleRepository = dataSource.getRepository('roles');

  const rolePermissionRepository = dataSource.getRepository('role_permissions');

  for (const permission of permissions) {
    await permissionRepository
      .createQueryBuilder()
      .insert()
      .values({ id: randomUUID(), ...permission })
      .orUpdate(['resource', 'action', 'description'], ['code'])
      .execute();
  }

  for (const role of roles) {
    await roleRepository
      .createQueryBuilder()
      .insert()
      .values({ id: randomUUID(), ...role })
      .orUpdate(['name', 'description', 'is_system'], ['code'])
      .execute();
  }

  const userRole = await roleRepository.findOne({
    where: {
      code: 'user',
    },
  });

  const adminRole = await roleRepository.findOne({
    where: {
      code: 'admin',
    },
  });

  if (!userRole || !adminRole) {
    throw new Error('Required authorization roles were not created');
  }

  const allPermissions = await permissionRepository.find();

  const userPermissions = allPermissions.filter((permission) =>
    ['users.read', 'sessions.read'].includes(permission.code),
  );

  const adminPermissions = allPermissions;

  for (const permission of userPermissions) {
    await rolePermissionRepository.upsert(
      {
        roleId: userRole.id,
        permissionId: permission.id,
      },
      ['roleId', 'permissionId'],
    );
  }

  for (const permission of adminPermissions) {
    await rolePermissionRepository.upsert(
      {
        roleId: adminRole.id,
        permissionId: permission.id,
      },
      ['roleId', 'permissionId'],
    );
  }
}
