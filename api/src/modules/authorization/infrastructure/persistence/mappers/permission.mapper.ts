import { Permission } from '../../../domain/entities/permission.entity';
import { PermissionOrmEntity } from '../entities/permission.orm-entity';

export class PermissionMapper {
  static toDomain(entity: PermissionOrmEntity): Permission {
    return Permission.create({
      id: entity.id,
      code: entity.code,
      resource: entity.resource,
      action: entity.action,
      description: entity.description,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    });
  }

  static toOrm(domain: Permission): PermissionOrmEntity {
    const entity = new PermissionOrmEntity();

    entity.id = domain.getId();
    entity.code = domain.getCode();
    entity.resource = domain.getResource();
    entity.action = domain.getAction();
    entity.description = domain.getDescription();
    entity.createdAt = domain.getCreatedAt();
    entity.updatedAt = domain.getUpdatedAt();

    return entity;
  }
}
