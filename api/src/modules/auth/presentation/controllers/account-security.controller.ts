import { Body, Controller, HttpCode, Post, UseGuards } from '@nestjs/common';
import type { AuthenticatedUser } from '../../application/models/authenticated-user';
import { AccountSecurityService } from '../../application/services/account-security.service';
import {
  ChangePasswordDto,
  ConfirmCodeDto,
  ResetPasswordDto,
  SendCodeDto,
} from '../dto/account-security.dto';
import { CurrentUser } from '../http/decorators/current-user.decorator';
import { JwtAuthGuard } from '../http/guards/jwt-auth-guard';

@Controller('auth')
export class AccountSecurityController {
  constructor(private readonly security: AccountSecurityService) {}

  @Post('code')
  @HttpCode(204)
  send(@Body() dto: SendCodeDto) {
    return this.security.send(dto.email, dto.purpose);
  }

  @Post('verify-email')
  @HttpCode(204)
  verify(@Body() dto: ConfirmCodeDto) {
    return this.security.confirm(dto.email, dto.code, 'verify');
  }

  @Post('reset-password')
  @HttpCode(204)
  reset(@Body() dto: ResetPasswordDto) {
    return this.security.confirm(dto.email, dto.code, 'reset', dto.password);
  }

  @Post('change-password')
  @UseGuards(JwtAuthGuard)
  @HttpCode(204)
  change(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: ChangePasswordDto,
  ) {
    return this.security.change(user.userId, dto.currentPassword, dto.password);
  }
}
