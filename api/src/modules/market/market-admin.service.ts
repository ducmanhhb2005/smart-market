import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { DataSource, QueryFailedError } from 'typeorm';
import { choice, object, uuid, word } from './market-input';
import { marketFoods } from './market-foods';
import { MarketAiService } from './market-ai.service';

@Injectable()
export class MarketAdminService {
  constructor(
    private readonly database: DataSource,
    private readonly ai: MarketAiService,
  ) {}

  async view(userId: string, search = '', pageValue = '1') {
    const page = Number(pageValue);
    if (
      typeof search !== 'string' ||
      search.length > 120 ||
      !Number.isSafeInteger(page) ||
      page < 1 ||
      page > 10000
    ) {
      throw new BadRequestException('Bộ lọc không hợp lệ.');
    }
    const query = search.trim();
    const [users, filtered, summaryRows, catalog, audit, foods] =
      await Promise.all([
        this.database.query<
          {
            id: string;
            email: string;
            name: string;
            status: string;
            isAdmin: boolean;
          }[]
        >(
          `
        SELECT u.id, u.email, COALESCE(p.display_name, u.username, split_part(u.email, '@', 1)) AS name,
          u.status, EXISTS (
            SELECT 1 FROM user_roles ur JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id AND r.code = 'admin'
          ) AS "isAdmin"
        FROM users u LEFT JOIN user_profiles p ON p.user_id = u.id
        WHERE u.deleted_at IS NULL AND
          ($1 = '' OR strpos(lower(u.email), lower($1)) > 0 OR
           strpos(lower(COALESCE(p.display_name, u.username, '')), lower($1)) > 0 OR u.id::text = $1)
        ORDER BY u.created_at DESC, u.id LIMIT 20 OFFSET $2
      `,
          [query, (page - 1) * 20],
        ),
        this.database.query<{ count: number }[]>(
          `
        SELECT count(*)::int AS count FROM users u LEFT JOIN user_profiles p ON p.user_id = u.id
        WHERE u.deleted_at IS NULL AND
          ($1 = '' OR strpos(lower(u.email), lower($1)) > 0 OR
           strpos(lower(COALESCE(p.display_name, u.username, '')), lower($1)) > 0 OR u.id::text = $1)
      `,
          [query],
        ),
        this.database.query<
          { users: number; activeUsers: number; families: number }[]
        >(`
        SELECT (SELECT count(*)::int FROM users WHERE deleted_at IS NULL) AS users,
          (SELECT count(*)::int FROM users WHERE deleted_at IS NULL AND status = 'active') AS "activeUsers",
          (SELECT count(*)::int FROM market_groups) AS families
      `),
        this.database.query<{ id: string; name: string; kind: string }[]>(
          'SELECT id, name, kind FROM market_catalog ORDER BY name',
        ),
        this.database.query<
          {
            id: string;
            action: string;
            actor: string | null;
            createdAt: string;
          }[]
        >(`
        SELECT a.id, a.action, u.email AS actor, a.created_at AS "createdAt"
        FROM market_audit a LEFT JOIN users u ON u.id = a.user_id ORDER BY a.created_at DESC LIMIT 100
      `),
        marketFoods(this.database),
      ]);
    return {
      userId,
      users,
      page,
      total: filtered[0].count,
      summary: summaryRows[0],
      catalog,
      audit,
      foods,
      ai: { configured: this.ai.configured, model: this.ai.model },
    };
  }

