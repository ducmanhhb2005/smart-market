import { Permission } from '../entities/permission.entity';

export const PERMISSION_REPOSITORY = Symbol('PERMISSION_REPOSITORY');

export interface PermissionRepository {
  findById(id: string): Promise<Permission | null>;

  findByCode(code: string): Promise<Permission | null>;

  findMany(input: { offset: number; limit: number }): Promise<{
    items: Permission[];
    total: number;
  }>;
}
