import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';

import {
  TransactionRepositories,
  UnitOfWork,
} from '../../application/transaction/unit-of-work';

import { RoleRepositoryImpl } from '../../../modules/authorization/infrastructure/persistence/repositories/role.repository.impl';
import { UserRoleRepositoryImpl } from '../../../modules/authorization/infrastructure/persistence/repositories/user-role.repository.impl';

import { RoleOrmEntity } from '../../../modules/authorization/infrastructure/persistence/entities/role.orm-entity';
import { UserRoleOrmEntity } from '../../../modules/authorization/infrastructure/persistence/entities/user-role.orm-entity';
import { UserRepositoryImpl } from '../../../modules/user/infrastructure/persistence/repositories/user.repository.impl';
import { UserOrmEntity } from '../../../modules/user/infrastructure/persistence/entities/user.orm-entity';
import { UserProfileRepositoryImpl } from '../../../modules/user/infrastructure/persistence/repositories/user-profile.repository.impl';
import { UserProfileOrmEntity } from '../../../modules/user/infrastructure/persistence/entities/user-profile.orm-entity';
import { DeviceRepositoryImpl } from '../../../modules/auth/infrastructure/persistence/repositories/device.repository.impl';
import { DeviceOrmEntity } from '../../../modules/auth/infrastructure/persistence/entities/device.orm-entity';
import { SessionRepositoryImpl } from '../../../modules/auth/infrastructure/persistence/repositories/session.repository.impl';
import { SessionOrmEntity } from '../../../modules/auth/infrastructure/persistence/entities/session.orm-entity';
import { SessionTokenRepositoryImpl } from '../../../modules/auth/infrastructure/persistence/repositories/session-token.repository.impl';
import { SessionTokenOrmEntity } from '../../../modules/auth/infrastructure/persistence/entities/session-token.orm-entity';
import { RolePermissionRepositoryImpl } from '../../../modules/authorization/infrastructure/persistence/repositories/role-permission.repository.impl';
import { RolePermissionOrmEntity } from '../../../modules/authorization/infrastructure/persistence/entities/role-permission.orm-entity';
import { PermissionOrmEntity } from '../../../modules/authorization/infrastructure/persistence/entities/permission.orm-entity';
import { PermissionRepositoryImpl } from '../../../modules/authorization/infrastructure/persistence/repositories/permission.repository.impl';

@Injectable()
export class TypeOrmUnitOfWork implements UnitOfWork {
  constructor(private readonly dataSource: DataSource) {}

  async execute<T>(
    work: (repositories: TransactionRepositories) => Promise<T>,
  ): Promise<T> {
    const queryRunner = this.dataSource.createQueryRunner();

    await queryRunner.connect();
    await queryRunner.startTransaction();

    try {
      const repositories: TransactionRepositories = {
        users: new UserRepositoryImpl(
          queryRunner.manager.getRepository(UserOrmEntity),
        ),

        userProfiles: new UserProfileRepositoryImpl(
          queryRunner.manager.getRepository(UserProfileOrmEntity),
        ),

        roles: new RoleRepositoryImpl(
          queryRunner.manager.getRepository(RoleOrmEntity),
        ),

        userRoles: new UserRoleRepositoryImpl(
          queryRunner.manager.getRepository(UserRoleOrmEntity),
          queryRunner.manager.getRepository(RoleOrmEntity),
        ),

        rolePermissions: new RolePermissionRepositoryImpl(
          queryRunner.manager.getRepository(RolePermissionOrmEntity),
          queryRunner.manager.getRepository(PermissionOrmEntity),
        ),

        permissions: new PermissionRepositoryImpl(
          queryRunner.manager.getRepository(PermissionOrmEntity),
        ),

        devices: new DeviceRepositoryImpl(
          queryRunner.manager.getRepository(DeviceOrmEntity),
        ),
        sessions: new SessionRepositoryImpl(
          queryRunner.manager.getRepository(SessionOrmEntity),
        ),
        sessionTokens: new SessionTokenRepositoryImpl(
          queryRunner.manager.getRepository(SessionTokenOrmEntity),
        ),
      };

      const result = await work(repositories);

      await queryRunner.commitTransaction();

      return result;
    } catch (error) {
      await queryRunner.rollbackTransaction();
      throw error;
    } finally {
      await queryRunner.release();
    }
  }
}
