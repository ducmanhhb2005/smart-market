import {
  CreateDateColumn,
  Entity,
  Index,
  JoinColumn,
  ManyToOne,
  PrimaryColumn,
} from 'typeorm';

import { RoleOrmEntity } from './role.orm-entity';

@Entity('user_roles')
@Index('idx_user_roles_role_id', ['roleId'])
export class UserRoleOrmEntity {
  @PrimaryColumn({
    name: 'user_id',
    type: 'uuid',
  })
  userId: string;

  @PrimaryColumn({
    name: 'role_id',
    type: 'uuid',
  })
  roleId: string;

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
}
