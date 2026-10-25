import {
  Column,
  CreateDateColumn,
  DeleteDateColumn,
  Entity,
  Index,
  PrimaryGeneratedColumn,
  UpdateDateColumn,
} from 'typeorm';

@Entity('devices')
@Index('idx_devices_user_id', ['userId'])
@Index('idx_devices_status', ['status'])
@Index('idx_devices_last_seen_at', ['lastSeenAt'])
@Index('uq_devices_user_fingerprint', ['userId', 'deviceFingerprint'], {
  unique: true,
  where: '"device_fingerprint" IS NOT NULL',
})
export class DeviceOrmEntity {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({
    name: 'user_id',
    type: 'uuid',
  })
  userId: string;

  @Column({
    name: 'device_fingerprint',
    type: 'varchar',
    length: 255,
    nullable: true,
  })
  deviceFingerprint: string | null;

  @Column({
    name: 'device_type',
    type: 'varchar',
    length: 32,
  })
  deviceType: string;

  @Column({
    type: 'varchar',
    length: 100,
    nullable: true,
  })
  platform: string | null;

  @Column({
    name: 'platform_version',
    type: 'varchar',
    length: 100,
    nullable: true,
  })
  platformVersion: string | null;

  @Column({
    name: 'app_version',
    type: 'varchar',
    length: 100,
    nullable: true,
  })
  appVersion: string | null;

  @Column({
    name: 'device_name',
    type: 'varchar',
    length: 150,
    nullable: true,
  })
  deviceName: string | null;

  @Column({
    type: 'varchar',
    length: 150,
    nullable: true,
  })
  model: string | null;

  @Column({
    type: 'varchar',
    length: 100,
    nullable: true,
  })
  manufacturer: string | null;

  @Column({
    type: 'varchar',
    length: 150,
    nullable: true,
  })
  browser: string | null;

  @Column({
    name: 'ip_address',
    type: 'varchar',
    length: 64,
    nullable: true,
  })
  ipAddress: string | null;

  @Column({
    type: 'varchar',
    length: 10,
    nullable: true,
  })
  country: string | null;

  @Column({
    type: 'varchar',
    length: 100,
    nullable: true,
  })
  timezone: string | null;

  @Column({
    type: 'boolean',
    default: false,
  })
  trusted: boolean;

  @Column({
    type: 'varchar',
    length: 32,
  })
  status: string;

  @Column({
    name: 'last_seen_at',
    type: 'timestamptz',
    nullable: true,
  })
  lastSeenAt: Date | null;

  @CreateDateColumn({
    name: 'created_at',
    type: 'timestamptz',
  })
  createdAt: Date;

  @UpdateDateColumn({
    name: 'updated_at',
    type: 'timestamptz',
  })
  updatedAt: Date;

  @DeleteDateColumn({
    name: 'deleted_at',
    type: 'timestamptz',
    nullable: true,
  })
  deletedAt: Date | null;
}
