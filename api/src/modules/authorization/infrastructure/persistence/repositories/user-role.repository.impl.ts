import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';

import { UserRoleRepository } from '../../../domain/repositories/user-role.repository';
import { UserRoleOrmEntity } from '../entities/user-role.orm-entity';
import { RoleOrmEntity } from '../entities/role.orm-entity';
import { RoleMapper } from '../mappers/role.mapper';
import { Role } from '../../../domain/entities/role.entity';

@Injectable()
export class UserRoleRepositoryImpl implements UserRoleRepository {
  constructor(
    @InjectRepository(UserRoleOrmEntity)
    private readonly repository: Repository<UserRoleOrmEntity>,

    @InjectRepository(RoleOrmEntity)
    private readonly roleRepository: Repository<RoleOrmEntity>,
  ) {}

  async assign(userId: string, roleId: string): Promise<void> {
    await this.repository.insert({
      userId,
      roleId,
    });
  }

  async exists(userId: string, roleId: string): Promise<boolean> {
    const count = await this.repository.count({
      where: {
        userId,
        roleId,
      },
    });

    return count > 0;
  }

  async findRolesByUserId(userId: string): Promise<Role[]> {
    const entities = await this.roleRepository
      .createQueryBuilder('role')
      .innerJoin(UserRoleOrmEntity, 'userRole', 'userRole.role_id = role.id')
      .where('userRole.user_id = :userId', {
        userId,
      })
      .orderBy('role.created_at', 'ASC')
      .getMany();

    return entities.map((entity) => RoleMapper.toDomain(entity));
  }

  async remove(userId: string, roleId: string): Promise<void> {
    await this.repository.delete({
      userId,
      roleId,
    });
  }
}
