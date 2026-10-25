import { Inject, Injectable } from '@nestjs/common';

import {
  UNIT_OF_WORK,
  type UnitOfWork,
} from '../../../../shared/application/transaction/unit-of-work';

import {
  PASSWORD_HASHER,
  type PasswordHasher,
} from '../ports/password-hasher.port';

import { ID_GENERATOR, type IdGenerator } from '../ports/id-generator.port';

import {
  ACCESS_TOKEN_SERVICE,
  type AccessTokenService,
} from '../ports/access-token.port';

import {
  REFRESH_TOKEN_GENERATOR,
  type RefreshTokenGenerator,
} from '../ports/refresh-token-generator.port';

import { InvalidCredentialsError } from '../../../../shared/application/errors/invalid-credentials.error';

import { Device, DeviceType } from '../../domain/entities/device.entity';

import { Session } from '../../domain/entities/session.entity';

import { SessionToken } from '../../domain/entities/session-token.entity';

import { SessionTokenType } from '../../domain/enums/session-token-type.enum';
import { UserStatus } from '../../../user/domain/enums/user-status.enum';
import { ConfigService } from '@nestjs/config';

export interface LoginInput {
  email: string;
  password: string;

  deviceFingerprint?: string | null;
  deviceType?: DeviceType;

  platform?: string | null;
  platformVersion?: string | null;
  appVersion?: string | null;

  deviceName?: string | null;
  model?: string | null;
  manufacturer?: string | null;
  browser?: string | null;

  ipAddress?: string | null;
  country?: string | null;
  timezone?: string | null;

  userAgent?: string | null;
}

export interface LoginOutput {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
}

@Injectable()
export class LoginUseCase {
  constructor(
    @Inject(UNIT_OF_WORK)
    private readonly unitOfWork: UnitOfWork,

    @Inject(PASSWORD_HASHER)
    private readonly passwordHasher: PasswordHasher,

    @Inject(ID_GENERATOR)
    private readonly idGenerator: IdGenerator,

    @Inject(ACCESS_TOKEN_SERVICE)
    private readonly accessTokenService: AccessTokenService,

    @Inject(REFRESH_TOKEN_GENERATOR)
    private readonly refreshTokenGenerator: RefreshTokenGenerator,

    private readonly configService: ConfigService,
  ) {}

  async execute(input: LoginInput): Promise<LoginOutput> {
    const email = input.email.trim().toLowerCase();

    const user = await this.findUser(email);

    if (!user) {
      throw new InvalidCredentialsError();
    }

    if (user.getStatus() !== UserStatus.ACTIVE) {
      throw new InvalidCredentialsError();
    }

    const passwordHash = user.getPasswordHash();

    if (!passwordHash) {
      throw new InvalidCredentialsError();
    }

    const passwordValid = await this.passwordHasher.verify(
      input.password,
      passwordHash,
    );

    if (!passwordValid) {
      throw new InvalidCredentialsError();
    }

    const result = await this.unitOfWork.execute(async (repositories) => {
      const now = new Date();

      let device: Device | null = null;

      if (input.deviceFingerprint) {
        device = await repositories.devices.findByUserAndFingerprint(
          user.getId(),
          input.deviceFingerprint,
        );
      }

      if (!device) {
        device = Device.create({
          id: this.idGenerator.generate(),
          userId: user.getId(),
          deviceFingerprint: input.deviceFingerprint ?? null,
          deviceType: input.deviceType ?? DeviceType.OTHER,
          platform: input.platform ?? null,
          platformVersion: input.platformVersion ?? null,
          appVersion: input.appVersion ?? null,
          deviceName: input.deviceName ?? null,
          model: input.model ?? null,
          manufacturer: input.manufacturer ?? null,
          browser: input.browser ?? null,
          ipAddress: input.ipAddress ?? null,
          country: input.country ?? null,
          timezone: input.timezone ?? null,
        });
      } else {
        device.updateLastSeen();
      }

      const savedDevice = await repositories.devices.save(device);

      const sessionExpiresAt = this.calculateSessionExpiry(now);

      const session = Session.create({
        id: this.idGenerator.generate(),
        userId: user.getId(),
        deviceId: savedDevice.getId(),
        expiresAt: sessionExpiresAt,
        ipAddress: input.ipAddress ?? null,
        userAgent: input.userAgent ?? null,
        country: input.country ?? null,
      });

      const savedSession = await repositories.sessions.save(session);

      const refreshToken = this.refreshTokenGenerator.generate();
      const refreshTokenHash = this.refreshTokenGenerator.hash(refreshToken);

      const sessionToken = SessionToken.create({
        id: this.idGenerator.generate(),
        sessionId: savedSession.getId(),
        tokenHash: refreshTokenHash,
        type: SessionTokenType.REFRESH,
        expiresAt: sessionExpiresAt,
        issuedAt: now,
      });

      await repositories.sessionTokens.save(sessionToken);

      user.updateLastLogin();

      const savedUser = await repositories.users.save(user);

      return {
        userId: savedUser.getId(),
        sessionId: savedSession.getId(),
        refreshToken,
      };
    });

    const accessToken = await this.accessTokenService.sign({
      sub: result.userId,
      sid: result.sessionId,
    });

    return {
      accessToken,
      refreshToken: result.refreshToken,
      expiresIn: this.accessTokenService.getExpiresInSeconds(),
    };
  }

  private async findUser(email: string) {
    return this.unitOfWork.execute(async (repositories) => {
      return repositories.users.findByEmail(email);
    });
  }

  private calculateSessionExpiry(now: Date): Date {
    const ttlDays = this.configService.getOrThrow<number>(
      'auth.sessionTtlDays',
    );

    const expiresAt = new Date(now);

    expiresAt.setDate(expiresAt.getDate() + ttlDays);

    return expiresAt;
  }
}
