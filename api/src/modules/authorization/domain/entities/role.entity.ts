export interface CreateRoleProps {
  id: string;
  code: string;
  name: string;
  description?: string | null;
  isSystem?: boolean;
  createdAt?: Date;
  updatedAt?: Date;
}

export class Role {
  private constructor(
    private readonly id: string,
    private readonly code: string,
    private name: string,
    private description: string | null,
    private readonly isSystem: boolean,
    private readonly createdAt: Date,
    private updatedAt: Date,
  ) {}

  static create(props: CreateRoleProps): Role {
    const now = new Date();

    return new Role(
      props.id,
      props.code.trim().toLowerCase(),
      props.name.trim(),
      props.description ?? null,
      props.isSystem ?? false,
      props.createdAt ?? now,
      props.updatedAt ?? now,
    );
  }

  getId(): string {
    return this.id;
  }

  getCode(): string {
    return this.code;
  }

  getName(): string {
    return this.name;
  }

  getDescription(): string | null {
    return this.description;
  }

  getIsSystem(): boolean {
    return this.isSystem;
  }

  isSystemRole(): boolean {
    return this.isSystem;
  }

  getCreatedAt(): Date {
    return this.createdAt;
  }

  getUpdatedAt(): Date {
    return this.updatedAt;
  }

  updateName(name: string): void {
    const normalizedName = name.trim();

    if (!normalizedName) {
      throw new Error('Role name cannot be empty');
    }

    this.name = normalizedName;
  }

  updateDescription(description: string | null): void {
    this.description = description?.trim() || null;
  }
}
