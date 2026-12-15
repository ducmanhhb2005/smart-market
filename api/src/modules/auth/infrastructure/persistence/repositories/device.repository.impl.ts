import { Repository } from 'typeorm';

import { Device } from '../../../domain/entities/device.entity';
import { DeviceRepository } from '../../../domain/repositories/device.repository';

import { DeviceOrmEntity } from '../entities/device.orm-entity';
import { DeviceMapper } from '../mappers/device.mapper';

export class DeviceRepositoryImpl implements DeviceRepository {
  constructor(private readonly repository: Repository<DeviceOrmEntity>) {}

  async findById(id: string): Promise<Device | null> {
    const entity = await this.repository.findOne({
      where: { id },
    });

    return entity ? DeviceMapper.toDomain(entity) : null;
  }

  async findByUserId(userId: string): Promise<Device[]> {
    const entities = await this.repository.find({
      where: { userId },
      order: {
        lastSeenAt: 'DESC',
      },
    });

    return entities.map((entity) => DeviceMapper.toDomain(entity));
  }

  async findByUserAndFingerprint(
    userId: string,
    deviceFingerprint: string,
  ): Promise<Device | null> {
    const entity = await this.repository.findOne({
      where: {
        userId,
        deviceFingerprint,
      },
    });

    return entity ? DeviceMapper.toDomain(entity) : null;
  }

  async save(device: Device): Promise<Device> {
    const entity = DeviceMapper.toOrm(device);

    try {
      const savedEntity = await this.repository.save(entity);

      return DeviceMapper.toDomain(savedEntity);
    } catch (error) {
      console.error('SAVE DEVICE ERROR:', error);

      if (error instanceof Error) {
        console.error('Message:', error.message);
        console.error('Stack:', error.stack);
      }

      throw error;
    }
  }

  async delete(id: string): Promise<void> {
    await this.repository.softDelete(id);
  }
}
