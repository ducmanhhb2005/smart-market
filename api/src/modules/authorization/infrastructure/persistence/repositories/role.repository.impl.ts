import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';

import { Role } from '../../../domain/entities/role.entity';
import { RoleRepository } from '../../../domain/repositories/role.repository';
import { RoleOrmEntity } from '../entities/role.orm-entity';
import { RoleMapper } from '../mappers/role.mapper';

@Injectable()
export class RoleRepositoryImpl implements RoleRepository {
  constructor(
    @InjectRepository(RoleOrmEntity)
    private readonly repository: Repository<RoleOrmEntity>,
  ) {}

  async findById(id: string): Promise<Role | null> {
    const entity = await this.repository.findOne({
      where: { id },
    });

    return entity ? RoleMapper.toDomain(entity) : null;
  }

  async findByCode(code: string): Promise<Role | null> {
    const entity = await this.repository.findOne({
      where: { code: code.trim().toLowerCase() },
    });

    return entity ? RoleMapper.toDomain(entity) : null;
  }

  async findMany(input: { offset: number; limit: number }): Promise<{
    items: Role[];
    total: number;
  }> {
    const [entities, total] = await this.repository.findAndCount({
      skip: input.offset,
      take: input.limit,
      order: {
        createdAt: 'DESC',
      },
    });

    return {
      items: entities.map((entity) => RoleMapper.toDomain(entity)),
      total,
    };
  }

  async save(role: Role): Promise<Role> {
    const entity = RoleMapper.toOrm(role);
    const saved = await this.repository.save(entity);

    return RoleMapper.toDomain(saved);
  }

  async delete(id: string): Promise<void> {
    await this.repository.delete(id);
  }
}
