import { DataSource } from 'typeorm';

import { AuthorizationRepository } from '../../../domain/repositories/authorization.repository';

export class AuthorizationRepositoryImpl implements AuthorizationRepository {
  constructor(private readonly dataSource: DataSource) {}

  async userHasPermission(
    userId: string,
    permissionCode: string,
  ): Promise<boolean> {
    const result = await this.dataSource.query(
      `
        SELECT 1
        FROM user_roles ur
        INNER JOIN role_permissions rp
          ON rp.role_id = ur.role_id
        INNER JOIN permissions p
          ON p.id = rp.permission_id
        WHERE ur.user_id = $1
          AND p.code = $2
        LIMIT 1
      `,
      [userId, permissionCode],
    );

    return result.length > 0;
  }
}
