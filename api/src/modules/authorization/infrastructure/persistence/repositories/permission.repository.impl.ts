import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';

import { Permission } from '../../../domain/entities/permission.entity';
import { PermissionRepository } from '../../../domain/repositories/permission.repository';
import { PermissionOrmEntity } from '../entities/permission.orm-entity';
import { PermissionMapper } from '../mappers/permission.mapper';

@Injectable()
export class PermissionRepositoryImpl implements PermissionRepository {
  constructor(
    @InjectRepository(PermissionOrmEntity)
    private readonly repository: Repository<PermissionOrmEntity>,
  ) {}

  async findById(id: string): Promise<Permission | null> {
    const entity = await this.repository.findOne({
      where: { id },
    });

    return entity ? PermissionMapper.toDomain(entity) : null;
  }

  async findByCode(code: string): Promise<Permission | null> {
    const entity = await this.repository.findOne({
      where: {
        code: code.trim().toLowerCase(),
      },
    });

    return entity ? PermissionMapper.toDomain(entity) : null;
  }

  async findMany(input: { offset: number; limit: number }): Promise<{
    items: Permission[];
    total: number;
  }> {
    const [entities, total] = await this.repository.findAndCount({
      skip: input.offset,
      take: input.limit,
      order: {
        resource: 'ASC',
        action: 'ASC',
      },
    });

    return {
      items: entities.map((entity) => PermissionMapper.toDomain(entity)),
      total,
    };
  }
}