  async act(userId: string, body: unknown): Promise<{ ok: true }> {
    const input = object(body);
    const action = word(input, 'action', 50);
    const payload = object(input.payload ?? {});
    try {
      await this.database.transaction(async (transaction) => {
        if (action === 'food.save') {
          const name = word(payload, 'name');
          const categoryId = uuid(payload, 'categoryId');
          const unitId = uuid(payload, 'unitId');
          const [refs] = await transaction.query<{ valid: boolean }[]>(
            `
            SELECT EXISTS(SELECT 1 FROM market_catalog WHERE id = $1 AND kind = 'category')
              AND EXISTS(SELECT 1 FROM market_catalog WHERE id = $2 AND kind = 'unit') AS valid
          `,
            [categoryId, unitId],
          );
          if (!refs.valid)
            throw new BadRequestException('Chọn danh mục và đơn vị đo hợp lệ.');
          if (payload.id) {
            const [updated] = await transaction.query<{ id: string }[]>(
              'WITH updated AS (UPDATE market_foods SET name = $2, category_id = $3, unit_id = $4 WHERE id = $1 RETURNING id) SELECT id FROM updated',
              [uuid(payload), name, categoryId, unitId],
            );
            if (!updated)
              throw new NotFoundException('Không tìm thấy thực phẩm.');
          } else {
            await transaction.query(
              'INSERT INTO market_foods(name, category_id, unit_id) VALUES ($1, $2, $3)',
              [name, categoryId, unitId],
            );
          }
        } else if (action === 'food.delete') {
          const id = uuid(payload);
          const [entry] = await transaction.query<{ id: string }[]>(
            'SELECT id FROM market_foods WHERE id = $1 FOR UPDATE',
            [id],
          );
          if (!entry) throw new NotFoundException('Không tìm thấy thực phẩm.');
          await transaction.query('DELETE FROM market_foods WHERE id = $1', [
            id,
          ]);
        } else if (action === 'catalog.save') {
          const name = word(payload, 'name', 60);
          const kind = choice(payload, 'kind', ['category', 'unit']);
          if (payload.id) {
            const id = uuid(payload);
            const found = await transaction.query<{ id: string }[]>(
              'SELECT id FROM market_catalog WHERE id = $1 AND kind = $2 FOR UPDATE',
              [id, kind],
            );
            if (!found.length)
              throw new NotFoundException('Không tìm thấy mục.');
            await transaction.query(
              'UPDATE market_catalog SET name = $2 WHERE id = $1',
              [id, name],
            );
          } else {
            await transaction.query(
              'INSERT INTO market_catalog(kind, name) VALUES ($1, $2)',
              [kind, name],
            );
          }
        } else if (action === 'catalog.delete') {
          const id = uuid(payload);
          const found = await transaction.query<{ id: string }[]>(
            'SELECT id FROM market_catalog WHERE id = $1 FOR UPDATE',
            [id],
          );
          if (!found.length) throw new NotFoundException('Không tìm thấy mục.');
          await transaction.query('DELETE FROM market_catalog WHERE id = $1', [
            id,
          ]);
        } else if (
          ['user.status', 'user.role', 'user.delete'].includes(action)
        ) {
          const target = uuid(payload);
          if (target === userId)
            throw new ForbiddenException(
              'Không thể thay đổi quyền hoặc trạng thái của chính bạn.',
            );
          await transaction.query('SELECT pg_advisory_xact_lock(329104)');
          const allowed = await transaction.query<{ id: string }[]>(
            `
            SELECT u.id FROM users u JOIN user_roles ur ON ur.user_id = u.id
            JOIN roles r ON r.id = ur.role_id WHERE u.id = $1 AND u.status = 'active'
              AND u.deleted_at IS NULL AND r.code = 'admin'
          `,
            [userId],
          );
          if (!allowed.length)
            throw new ForbiddenException('Bạn không còn quyền quản trị.');
          const rows = await transaction.query<{ id: string }[]>(
            'SELECT id FROM users WHERE id = $1 AND deleted_at IS NULL FOR UPDATE',
            [target],
          );
          if (!rows.length)
            throw new NotFoundException('Tài khoản không tồn tại.');
          if (action === 'user.role') {
            const role = choice(payload, 'role', ['user', 'admin']);
            await transaction.query(
              `DELETE FROM user_roles WHERE user_id = $1 AND role_id IN (SELECT id FROM roles WHERE code IN ('user', 'admin'))`,
              [target],
            );
            await transaction.query(
              'INSERT INTO user_roles(user_id, role_id) SELECT $1, id FROM roles WHERE code = $2',
              [target, role],
            );
          } else {
            if (action === 'user.delete') {
              await transaction.query(
                `UPDATE users SET deleted_at = now(), status = 'inactive' WHERE id = $1`,
                [target],
              );
            } else {
              const status = choice(payload, 'status', [
                'active',
                'inactive',
                'suspended',
              ]);
              await transaction.query(
                'UPDATE users SET status = $2, updated_at = now() WHERE id = $1',
                [target, status],
              );
            }
            await transaction.query(
              `UPDATE sessions SET status = 'revoked', revoked_at = now(), revoke_reason = 'admin_account_change' WHERE user_id = $1 AND status = 'active'`,
              [target],
            );
          }
        } else {
          throw new BadRequestException('Thao tác quản trị không hợp lệ.');
        }
        await transaction.query(
          'INSERT INTO market_audit(user_id, action) VALUES ($1, $2)',
          [userId, action],
        );
      });
    } catch (error) {
      if (error instanceof QueryFailedError) {
        const code = (error.driverError as { code?: string }).code;
        if (code === '23505') throw new ConflictException('Tên đã tồn tại.');
        if (code === '23503')
          throw new ConflictException(
            'Danh mục hoặc đơn vị đang được một thực phẩm sử dụng.',
          );
      }
      throw error;
    }
    return { ok: true };
  }
}
