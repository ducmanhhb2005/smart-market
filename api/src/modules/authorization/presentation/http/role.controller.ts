import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../../../auth/presentation/http/guards/jwt-auth-guard';
import { PermissionGuard } from '../guards/permission.guard';
import { CreateRoleUseCase } from '../../application/use-cases/create-role.use-case';
import { GetRoleByIdUseCase } from '../../application/use-cases/get-role-by-id.use-case';
import { ListRolesUseCase } from '../../application/use-cases/list-roles.use-case';
import { UpdateRoleUseCase } from '../../application/use-cases/update-role.use-case';
import { DeleteRoleUseCase } from '../../application/use-cases/delete-role.use-case';
import { RequirePermission } from '../decorators/require-permission.decorator';
import { RoleListResponseDto } from './dtos/role-list-response.dto';
import { ListRolesDto } from './dtos/list-roles.dto';
import { RoleResponseDto } from './dtos/role-response.dto';
import { CreateRoleDto } from './dtos/create-role.dto';
import { UpdateRoleDto } from './dtos/update-role.dto';
import { PermissionCode } from '../../../../shared/constants/permission-codes';

@Controller('roles')
@UseGuards(JwtAuthGuard, PermissionGuard)
export class RoleController {
  constructor(
    private readonly createRoleUseCase: CreateRoleUseCase,
    private readonly getRoleByIdUseCase: GetRoleByIdUseCase,
    private readonly listRolesUseCase: ListRolesUseCase,
    private readonly updateRoleUseCase: UpdateRoleUseCase,
    private readonly deleteRoleUseCase: DeleteRoleUseCase,
  ) {}

  @Get()
  @RequirePermission(PermissionCode.ROLES_READ)
  async findAll(@Query() query: ListRolesDto): Promise<RoleListResponseDto> {
    const result = await this.listRolesUseCase.execute({
      page: query.page,
      limit: query.limit,
    });

    return RoleListResponseDto.fromResult(result);
  }

  @Get(':id')
  //   @RequirePermission(PermissionCode.ROLES_READ)
  async findById(@Param('id') id: string): Promise<RoleResponseDto> {
    const result = await this.getRoleByIdUseCase.execute({
      roleId: id,
    });

    return RoleResponseDto.fromDomain(result.role);
  }

  @Post()
  @RequirePermission(PermissionCode.ROLES_CREATE)
  async create(@Body() dto: CreateRoleDto): Promise<RoleResponseDto> {
    const result = await this.createRoleUseCase.execute({
      code: dto.code,
      name: dto.name,
      description: dto.description,
    });

    return RoleResponseDto.fromDomain(result.role);
  }

  @Patch(':id')
  @RequirePermission(PermissionCode.ROLES_UPDATE)
  async update(
    @Param('id') id: string,
    @Body() dto: UpdateRoleDto,
  ): Promise<RoleResponseDto> {
    const result = await this.updateRoleUseCase.execute({
      roleId: id,
      name: dto.name,
      description: dto.description,
    });

    return RoleResponseDto.fromDomain(result.role);
  }

  @Delete(':id')
  @RequirePermission('roles.delete')
  @HttpCode(HttpStatus.NO_CONTENT)
  async delete(@Param('id') id: string): Promise<void> {
    await this.deleteRoleUseCase.execute({
      roleId: id,
    });
  }
}
