import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';

import { InvalidAccessTokenError } from '../../application/errors/invalid-access-token.error';
import {
  AccessTokenPayload,
  AccessTokenService,
} from '../../application/ports/access-token.port';

@Injectable()
export class JwtAccessTokenService implements AccessTokenService {
  private readonly expiresInSeconds: number;

  constructor(
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
  ) {
    this.expiresInSeconds = this.parseExpiresIn(
      this.configService.getOrThrow<string>('jwt.accessExpiresIn'),
    );
  }

  async sign(payload: AccessTokenPayload): Promise<string> {
    return this.jwtService.signAsync(payload);
  }

  async verify(token: string): Promise<AccessTokenPayload> {
    try {
      return await this.jwtService.verifyAsync<AccessTokenPayload>(token);
    } catch {
      throw new InvalidAccessTokenError();
    }
  }

  getExpiresInSeconds(): number {
    return this.expiresInSeconds;
  }

  private parseExpiresIn(value: string): number {
    const match = value.match(/^(\d+)(s|m|h|d)$/);

    if (!match) {
      throw new Error(`Invalid JWT access expiration: ${value}`);
    }

    const amount = Number(match[1]);
    const unit = match[2];

    switch (unit) {
      case 's':
        return amount;

      case 'm':
        return amount * 60;

      case 'h':
        return amount * 60 * 60;

      case 'd':
        return amount * 60 * 60 * 24;

      default:
        throw new Error(`Unsupported JWT expiration unit: ${unit}`);
    }
  }
}
