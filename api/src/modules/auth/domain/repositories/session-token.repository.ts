import { SessionToken } from '../entities/session-token.entity';
import { SessionTokenType } from '../enums/session-token-type.enum';

export const SESSION_TOKEN_REPOSITORY = Symbol('SESSION_TOKEN_REPOSITORY');

export interface SessionTokenRepository {
  findById(id: string): Promise<SessionToken | null>;

  findByTokenHash(tokenHash: string): Promise<SessionToken | null>;

  findActiveBySessionId(
    sessionId: string,
    type?: SessionTokenType,
  ): Promise<SessionToken[]>;

  save(token: SessionToken): Promise<SessionToken>;

  consumeForRotation(id: string, replacedByTokenId: string): Promise<boolean>;

  revoke(id: string, replacedByTokenId?: string): Promise<void>;

  revokeAllBySessionId(sessionId: string): Promise<void>;

  markReuseDetected(id: string): Promise<void>;

  delete(id: string): Promise<void>;
}
