import { Role } from '../../../domain/entities/role.entity';
import { RoleOrmEntity } from '../entities/role.orm-entity';

export class RoleMapper {
  static toDomain(entity: RoleOrmEntity): Role {
    return Role.create({
      id: entity.id,
      code: entity.code,
      name: entity.name,
      description: entity.description,
      isSystem: entity.isSystem,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    });
  }

  static toOrm(domain: Role): RoleOrmEntity {
    const entity = new RoleOrmEntity();

    entity.id = domain.getId();
    entity.code = domain.getCode();
    entity.name = domain.getName();
    entity.description = domain.getDescription();
    entity.isSystem = domain.getIsSystem();
    entity.createdAt = domain.getCreatedAt();
    entity.updatedAt = domain.getUpdatedAt();

    return entity;
  }
}
