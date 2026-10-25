import { Repository } from 'typeorm';

import { User } from '../../../domain/entities/user.entity';
import { UserRepository } from '../../../domain/repositories/user.repository';
import { UserOrmEntity } from '../entities/user.orm-entity';
import { UserMapper } from '../mappers/user.mapper';

export class UserRepositoryImpl implements UserRepository {
  constructor(private readonly repository: Repository<UserOrmEntity>) {}

  async findById(id: string): Promise<User | null> {
    console.log('id :', id);
    const entity = await this.repository.findOne({
      where: { id },
    });

    return entity ? UserMapper.toDomain(entity) : null;
  }

  async findByEmail(email: string): Promise<User | null> {
    const entity = await this.repository.findOne({
      where: { email },
    });

    return entity ? UserMapper.toDomain(entity) : null;
  }

  async findByUsername(username: string): Promise<User | null> {
    const entity = await this.repository.findOne({
      where: { username },
    });

    return entity ? UserMapper.toDomain(entity) : null;
  }

  async findMany(input: { offset: number; limit: number }): Promise<{
    items: User[];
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
      items: entities.map(UserMapper.toDomain),
      total,
    };
  }

  async existsByEmail(email: string): Promise<boolean> {
    const count = await this.repository.count({
      where: { email },
    });

    return count > 0;
  }

  async existsByUsername(username: string): Promise<boolean> {
    const count = await this.repository.count({
      where: { username },
    });

    return count > 0;
  }

  async save(user: User): Promise<User> {
    const entity = UserMapper.toOrm(user);
    const savedEntity = await this.repository.save(entity);

    return UserMapper.toDomain(savedEntity);
  }

  async delete(id: string): Promise<void> {
    await this.repository.softDelete(id);
  }
}
