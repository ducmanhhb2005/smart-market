import { SessionTokenType } from '../enums/session-token-type.enum';

export interface CreateSessionTokenProps {
  id: string;
  sessionId: string;
  tokenHash: string;
  type?: SessionTokenType;
  expiresAt: Date;
  issuedAt?: Date;
  revokedAt?: Date | null;
  replacedByTokenId?: string | null;
  reuseDetectedAt?: Date | null;
  createdAt?: Date;
  updatedAt?: Date;
}

export class SessionToken {
  private constructor(
    private readonly id: string,
    private readonly sessionId: string,
    private readonly tokenHash: string,
    private readonly type: SessionTokenType,
    private readonly expiresAt: Date,
    private readonly issuedAt: Date,
    private revokedAt: Date | null,
    private replacedByTokenId: string | null,
    private reuseDetectedAt: Date | null,
    private readonly createdAt: Date,
    private updatedAt: Date,
  ) {}

  static create(props: CreateSessionTokenProps): SessionToken {
    const now = new Date();

    return new SessionToken(
      props.id,
      props.sessionId,
      props.tokenHash,
      props.type ?? SessionTokenType.REFRESH,
      props.expiresAt,
      props.issuedAt ?? now,
      props.revokedAt ?? null,
      props.replacedByTokenId ?? null,
      props.reuseDetectedAt ?? null,
      props.createdAt ?? now,
      props.updatedAt ?? now,
    );
  }

  getId(): string {
    return this.id;
  }

  getSessionId(): string {
    return this.sessionId;
  }

  getTokenHash(): string {
    return this.tokenHash;
  }

  getType(): SessionTokenType {
    return this.type;
  }

  getExpiresAt(): Date {
    return this.expiresAt;
  }

  getIssuedAt(): Date {
    return this.issuedAt;
  }

  getRevokedAt(): Date | null {
    return this.revokedAt;
  }

  getReplacedByTokenId(): string | null {
    return this.replacedByTokenId;
  }

  getReuseDetectedAt(): Date | null {
    return this.reuseDetectedAt;
  }

  getCreatedAt(): Date {
    return this.createdAt;
  }

  getUpdatedAt(): Date {
    return this.updatedAt;
  }

  isRevoked(): boolean {
    return this.revokedAt !== null;
  }

  isExpired(now: Date = new Date()): boolean {
    return this.expiresAt.getTime() <= now.getTime();
  }

  isUsable(now: Date = new Date()): boolean {
    return !this.isRevoked() && !this.isExpired(now);
  }

  revoke(replacedByTokenId?: string): void {
    if (this.isRevoked()) {
      return;
    }

    this.revokedAt = new Date();
    this.replacedByTokenId = replacedByTokenId ?? null;
    this.updatedAt = new Date();
  }

  markReuseDetected(): void {
    if (this.reuseDetectedAt !== null) {
      return;
    }

    this.reuseDetectedAt = new Date();
    this.updatedAt = new Date();
  }
}
