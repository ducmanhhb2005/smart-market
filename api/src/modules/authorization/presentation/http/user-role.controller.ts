import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  UseGuards,
} from '@nestjs/common';

import { CurrentUser } from '../../../auth/presentation/http/decorators/current-user.decorator';

import { type AuthenticatedUser } from '../../../auth/application/models/authenticated-user';

import { GetUserRolesUseCase } from '../../application/use-cases/get-user-roles.use-case';
import { AssignRoleToUserUseCase } from '../../application/use-cases/assign-role-to-user.use-case';
import { RemoveRoleFromUserUseCase } from '../../application/use-cases/remove-role-from-user.use-case';

import { AssignRoleDto } from './dtos/assign-role.dto';
import { UserRoleResponseDto } from './dtos/user-role-response.dto';
import { JwtAuthGuard } from '../../../auth/presentation/http/guards/jwt-auth-guard';

@Controller('users/:userId/roles')
@UseGuards(JwtAuthGuard)
export class UserRoleController {
  constructor(
    private readonly getUserRolesUseCase: GetUserRolesUseCase,

    private readonly assignRoleToUserUseCase: AssignRoleToUserUseCase,

    private readonly removeRoleFromUserUseCase: RemoveRoleFromUserUseCase,
  ) {}

  @Get()
  async findAll(
    @Param('userId') userId: string,
    @CurrentUser() user: AuthenticatedUser,
  ): Promise<UserRoleResponseDto> {
    const result = await this.getUserRolesUseCase.execute({
      actorUserId: user.userId,
      targetUserId: userId,
    });

    return UserRoleResponseDto.fromDomain(result.roles);
  }

  @Post()
  @HttpCode(HttpStatus.NO_CONTENT)
  async assign(
    @Param('userId') userId: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: AssignRoleDto,
  ): Promise<void> {
    await this.assignRoleToUserUseCase.execute({
      actorUserId: user.userId,
      targetUserId: userId,
      roleId: dto.roleId,
    });
  }

  @Delete(':roleId')
  @HttpCode(HttpStatus.NO_CONTENT)
  async remove(
    @Param('userId') userId: string,
    @Param('roleId') roleId: string,
    @CurrentUser() user: AuthenticatedUser,
  ): Promise<void> {
    await this.removeRoleFromUserUseCase.execute({
      actorUserId: user.userId,
      targetUserId: userId,
      roleId,
    });
  }
}
