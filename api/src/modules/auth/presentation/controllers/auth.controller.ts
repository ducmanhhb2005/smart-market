import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Post,
  UseGuards,
} from '@nestjs/common';

import { RegisterUserUseCase } from '../../application/use-cases/register-user.use-case';
import { LoginUseCase } from '../../application/use-cases/login.use-case';

import { RegisterDto } from '../dto/register.dto';
import { RegisterResponseDto } from '../dto/register-response.dto';
import { LoginDto } from '../dto/login.dto';
import { LoginResponseDto } from '../dto/login-response.dto';
import { RefreshSessionUseCase } from '../../application/use-cases/refresh-session.use-case';
import { RefreshDto } from '../dto/refresh.dto';
import { AuthTokenResponseDto } from '../dto/auth-token-response.dto';
import { JwtAuthGuard } from '../http/guards/jwt-auth-guard';
import { type AccessTokenPayload } from '../../application/ports/access-token.port';
import { LogoutSessionUseCase } from '../../application/use-cases/logout-session.use-case';
import { type CurrentUserModel } from '../../application/models/current-user.model';
import { CurrentUser } from '../http/decorators/current-user.decorator';
import { PermissionGuard } from '../../../authorization/presentation/guards/permission.guard';
import { RequirePermission } from '../../../authorization/presentation/decorators/require-permission.decorator';
import { type AuthenticatedUser } from '../../application/models/authenticated-user';

@Controller('auth')
export class AuthController {
  constructor(
    private readonly registerUserUseCase: RegisterUserUseCase,
    private readonly loginUseCase: LoginUseCase,
    private readonly refreshSessionUseCase: RefreshSessionUseCase,
    private readonly logoutSessionUseCase: LogoutSessionUseCase,
  ) {}

  @Post('register')
  @HttpCode(HttpStatus.CREATED)
  async register(@Body() dto: RegisterDto): Promise<RegisterResponseDto> {
    const result = await this.registerUserUseCase.execute({
      email: dto.email,
      password: dto.password,
      username: dto.username,
      displayName: dto.displayName,
    });

    return RegisterResponseDto.fromDomain(result.user);
  }

  @Post('login')
  @HttpCode(HttpStatus.OK)
  async login(@Body() dto: LoginDto): Promise<LoginResponseDto> {
    const result = await this.loginUser(dto);

    return new LoginResponseDto(result);
  }

  private async loginUser(dto: LoginDto) {
    return this.loginUseCase.execute({
      email: dto.email,
      password: dto.password,
    });
  }

  @Post('refresh')
  @HttpCode(HttpStatus.OK)
  async refresh(@Body() dto: RefreshDto): Promise<AuthTokenResponseDto> {
    const result = await this.refreshSessionUseCase.execute({
      refreshToken: dto.refreshToken,
    });

    return new AuthTokenResponseDto(result);
  }

  @Post('logout')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.NO_CONTENT)
  async logout(@CurrentUser() user: CurrentUserModel): Promise<void> {
    await this.logoutSessionUseCase.execute({
      sessionId: user.sessionId,
    });
  }

  @Get('me')
  @UseGuards(JwtAuthGuard)
  async getMe(@CurrentUser() user: CurrentUserModel) {
    return user;
  }

  @Get('users')
  @UseGuards(JwtAuthGuard, PermissionGuard)
  @RequirePermission('users.read')
  getUsers(@CurrentUser() user: AuthenticatedUser) {
    return {
      message: 'Access granted',
      user,
    };
  }
}
