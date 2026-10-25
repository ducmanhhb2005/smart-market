import {
  Device,
  DeviceStatus,
  DeviceType,
} from '../../../domain/entities/device.entity';

import { DeviceOrmEntity } from '../entities/device.orm-entity';

export class DeviceMapper {
  static toDomain(entity: DeviceOrmEntity): Device {
    return Device.create({
      id: entity.id,
      userId: entity.userId,
      deviceFingerprint: entity.deviceFingerprint,
      deviceType: entity.deviceType as DeviceType,
      platform: entity.platform,
      platformVersion: entity.platformVersion,
      appVersion: entity.appVersion,
      deviceName: entity.deviceName,
      model: entity.model,
      manufacturer: entity.manufacturer,
      browser: entity.browser,
      ipAddress: entity.ipAddress,
      country: entity.country,
      timezone: entity.timezone,
      trusted: entity.trusted,
      status: entity.status as DeviceStatus,
      lastSeenAt: entity.lastSeenAt,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    });
  }

  static toOrm(domain: Device): DeviceOrmEntity {
    const entity = new DeviceOrmEntity();

    entity.id = domain.getId();
    entity.userId = domain.getUserId();
    entity.deviceFingerprint = domain.getDeviceFingerprint();
    entity.deviceType = domain.getDeviceType();
    entity.platform = domain.getPlatform();
    entity.platformVersion = domain.getPlatformVersion();
    entity.appVersion = domain.getAppVersion();
    entity.deviceName = domain.getDeviceName();
    entity.model = domain.getModel();
    entity.manufacturer = domain.getManufacturer();
    entity.browser = domain.getBrowser();
    entity.ipAddress = domain.getIpAddress();
    entity.country = domain.getCountry();
    entity.timezone = domain.getTimezone();
    entity.trusted = domain.isTrusted();
    entity.status = domain.getStatus();
    entity.lastSeenAt = domain.getLastSeenAt();
    entity.createdAt = domain.getCreatedAt();
    entity.updatedAt = domain.getUpdatedAt();

    return entity;
  }
}
