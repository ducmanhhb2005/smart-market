export interface CreatePermissionProps {
  id: string;
  code: string;
  resource: string;
  action: string;
  description?: string | null;
  createdAt?: Date;
  updatedAt?: Date;
}

export class Permission {
  private constructor(
    private readonly id: string,
    private readonly code: string,
    private readonly resource: string,
    private readonly action: string,
    private readonly description: string | null,
    private readonly createdAt: Date,
    private updatedAt: Date,
  ) {}

  static create(props: CreatePermissionProps): Permission {
    const now = new Date();

    return new Permission(
      props.id,
      props.code.trim().toLowerCase(),
      props.resource.trim().toLowerCase(),
      props.action.trim().toLowerCase(),
      props.description ?? null,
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

  getResource(): string {
    return this.resource;
  }

  getAction(): string {
    return this.action;
  }

  getDescription(): string | null {
    return this.description;
  }

  getCreatedAt(): Date {
    return this.createdAt;
  }

  getUpdatedAt(): Date {
    return this.updatedAt;
  }
}
