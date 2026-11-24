import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Patch,
  Query,
  UseGuards,
} from '@nestjs/common';

import { CurrentUser } from '../../../auth/presentation/http/decorators/current-user.decorator';

import { type AuthenticatedUser } from '../../../auth/application/models/authenticated-user';

import { GetCurrentUserUseCase } from '../../application/use-cases/get-current-user.use-case';
import { JwtAuthGuard } from '../../../auth/presentation/http/guards/jwt-auth-guard';
import { UserResponseDto } from '../http/dtos/user-response.dto';
import { PermissionGuard } from '../../../authorization/presentation/guards/permission.guard';
import { RequirePermission } from '../../../authorization/presentation/decorators/require-permission.decorator';
import { ListUsersDto } from '../http/dtos/list-users.dto';
import { UserListResponseDto } from '../http/dtos/user-list-response.dto';
import { ListUsersUseCase } from '../../application/use-cases/list-users.use-case';
import { GetUserByIdUseCase } from '../../application/use-cases/get-user-by-id.use-case';
import { UpdateUserDto } from '../http/dtos/update-user.dto';
import { DeleteUserUseCase } from '../../application/use-cases/delete-user.use-case';
import { UserProfileResponseDto } from '../http/dtos/user-profile-response.dto';
import { GetUserProfileUseCase } from '../../application/use-cases/get-user-profile.use-case';
import { UpdateUserProfileDto } from '../http/dtos/update-user-profile.dto';
import { UpdateUserUseCase } from '../../application/use-cases/update-user.use-case';
import { UpdateUserProfileUseCase } from '../../application/use-cases/update-user-profile.use-case';

@Controller('users')
export class UserController {
  constructor(
    private readonly getCurrentUserUseCase: GetCurrentUserUseCase,

    private readonly listUsersUseCase: ListUsersUseCase,

    private readonly getUserByIdUseCase: GetUserByIdUseCase,

    private readonly updateUserUseCase: UpdateUserUseCase,

    private readonly deleteUserUseCase: DeleteUserUseCase,

    private readonly getUserProfileUseCase: GetUserProfileUseCase,

    private readonly updateUserProfileUseCase: UpdateUserProfileUseCase,
  ) {}

  @Get('me')
  @UseGuards(JwtAuthGuard)
  async getMe(
    @CurrentUser()
    user: AuthenticatedUser,
  ): Promise<UserResponseDto> {
    const result = await this.getCurrentUserUseCase.execute({
      userId: user.userId,
    });

    return UserResponseDto.fromDomain(result.user);
  }

  @Get()
  @UseGuards(JwtAuthGuard, PermissionGuard)
  @RequirePermission('market.admin')
  async findUsers(@Query() query: ListUsersDto): Promise<UserListResponseDto> {
    const result = await this.listUsersUseCase.execute({
      page: query.page,
      limit: query.limit,
    });

    return UserListResponseDto.fromResult(result);
  }

  @Get(':id')
  @UseGuards(JwtAuthGuard, PermissionGuard)
  @RequirePermission('users.read')
  async findById(@Param('id') id: string): Promise<UserResponseDto> {
    const result = await this.getUserByIdUseCase.execute({
      userId: id,
    });

    return UserResponseDto.fromDomain(result.user);
  }

  @Get(':id/profile')
  @UseGuards(JwtAuthGuard)
  async getProfile(
    @Param('id') id: string,
    @CurrentUser() user: AuthenticatedUser,
  ): Promise<UserProfileResponseDto> {
    const result = await this.getUserProfileUseCase.execute({
      actorUserId: user.userId,
      targetUserId: id,
    });

    return UserProfileResponseDto.fromDomain(result.profile);
  }

  @Patch(':id')
  @UseGuards(JwtAuthGuard)
  async update(
    @Param('id') id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateUserDto,
  ): Promise<UserResponseDto> {
    const result = await this.updateUserUseCase.execute({
      actorUserId: user.userId,
      targetUserId: id,
      username: dto.username,
    });

    return UserResponseDto.fromDomain(result.user);
  }

  @Patch(':id/profile')
  @UseGuards(JwtAuthGuard)
  async updateProfile(
    @Param('id') id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateUserProfileDto,
  ): Promise<UserProfileResponseDto> {
    const result = await this.updateUserProfileUseCase.execute({
      actorUserId: user.userId,
      targetUserId: id,
      firstName: dto.firstName,
      lastName: dto.lastName,
      displayName: dto.displayName,
      avatarUrl: dto.avatarUrl,
      phone: dto.phone,
      timezone: dto.timezone,
      locale: dto.locale,
      dateOfBirth: dto.dateOfBirth,
      gender: dto.gender,
    });

    return UserProfileResponseDto.fromDomain(result.profile);
  }

  @Delete(':id')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.NO_CONTENT)
  async delete(
    @Param('id') id: string,
    @CurrentUser() user: AuthenticatedUser,
  ): Promise<void> {
    await this.deleteUserUseCase.execute({
      actorUserId: user.userId,
      targetUserId: id,
    });
  }
}
