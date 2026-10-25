import { Device } from '../entities/device.entity';

export const DEVICE_REPOSITORY = Symbol('DEVICE_REPOSITORY');

export interface DeviceRepository {
  findById(id: string): Promise<Device | null>;

  findByUserId(userId: string): Promise<Device[]>;

  findByUserAndFingerprint(
    userId: string,
    deviceFingerprint: string,
  ): Promise<Device | null>;

  save(device: Device): Promise<Device>;

  delete(id: string): Promise<void>;
}
