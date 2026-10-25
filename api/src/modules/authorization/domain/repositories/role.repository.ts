import { Role } from '../entities/role.entity';

export const ROLE_REPOSITORY = Symbol('ROLE_REPOSITORY');

export interface RoleRepository {
  findById(id: string): Promise<Role | null>;

  findByCode(code: string): Promise<Role | null>;

  findMany(input: { offset: number; limit: number }): Promise<{
    items: Role[];
    total: number;
  }>;

  save(role: Role): Promise<Role>;

  delete(id: string): Promise<void>;
}
