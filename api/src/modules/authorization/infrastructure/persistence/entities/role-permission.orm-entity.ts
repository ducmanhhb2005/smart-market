import {
  CreateDateColumn,
  Entity,
  Index,
  JoinColumn,
  ManyToOne,
  PrimaryColumn,
} from 'typeorm';

import { PermissionOrmEntity } from './permission.orm-entity';
import { RoleOrmEntity } from './role.orm-entity';

@Entity('role_permissions')
@Index('idx_role_permissions_permission_id', ['permissionId'])
export class RolePermissionOrmEntity {
  @PrimaryColumn({
    name: 'role_id',
    type: 'uuid',
  })
  roleId: string;

  @PrimaryColumn({
    name: 'permission_id',
    type: 'uuid',
  })
  permissionId: string;

  @CreateDateColumn({
    name: 'created_at',
    type: 'timestamptz',
  })
  createdAt: Date;

  @ManyToOne(() => RoleOrmEntity, {
    onDelete: 'CASCADE',
  })
  @JoinColumn({
    name: 'role_id',
  })
  role: RoleOrmEntity;

  @ManyToOne(() => PermissionOrmEntity, {
    onDelete: 'CASCADE',
  })
  @JoinColumn({
    name: 'permission_id',
  })
  permission: PermissionOrmEntity;
}
