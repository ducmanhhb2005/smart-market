import { forwardRef, Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { UserOrmEntity } from './entities/user.orm-entity';
import { UserProfileOrmEntity } from './entities/user-profile.orm-entity';
import { UserIdentityOrmEntity } from './entities/user-identity.orm-entity';
import { UserRepositoryImpl } from './repositories/user.repository.impl';
import { USER_REPOSITORY } from '../../domain/repositories/user.repository';
import { UserProfileRepositoryImpl } from './repositories/user-profile.repository.impl';
import { USER_PROFILE_REPOSITORY } from '../../domain/repositories/user-profile.repository';
import { DataSource } from 'typeorm';
import { UserController } from '../../presentation/controllers/user.controller';
import { GetCurrentUserUseCase } from '../../application/use-cases/get-current-user.use-case';
import { JwtAuthGuard } from '../../../auth/presentation/http/guards/jwt-auth-guard';
import { AuthModule } from '../../../auth/auth.module';
import { AuthorizationModule } from '../../../authorization/infrastructure/authorization.module';
import { ListUsersUseCase } from '../../application/use-cases/list-users.use-case';
import { GetUserByIdUseCase } from '../../application/use-cases/get-user-by-id.use-case';
import { UserAuthorizationService } from '../../application/services/user-authorization.service';
import { DeleteUserUseCase } from '../../application/use-cases/delete-user.use-case';
import { GetUserProfileUseCase } from '../../application/use-cases/get-user-profile.use-case';
import { UpdateUserProfileUseCase } from '../../application/use-cases/update-user-profile.use-case';
import { UpdateUserUseCase } from '../../application/use-cases/update-user.use-case';

@Module({
  imports: [
    TypeOrmModule.forFeature([
      UserOrmEntity,
      UserProfileOrmEntity,
      UserIdentityOrmEntity,
    ]),
    forwardRef(() => AuthModule),
    forwardRef(() => AuthorizationModule),
  ],
  controllers: [UserController],
  providers: [
    GetCurrentUserUseCase,
    ListUsersUseCase,
    GetUserByIdUseCase,
    UpdateUserUseCase,
    UpdateUserProfileUseCase,
    DeleteUserUseCase,
    GetUserProfileUseCase,
    UserAuthorizationService,
    {
      provide: USER_REPOSITORY,
      inject: [DataSource],
      useFactory: (dataSource: DataSource) =>
        new UserRepositoryImpl(dataSource.getRepository(UserOrmEntity)),
    },
    {
      provide: USER_PROFILE_REPOSITORY,
      inject: [DataSource],
      useFactory: (dataSource: DataSource) =>
        new UserProfileRepositoryImpl(
          dataSource.getRepository(UserProfileOrmEntity),
        ),
    },
  ],
  exports: [USER_REPOSITORY, USER_PROFILE_REPOSITORY],
})
export class UsersModule {}
