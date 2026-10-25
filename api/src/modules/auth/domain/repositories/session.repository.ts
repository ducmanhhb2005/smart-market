import { Session } from '../entities/session.entity';

export const SESSION_REPOSITORY = Symbol('SESSION_REPOSITORY');

export interface SessionRepository {
  findById(id: string): Promise<Session | null>;

  findByUserId(userId: string): Promise<Session[]>;

  findActiveByUserId(userId: string): Promise<Session[]>;

  findActiveByDeviceId(deviceId: string): Promise<Session[]>;

  save(session: Session): Promise<Session>;

  revoke(id: string, reason?: string): Promise<void>;

  revokeAllByUserId(userId: string, reason?: string): Promise<void>;

  delete(id: string): Promise<void>;
}
