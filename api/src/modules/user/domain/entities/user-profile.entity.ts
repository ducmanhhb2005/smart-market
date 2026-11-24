export interface CreateUserProfileProps {
  id: string;
  userId: string;
  firstName?: string | null;
  lastName?: string | null;
  displayName?: string | null;
  avatarUrl?: string | null;
  phone?: string | null;
  timezone?: string | null;
  locale?: string | null;
  dateOfBirth?: string | null;
  gender?: string | null;
  createdAt?: Date;
  updatedAt?: Date;
}

export class UserProfile {
  private constructor(
    private readonly id: string,
    private readonly userId: string,
    private firstName: string | null,
    private lastName: string | null,
    private displayName: string | null,
    private avatarUrl: string | null,
    private phone: string | null,
    private timezone: string | null,
    private locale: string | null,
    private dateOfBirth: string | null,
    private gender: string | null,
    private readonly createdAt: Date,
    private updatedAt: Date,
  ) {}

  static create(props: CreateUserProfileProps): UserProfile {
    const now = new Date();

    return new UserProfile(
      props.id,
      props.userId,
      props.firstName ?? null,
      props.lastName ?? null,
      props.displayName ?? null,
      props.avatarUrl ?? null,
      props.phone ?? null,
      props.timezone ?? null,
      props.locale ?? null,
      props.dateOfBirth ?? null,
      props.gender ?? null,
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

  getFirstName(): string | null {
    return this.firstName;
  }

  getLastName(): string | null {
    return this.lastName;
  }

  getDisplayName(): string | null {
    return this.displayName;
  }

  getAvatarUrl(): string | null {
    return this.avatarUrl;
  }

  getPhone(): string | null {
    return this.phone;
  }

  getTimezone(): string | null {
    return this.timezone;
  }

  getLocale(): string | null {
    return this.locale;
  }

  getDateOfBirth(): string | null {
    return this.dateOfBirth;
  }

  getGender(): string | null {
    return this.gender;
  }

  getCreatedAt(): Date {
    return this.createdAt;
  }

  getUpdatedAt(): Date {
    return this.updatedAt;
  }

  updateProfile(props: {
    firstName?: string | null;
    lastName?: string | null;
    displayName?: string | null;
    avatarUrl?: string | null;
    phone?: string | null;
    timezone?: string | null;
    locale?: string | null;
    dateOfBirth?: string | null;
    gender?: string | null;
  }): void {
    if (props.firstName !== undefined) {
      this.firstName = props.firstName;
    }

    if (props.lastName !== undefined) {
      this.lastName = props.lastName;
    }

    if (props.displayName !== undefined) {
      this.displayName = props.displayName;
    }

    if (props.avatarUrl !== undefined) {
      this.avatarUrl = props.avatarUrl;
    }

    if (props.phone !== undefined) {
      this.phone = props.phone;
    }

    if (props.timezone !== undefined) {
      this.timezone = props.timezone;
    }

    if (props.locale !== undefined) {
      this.locale = props.locale;
    }

    if (props.dateOfBirth !== undefined) {
      this.dateOfBirth = props.dateOfBirth;
    }
    if (props.gender !== undefined) {
      this.gender = props.gender;
    }

    this.updatedAt = new Date();
  }
}
