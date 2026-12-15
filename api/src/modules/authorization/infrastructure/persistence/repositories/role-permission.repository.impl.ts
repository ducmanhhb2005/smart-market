import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';

import { RolePermissionRepository } from '../../../domain/repositories/role-permission.repository';

import { RolePermissionOrmEntity } from '../entities/role-permission.orm-entity';
import { PermissionOrmEntity } from '../entities/permission.orm-entity';

import { Permission } from '../../../domain/entities/permission.entity';
import { PermissionMapper } from '../mappers/permission.mapper';

@Injectable()
export class RolePermissionRepositoryImpl implements RolePermissionRepository {
  constructor(
    @InjectRepository(RolePermissionOrmEntity)
    private readonly repository: Repository<RolePermissionOrmEntity>,

    @InjectRepository(PermissionOrmEntity)
    private readonly permissionRepository: Repository<PermissionOrmEntity>,
  ) {}

  async findPermissionsByRoleId(roleId: string): Promise<Permission[]> {
    const entities = await this.permissionRepository
      .createQueryBuilder('permission')
      .innerJoin(
        RolePermissionOrmEntity,
        'rolePermission',
        'rolePermission.permission_id = permission.id',
      )
      .where('rolePermission.role_id = :roleId', { roleId })
      .orderBy('permission.resource', 'ASC')
      .addOrderBy('permission.action', 'ASC')
      .getMany();

    return entities.map((entity) => PermissionMapper.toDomain(entity));
  }

  async exists(roleId: string, permissionId: string): Promise<boolean> {
    const count = await this.repository.count({
      where: {
        roleId,
        permissionId,
      },
    });

    return count > 0;
  }

  async assign(roleId: string, permissionId: string): Promise<void> {
    await this.repository.insert({
      roleId,
      permissionId,
    });
  }

  async remove(roleId: string, permissionId: string): Promise<void> {
    await this.repository.delete({
      roleId,
      permissionId,
    });
  }

  async removeAllByRoleId(roleId: string): Promise<void> {
    await this.repository.delete({
      roleId,
    });
  }
}
