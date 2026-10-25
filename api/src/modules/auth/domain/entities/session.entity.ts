import { SessionStatus } from '../enums/session-status.enum';

export interface CreateSessionProps {
  id: string;
  userId: string;
  deviceId: string;
  status?: SessionStatus;
  ipAddress?: string | null;
  userAgent?: string | null;
  country?: string | null;
  expiresAt: Date;
  lastActivityAt?: Date | null;
  revokedAt?: Date | null;
  revokeReason?: string | null;
  createdAt?: Date;
  updatedAt?: Date;
}

export class Session {
  private constructor(
    private readonly id: string,
    private readonly userId: string,
    private readonly deviceId: string,
    private status: SessionStatus,
    private readonly ipAddress: string | null,
    private readonly userAgent: string | null,
    private readonly country: string | null,
    private readonly expiresAt: Date,
    private lastActivityAt: Date | null,
    private revokedAt: Date | null,
    private revokeReason: string | null,
    private readonly createdAt: Date,
    private updatedAt: Date,
  ) {}

  static create(props: CreateSessionProps): Session {
    const now = new Date();

    return new Session(
      props.id,
      props.userId,
      props.deviceId,
      props.status ?? SessionStatus.ACTIVE,
      props.ipAddress ?? null,
      props.userAgent ?? null,
      props.country ?? null,
      props.expiresAt,
      props.lastActivityAt ?? now,
      props.revokedAt ?? null,
      props.revokeReason ?? null,
      props.createdAt ?? now,
      props.updatedAt ?? now,
    );
  }

  getId(): string {
    return this.id;
  }

  getUserId(): string {
    return this.userId;
  }

  getDeviceId(): string {
    return this.deviceId;
  }

  getStatus(): SessionStatus {
    return this.status;
  }

  getIpAddress(): string | null {
    return this.ipAddress;
  }

  getUserAgent(): string | null {
    return this.userAgent;
  }

  getCountry(): string | null {
    return this.country;
  }

  getExpiresAt(): Date {
    return this.expiresAt;
  }

  getLastActivityAt(): Date | null {
    return this.lastActivityAt;
  }

  getRevokedAt(): Date | null {
    return this.revokedAt;
  }

  getRevokeReason(): string | null {
    return this.revokeReason;
  }

  getCreatedAt(): Date {
    return this.createdAt;
  }

  getUpdatedAt(): Date {
    return this.updatedAt;
  }

  isActive(): boolean {
    return this.status === SessionStatus.ACTIVE;
  }

  isExpired(now: Date = new Date()): boolean {
    return this.expiresAt.getTime() <= now.getTime();
  }

  touch(): void {
    if (!this.isActive()) {
      return;
    }

    this.lastActivityAt = new Date();
    this.updatedAt = new Date();
  }

  revoke(reason?: string): void {
    if (this.status === SessionStatus.REVOKED) {
      return;
    }

    this.status = SessionStatus.REVOKED;
    this.revokedAt = new Date();
    this.revokeReason = reason ?? null;
    this.updatedAt = new Date();
  }

  expire(): void {
    if (this.status !== SessionStatus.ACTIVE) {
      return;
    }

    this.status = SessionStatus.EXPIRED;
    this.updatedAt = new Date();
  }
}
