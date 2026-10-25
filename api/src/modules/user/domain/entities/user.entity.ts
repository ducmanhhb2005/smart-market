import { UserStatus } from '../enums/user-status.enum';

export interface CreateUserProps {
  id: string;
  email: string;
  username?: string | null;
  passwordHash?: string | null;
  status?: UserStatus;
  emailVerified?: boolean;
  emailVerifiedAt?: Date | null;
  lastLoginAt?: Date | null;
  createdAt?: Date;
  updatedAt?: Date;
}

export interface ReconstituteUserProps extends CreateUserProps {
  createdAt: Date;
  updatedAt: Date;
}

export class User {
  private constructor(
    private readonly id: string,
    private email: string,
    private username: string | null,
    private passwordHash: string | null,
    private status: UserStatus,
    private emailVerified: boolean,
    private emailVerifiedAt: Date | null,
    private lastLoginAt: Date | null,
    private readonly createdAt: Date,
    private updatedAt: Date,
  ) {}

  static create(props: CreateUserProps): User {
    const now = new Date();

    return new User(
      props.id,
      User.normalizeEmail(props.email),
      props.username ?? null,
      props.passwordHash ?? null,
      props.status ?? UserStatus.PENDING,
      props.emailVerified ?? false,
      props.emailVerifiedAt ?? null,
      props.lastLoginAt ?? null,
      props.createdAt ?? now,
      props.updatedAt ?? now,
    );
  }

  static reconstitute(props: ReconstituteUserProps): User {
    return new User(
      props.id,
      props.email,
      props.username ?? null,
      props.passwordHash ?? null,
      props.status ?? UserStatus.PENDING,
      props.emailVerified ?? false,
      props.emailVerifiedAt ?? null,
      props.lastLoginAt ?? null,
      props.createdAt,
      props.updatedAt,
    );
  }

  getId(): string {
    return this.id;
  }

  getEmail(): string {
    return this.email;
  }

  getUsername(): string | null {
    return this.username;
  }

  getPasswordHash(): string | null {
    return this.passwordHash;
  }

  getStatus(): UserStatus {
    return this.status;
  }

  isEmailVerified(): boolean {
    return this.emailVerified;
  }

  getEmailVerifiedAt(): Date | null {
    return this.emailVerifiedAt;
  }

  getLastLoginAt(): Date | null {
    return this.lastLoginAt;
  }

  getCreatedAt(): Date {
    return this.createdAt;
  }

  getUpdatedAt(): Date {
    return this.updatedAt;
  }

  activate(): void {
    this.status = UserStatus.ACTIVE;
    this.updatedAt = new Date();
  }

  deactivate(): void {
    this.status = UserStatus.INACTIVE;
    this.updatedAt = new Date();
  }

  suspend(): void {
    this.status = UserStatus.SUSPENDED;
    this.updatedAt = new Date();
  }

  verifyEmail(): void {
    this.emailVerified = true;
    this.emailVerifiedAt = new Date();
    this.updatedAt = new Date();
  }

  updateLastLogin(): void {
    this.lastLoginAt = new Date();
    this.updatedAt = new Date();
  }

  changeEmail(email: string): void {
    this.email = User.normalizeEmail(email);
    this.emailVerified = false;
    this.emailVerifiedAt = null;
    this.updatedAt = new Date();
  }

  changeUsername(username: string | null): void {
    this.username = username;
    this.updatedAt = new Date();
  }

  changePassword(passwordHash: string): void {
    this.passwordHash = passwordHash;
    this.updatedAt = new Date();
  }

  private static normalizeEmail(email: string): string {
    return email.trim().toLowerCase();
  }
}
