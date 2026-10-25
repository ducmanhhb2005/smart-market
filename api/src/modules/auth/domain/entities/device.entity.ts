export enum DeviceType {
  WEB = 'web',
  MOBILE = 'mobile',
  DESKTOP = 'desktop',
  TABLET = 'tablet',
  OTHER = 'other',
}

export enum DeviceStatus {
  ACTIVE = 'active',
  INACTIVE = 'inactive',
  REVOKED = 'revoked',
}

export interface CreateDeviceProps {
  id: string;
  userId: string;
  deviceFingerprint?: string | null;
  deviceType?: DeviceType;
  platform?: string | null;
  platformVersion?: string | null;
  appVersion?: string | null;
  deviceName?: string | null;
  model?: string | null;
  manufacturer?: string | null;
  browser?: string | null;
  ipAddress?: string | null;
  country?: string | null;
  timezone?: string | null;
  trusted?: boolean;
  status?: DeviceStatus;
  lastSeenAt?: Date | null;
  createdAt?: Date;
  updatedAt?: Date;
}

export class Device {
  private constructor(
    private readonly id: string,
    private readonly userId: string,
    private readonly deviceFingerprint: string | null,
    private readonly deviceType: DeviceType,
    private readonly platform: string | null,
    private readonly platformVersion: string | null,
    private readonly appVersion: string | null,
    private readonly deviceName: string | null,
    private readonly model: string | null,
    private readonly manufacturer: string | null,
    private readonly browser: string | null,
    private readonly ipAddress: string | null,
    private readonly country: string | null,
    private readonly timezone: string | null,
    private trusted: boolean,
    private status: DeviceStatus,
    private lastSeenAt: Date | null,
    private readonly createdAt: Date,
    private updatedAt: Date,
  ) {}

  static create(props: CreateDeviceProps): Device {
    const now = new Date();

    return new Device(
      props.id,
      props.userId,
      props.deviceFingerprint ?? null,
      props.deviceType ?? DeviceType.OTHER,
      props.platform ?? null,
      props.platformVersion ?? null,
      props.appVersion ?? null,
      props.deviceName ?? null,
      props.model ?? null,
      props.manufacturer ?? null,
      props.browser ?? null,
      props.ipAddress ?? null,
      props.country ?? null,
      props.timezone ?? null,
      props.trusted ?? false,
      props.status ?? DeviceStatus.ACTIVE,
      props.lastSeenAt ?? now,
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

  getDeviceFingerprint(): string | null {
    return this.deviceFingerprint;
  }

  getDeviceType(): DeviceType {
    return this.deviceType;
  }

  getPlatform(): string | null {
    return this.platform;
  }

  getPlatformVersion(): string | null {
    return this.platformVersion;
  }

  getAppVersion(): string | null {
    return this.appVersion;
  }

  getDeviceName(): string | null {
    return this.deviceName;
  }

  getModel(): string | null {
    return this.model;
  }

  getManufacturer(): string | null {
    return this.manufacturer;
  }

  getBrowser(): string | null {
    return this.browser;
  }

  getIpAddress(): string | null {
    return this.ipAddress;
  }

  getCountry(): string | null {
    return this.country;
  }

  getTimezone(): string | null {
    return this.timezone;
  }

  isTrusted(): boolean {
    return this.trusted;
  }

  getStatus(): DeviceStatus {
    return this.status;
  }

  getLastSeenAt(): Date | null {
    return this.lastSeenAt;
  }

  getCreatedAt(): Date {
    return this.createdAt;
  }

  getUpdatedAt(): Date {
    return this.updatedAt;
  }

  trust(): void {
    this.trusted = true;
    this.updatedAt = new Date();
  }

  untrust(): void {
    this.trusted = false;
    this.updatedAt = new Date();
  }

  revoke(): void {
    this.status = DeviceStatus.REVOKED;
    this.trusted = false;
    this.updatedAt = new Date();
  }

  deactivate(): void {
    this.status = DeviceStatus.INACTIVE;
    this.updatedAt = new Date();
  }

  activate(): void {
    this.status = DeviceStatus.ACTIVE;
    this.updatedAt = new Date();
  }

  updateLastSeen(): void {
    this.lastSeenAt = new Date();
    this.updatedAt = new Date();
  }
}
