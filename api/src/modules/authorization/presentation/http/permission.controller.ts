import { Controller, Get, Param, Query, UseGuards } from '@nestjs/common';

import { PermissionGuard } from '../guards/permission.guard';
import { RequirePermission } from '../decorators/require-permission.decorator';

import { GetPermissionByIdUseCase } from '../../application/use-cases/get-permission-by-id.use-case';
import { ListPermissionsUseCase } from '../../application/use-cases/list-permissions.use-case';

import { ListPermissionsDto } from './dtos/list-permissions.dto';
import { PermissionResponseDto } from './dtos/permission-response.dto';
import { PermissionListResponseDto } from './dtos/permission-list-response.dto';
import { JwtAuthGuard } from '../../../auth/presentation/http/guards/jwt-auth-guard';
import { PermissionCode } from '../../../../shared/constants/permission-codes';

@Controller('permissions')
@UseGuards(JwtAuthGuard, PermissionGuard)
export class PermissionController {
  constructor(
    private readonly getPermissionByIdUseCase: GetPermissionByIdUseCase,
    private readonly listPermissionsUseCase: ListPermissionsUseCase,
  ) {}

  @Get()
  @RequirePermission(PermissionCode.ROLES_READ)
  async findAll(
    @Query() query: ListPermissionsDto,
  ): Promise<PermissionListResponseDto> {
    const result = await this.listPermissionsUseCase.execute({
      page: query.page,
      limit: query.limit,
    });

    return PermissionListResponseDto.fromResult(result);
  }

  @Get(':id')
  @RequirePermission(PermissionCode.ROLES_READ)
  async findById(@Param('id') id: string): Promise<PermissionResponseDto> {
    const result = await this.getPermissionByIdUseCase.execute({
      permissionId: id,
    });

    return PermissionResponseDto.fromDomain(result.permission);
  }
}
