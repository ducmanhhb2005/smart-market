import { Repository } from 'typeorm';

import { UserProfile } from '../../../domain/entities/user-profile.entity';
import { UserProfileRepository } from '../../../domain/repositories/user-profile.repository';
import { UserProfileOrmEntity } from '../entities/user-profile.orm-entity';
import { UserProfileMapper } from '../mappers/user-profile.mapper';

export class UserProfileRepositoryImpl implements UserProfileRepository {
  constructor(private readonly repository: Repository<UserProfileOrmEntity>) {}

  async findById(id: string): Promise<UserProfile | null> {
    const entity = await this.repository.findOne({
      where: { id },
    });

    return entity ? UserProfileMapper.toDomain(entity) : null;
  }

  async findByUserId(userId: string): Promise<UserProfile | null> {
    const entity = await this.repository.findOne({
      where: { userId },
    });

    return entity ? UserProfileMapper.toDomain(entity) : null;
  }

  async save(profile: UserProfile): Promise<UserProfile> {
    const entity = UserProfileMapper.toOrm(profile);
    const savedEntity = await this.repository.save(entity);

    return UserProfileMapper.toDomain(savedEntity);
  }

  async delete(id: string): Promise<void> {
    await this.repository.delete(id);
  }
}
