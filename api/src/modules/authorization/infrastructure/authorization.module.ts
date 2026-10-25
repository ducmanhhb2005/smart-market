import { forwardRef, Module } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { ROLE_REPOSITORY } from '../domain/repositories/role.repository';
import { RoleOrmEntity } from './persistence/entities/role.orm-entity';
import { RoleRepositoryImpl } from './persistence/repositories/role.repository.impl';
import { USER_ROLE_REPOSITORY } from '../domain/repositories/user-role.repository';
import { UserRoleRepositoryImpl } from './persistence/repositories/user-role.repository.impl';
import { UserRoleOrmEntity } from './persistence/entities/user-role.orm-entity';
import { AUTHORIZATION_REPOSITORY } from '../domain/repositories/authorization.repository';
import { AuthorizationRepositoryImpl } from './persistence/repositories/authorization.repository.impl';
import { AuthorizationService } from '../application/services/authorization.service';
import { PermissionGuard } from '../presentation/guards/permission.guard';
import { UsersModule } from '../../user/infrastructure/persistence/users.module';
import { TypeOrmModule } from '@nestjs/typeorm';
import { PermissionOrmEntity } from './persistence/entities/permission.orm-entity';
import { RolePermissionOrmEntity } from './persistence/entities/role-permission.orm-entity';
import { RoleController } from '../presentation/http/role.controller';
import { CreateRoleUseCase } from '../application/use-cases/create-role.use-case';
import { GetRoleByIdUseCase } from '../application/use-cases/get-role-by-id.use-case';
import { ListRolesUseCase } from '../application/use-cases/list-roles.use-case';
import { UpdateRoleUseCase } from '../application/use-cases/update-role.use-case';
import { DeleteRoleUseCase } from '../application/use-cases/delete-role.use-case';
import { SharedModule } from '../../../shared/shared.module';
import { AuthModule } from '../../auth/auth.module';
import { GetUserRolesUseCase } from '../application/use-cases/get-user-roles.use-case';
import { AssignRoleToUserUseCase } from '../application/use-cases/assign-role-to-user.use-case';
import { RemoveRoleFromUserUseCase } from '../application/use-cases/remove-role-from-user.use-case';
import { UserRoleAuthorizationService } from '../application/services/user-role-authorization.service';
import { UserRoleController } from '../presentation/http/user-role.controller';
import { PermissionRepositoryImpl } from './persistence/repositories/permission.repository.impl';
import { RolePermissionRepositoryImpl } from './persistence/repositories/role-permission.repository.impl';
import { GetPermissionByIdUseCase } from '../application/use-cases/get-permission-by-id.use-case';
import { ListPermissionsUseCase } from '../application/use-cases/list-permissions.use-case';
import { GetRolePermissionsUseCase } from '../application/use-cases/get-role-permissions.use-case';
import { UpdateRolePermissionsUseCase } from '../application/use-cases/update-role-permissions.use-case';
import { PermissionController } from '../presentation/http/permission.controller';
import { RolePermissionController } from '../presentation/http/role-permission.controller';
import { PERMISSION_REPOSITORY } from '../domain/repositories/permission.repository';
import { ROLE_PERMISSION_REPOSITORY } from '../domain/repositories/role-permission.repository';

@Module({
  imports: [
    forwardRef(() => UsersModule),
    forwardRef(() => AuthModule),
    TypeOrmModule.forFeature([
      RoleOrmEntity,
      PermissionOrmEntity,
      UserRoleOrmEntity,
      RolePermissionOrmEntity,
    ]),
    SharedModule,
  ],
  controllers: [
    RoleController,
    PermissionController,
    UserRoleController,
    RolePermissionController,
  ],
  providers: [
    AuthorizationService,
    PermissionGuard,

    RoleRepositoryImpl,
    PermissionRepositoryImpl,
    UserRoleRepositoryImpl,
    RolePermissionRepositoryImpl,

    CreateRoleUseCase,
    GetRoleByIdUseCase,
    ListRolesUseCase,
    UpdateRoleUseCase,
    DeleteRoleUseCase,

    GetUserRolesUseCase,
    AssignRoleToUserUseCase,
    RemoveRoleFromUserUseCase,

    GetPermissionByIdUseCase,
    ListPermissionsUseCase,

    GetRolePermissionsUseCase,
    UpdateRolePermissionsUseCase,

    UserRoleAuthorizationService,

    {
      provide: ROLE_REPOSITORY,
      inject: [DataSource],
      useFactory: (dataSource: DataSource) =>
        new RoleRepositoryImpl(dataSource.getRepository(RoleOrmEntity)),
    },
    {
      provide: USER_ROLE_REPOSITORY,
      inject: [DataSource],
      useFactory: (dataSource: DataSource) =>
        new UserRoleRepositoryImpl(
          dataSource.getRepository(UserRoleOrmEntity),
          dataSource.getRepository(RoleOrmEntity),
        ),
    },
    {
      provide: AUTHORIZATION_REPOSITORY,
      inject: [DataSource],
      useFactory: (dataSource: DataSource) =>
        new AuthorizationRepositoryImpl(dataSource),
    },
    {
      provide: PERMISSION_REPOSITORY,
      inject: [DataSource],
      useFactory: (dataSource: DataSource) =>
        new PermissionRepositoryImpl(
          dataSource.getRepository(PermissionOrmEntity),
        ),
    },
    {
      provide: ROLE_PERMISSION_REPOSITORY,
      inject: [DataSource],
      useFactory: (dataSource: DataSource) =>
        new RolePermissionRepositoryImpl(
          dataSource.getRepository(RolePermissionOrmEntity),
          dataSource.getRepository(PermissionOrmEntity),
        ),
    },
  ],
  exports: [
    ROLE_REPOSITORY,
    USER_ROLE_REPOSITORY,
    AUTHORIZATION_REPOSITORY,
    AuthorizationService,
    PermissionGuard,
  ],
})
export class AuthorizationModule {}
