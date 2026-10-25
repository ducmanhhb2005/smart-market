import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Put,
  UseGuards,
} from '@nestjs/common';

import { PermissionGuard } from '../guards/permission.guard';
import { RequirePermission } from '../decorators/require-permission.decorator';

import { GetRolePermissionsUseCase } from '../../application/use-cases/get-role-permissions.use-case';
import { UpdateRolePermissionsUseCase } from '../../application/use-cases/update-role-permissions.use-case';

import { UpdateRolePermissionsDto } from './dtos/update-role-permissions.dto';
import { RolePermissionResponseDto } from './dtos/role-permission-response.dto';
import { JwtAuthGuard } from '../../../auth/presentation/http/guards/jwt-auth-guard';
import { PermissionCode } from '../../../../shared/constants/permission-codes';

@Controller('roles/:roleId/permissions')
@UseGuards(JwtAuthGuard, PermissionGuard)
export class RolePermissionController {
  constructor(
    private readonly getRolePermissionsUseCase: GetRolePermissionsUseCase,

    private readonly updateRolePermissionsUseCase: UpdateRolePermissionsUseCase,
  ) {}

  @Get()
  @RequirePermission(PermissionCode.ROLES_READ)
  async findAll(
    @Param('roleId') roleId: string,
  ): Promise<RolePermissionResponseDto> {
    const result = await this.getRolePermissionsUseCase.execute({
      roleId,
    });

    return RolePermissionResponseDto.fromDomain(result.permissions);
  }

  @Put()
  @RequirePermission(PermissionCode.ROLES_UPDATE)
  @HttpCode(HttpStatus.NO_CONTENT)
  async update(
    @Param('roleId') roleId: string,
    @Body() dto: UpdateRolePermissionsDto,
  ): Promise<void> {
    await this.updateRolePermissionsUseCase.execute({
      roleId,
      permissionIds: dto.permissionIds,
    });
  }
}
