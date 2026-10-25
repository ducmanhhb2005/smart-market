import { Inject, Injectable } from '@nestjs/common';

import {
  UNIT_OF_WORK,
  type UnitOfWork,
} from '../../../../shared/application/transaction/unit-of-work';

import { RefreshTokenRotationService } from '../services/refresh-token-rotation.service';
import {
  ACCESS_TOKEN_SERVICE,
  type AccessTokenService,
} from '../ports/access-token.port';

export interface RefreshSessionInput {
  refreshToken: string;
}

export interface RefreshSessionOutput {
  accessToken: string;
  refreshToken: string;
  tokenType: string;
  expiresIn: number;
}

@Injectable()
export class RefreshSessionUseCase {
  constructor(
    @Inject(UNIT_OF_WORK)
    private readonly unitOfWork: UnitOfWork,

    private readonly rotationService: RefreshTokenRotationService,

    @Inject(ACCESS_TOKEN_SERVICE)
    private readonly accessTokenService: AccessTokenService,
  ) {}

  async execute(input: RefreshSessionInput): Promise<RefreshSessionOutput> {
    const result = await this.unitOfWork.execute(async (repositories) => {
      return this.rotationService.rotate(
        {
          refreshToken: input.refreshToken,
        },
        repositories,
      );
    });

    const accessToken = await this.accessTokenService.sign({
      sub: result.userId,
      sid: result.sessionId,
    });

    return {
      accessToken,
      refreshToken: result.refreshToken,
      tokenType: 'Bearer',
      expiresIn: this.accessTokenService.getExpiresInSeconds(),
    };
  }
}
