import {
  Column,
  CreateDateColumn,
  DeleteDateColumn,
  Entity,
  Index,
  PrimaryGeneratedColumn,
  UpdateDateColumn,
} from 'typeorm';

@Entity('session_tokens')
@Index('idx_session_tokens_session_id', ['sessionId'])
@Index('idx_session_tokens_expires_at', ['expiresAt'])
@Index('idx_session_tokens_revoked_at', ['revokedAt'])
@Index('uq_session_tokens_token_hash', ['tokenHash'], { unique: true })
export class SessionTokenOrmEntity {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({
    name: 'session_id',
    type: 'uuid',
  })
  sessionId: string;

  @Column({
    name: 'token_hash',
    type: 'varchar',
    length: 128,
  })
  tokenHash: string;

  @Column({
    type: 'varchar',
    length: 32,
  })
  type: string;

  @Column({
    name: 'expires_at',
    type: 'timestamptz',
  })
  expiresAt: Date;

  @Column({
    name: 'issued_at',
    type: 'timestamptz',
  })
  issuedAt: Date;

  @Column({
    name: 'revoked_at',
    type: 'timestamptz',
    nullable: true,
  })
  revokedAt: Date | null;

  @Column({
    name: 'replaced_by_token_id',
    type: 'uuid',
    nullable: true,
  })
  replacedByTokenId: string | null;

  @Column({
    name: 'reuse_detected_at',
    type: 'timestamptz',
    nullable: true,
  })
  reuseDetectedAt: Date | null;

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
