import { Inject, Injectable } from '@nestjs/common';
import {
  REFRESH_TOKEN_GENERATOR,
  type RefreshTokenGenerator,
} from '../ports/refresh-token-generator.port';
import { ID_GENERATOR, type IdGenerator } from '../ports/id-generator.port';
import { SessionToken } from '../../domain/entities/session-token.entity';
import { SessionTokenType } from '../../domain/enums/session-token-type.enum';
import { Session } from '../../domain/entities/session.entity';
import { TransactionRepositories } from '../../../../shared/application/transaction/unit-of-work';
import { TokenReuseDetectedError } from '../../../../shared/application/errors/token-reuse-detected.error';
import { ConfigService } from '@nestjs/config';
import { InvalidRefreshTokenError } from '../../../../shared/application/errors/invalid-refresh-token.error';

export interface RefreshTokenRotationOutput {
  refreshToken: string;
  sessionId: string;
  userId: string;
}

@Injectable()
export class RefreshTokenRotationService {
  constructor(
    @Inject(REFRESH_TOKEN_GENERATOR)
    private readonly tokenGenerator: RefreshTokenGenerator,

    @Inject(ID_GENERATOR)
    private readonly idGenerator: IdGenerator,

    private readonly configService: ConfigService,
  ) {}

  async rotate(
    input: {
      refreshToken: string;
      now?: Date;
    },
    repositories: TransactionRepositories,
  ): Promise<RefreshTokenRotationOutput> {
    const now = input.now ?? new Date();

    const tokenHash = this.tokenGenerator.hash(input.refreshToken);

    const currentToken =
      await repositories.sessionTokens.findByTokenHash(tokenHash);

    if (!currentToken) {
      throw new InvalidRefreshTokenError();
    }

    const session = await repositories.sessions.findById(
      currentToken.getSessionId(),
    );

    if (!session) {
      throw new InvalidRefreshTokenError();
    }

    if (!session.isActive() || session.isExpired(now)) {
      throw new InvalidRefreshTokenError();
    }

    if (currentToken.isRevoked()) {
      await this.handleReuseDetected(
        currentToken,
        session.getId(),
        repositories,
      );

      throw new TokenReuseDetectedError();
    }

    if (currentToken.isExpired(now)) {
      await repositories.sessionTokens.revoke(currentToken.getId());

      throw new InvalidRefreshTokenError();
    }

    const nextRefreshToken = this.tokenGenerator.generate();

    const nextTokenHash = this.tokenGenerator.hash(nextRefreshToken);

    const nextTokenId = this.idGenerator.generate();

    const refreshTokenExpiresAt = this.calculateRefreshTokenExpiry(
      now,
      session.getExpiresAt(),
    );

    const nextToken = SessionToken.create({
      id: nextTokenId,
      sessionId: session.getId(),
      tokenHash: nextTokenHash,
      type: SessionTokenType.REFRESH,
      expiresAt: refreshTokenExpiresAt,
      issuedAt: now,
    });

    const savedToken = await repositories.sessionTokens.save(nextToken);

    const consumed = await repositories.sessionTokens.consumeForRotation(
      currentToken.getId(),
      nextTokenId,
    );

    if (!consumed) {
      await this.handleReuseDetected(
        currentToken,
        session.getId(),
        repositories,
      );

      throw new TokenReuseDetectedError();
    }

    session.touch();

    await repositories.sessions.save(session);

    return {
      refreshToken: nextRefreshToken,
      sessionId: session.getId(),
      userId: session.getUserId(),
    };
  }

  private calculateRefreshTokenExpiry(now: Date, sessionExpiresAt: Date): Date {
    const ttlDays = this.configService.getOrThrow<number>(
      'auth.refreshTokenTtlDays',
    );

    const expiresAt = new Date(now);

    expiresAt.setDate(expiresAt.getDate() + ttlDays);

    return expiresAt.getTime() < sessionExpiresAt.getTime()
      ? expiresAt
      : sessionExpiresAt;
  }

  private async handleReuseDetected(
    token: SessionToken,
    sessionId: string,
    repositories: TransactionRepositories,
  ): Promise<void> {
    token.markReuseDetected();

    await repositories.sessionTokens.markReuseDetected(token.getId());

    await repositories.sessions.revoke(
      sessionId,
      'refresh_token_reuse_detected',
    );

    await repositories.sessionTokens.revokeAllBySessionId(sessionId);
  }
}
