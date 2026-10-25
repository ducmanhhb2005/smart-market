import { User } from '../entities/user.entity';

export const USER_REPOSITORY = Symbol('USER_REPOSITORY');

export interface UserRepository {
  findById(id: string): Promise<User | null>;

  findByEmail(email: string): Promise<User | null>;

  findByUsername(username: string): Promise<User | null>;

  findMany(input: { offset: number; limit: number }): Promise<{
    items: User[];
    total: number;
  }>;

  existsByEmail(email: string): Promise<boolean>;

  existsByUsername(username: string): Promise<boolean>;

  save(user: User): Promise<User>;

  delete(id: string): Promise<void>;
}
