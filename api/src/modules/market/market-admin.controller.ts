import { Body, Controller, Get, Post, Query, UseGuards } from '@nestjs/common';
import type { AuthenticatedUser } from '../auth/application/models/authenticated-user';
import { CurrentUser } from '../auth/presentation/http/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/presentation/http/guards/jwt-auth-guard';
import { RequirePermission } from '../authorization/presentation/decorators/require-permission.decorator';
import { PermissionGuard } from '../authorization/presentation/guards/permission.guard';
import { MarketAdminService } from './market-admin.service';

@Controller('market-admin')
@UseGuards(JwtAuthGuard, PermissionGuard)
@RequirePermission('market.admin')
export class MarketAdminController {
  constructor(private readonly admin: MarketAdminService) {}

  @Get()
  view(
    @CurrentUser() user: AuthenticatedUser,
    @Query('search') search?: string,
    @Query('page') page?: string,
  ) {
    return this.admin.view(user.userId, search, page);
  }

  @Post('actions')
  act(@CurrentUser() user: AuthenticatedUser, @Body() body: unknown) {
    return this.admin.act(user.userId, body);
  }
}
