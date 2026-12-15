import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { randomBytes } from 'node:crypto';
import { DataSource, EntityManager } from 'typeorm';
import { AccountMailer } from '../auth/infrastructure/account-mailer.service';
import { requireOwner } from './market-action-rules';
import { applyMarketAction, preferences } from './market-actions';
import { MarketAiService } from './market-ai.service';
import {
  marketFoods,
  personalMarketFoods,
  rememberMarketFood,
} from './market-foods';
import {
  dateOnly,
  object,
  toggle,
  uuid,
  word,
  type MarketPayload,
} from './market-input';
import {
  calendarDay,
  marketNotices,
  marketReport,
  recipeCoverage,
} from './market-reports';
import {
  defaultPreferences,
  marketData,
  type MarketData,
  type MarketMember,
  type MarketPreferences,
} from './market.types';

interface GroupRow {
  id: string;
  name: string;
  ownerId: string;
  inviteCode: string;
  data: Partial<MarketData>;
}

@Injectable()
export class MarketService {
  constructor(
    private readonly database: DataSource,
    private readonly ai: MarketAiService,
    private readonly mailer: AccountMailer,
  ) {}

  private async group(
    manager: EntityManager,
    userId: string,
    lock = false,
  ): Promise<GroupRow | undefined> {
    const rows = await manager.query<GroupRow[]>(
      `
      SELECT g.id, g.name, g.owner_id AS "ownerId", g.invite_code AS "inviteCode", g.data
      FROM market_groups g JOIN market_members m ON m.group_id = g.id
      WHERE m.user_id = $1 ${lock ? 'FOR UPDATE OF g' : ''}
    `,
      [userId],
    );
    return rows[0];
  }

  private people(
    manager: EntityManager,
    groupId: string,
    pending = false,
  ): Promise<MarketMember[]> {
    const table = pending ? 'market_join_requests' : 'market_members';
    return manager.query<MarketMember[]>(
      `
      SELECT u.id, COALESCE(NULLIF(p.display_name, ''), u.username, split_part(u.email, '@', 1)) AS name
      FROM ${table} m JOIN users u ON m.user_id = u.id
      LEFT JOIN user_profiles p ON p.user_id = u.id
      WHERE m.group_id = $1 AND u.deleted_at IS NULL ORDER BY name, u.id
    `,
      [groupId],
    );
  }

  async view(userId: string) {
    const manager = this.database.manager;
    const group = await this.group(manager, userId);
    const isOwner = group?.ownerId === userId;
    const [
      prefRows,
      pending,
      members,
      requests,
      catalog,
      foods,
      personalFoods,
    ] = await Promise.all([
      manager.query<{ data: MarketPreferences }[]>(
        'SELECT data FROM market_preferences WHERE user_id = $1',
        [userId],
      ),
      manager.query<{ name: string }[]>(
        `
        SELECT g.name FROM market_join_requests r JOIN market_groups g ON g.id = r.group_id
        WHERE r.user_id = $1
      `,
        [userId],
      ),
      group ? this.people(manager, group.id) : [],
      group && isOwner ? this.people(manager, group.id, true) : [],
      manager.query<{ id: string; kind: string; name: string }[]>(
        'SELECT id, kind, name FROM market_catalog ORDER BY name',
      ),
      marketFoods(manager),
      personalMarketFoods(manager, userId),
    ]);
    const settings = { ...defaultPreferences, ...prefRows[0]?.data };
    const state = marketData(group?.data);
    return {
      userId,
      family: group
        ? {
            id: group.id,
            name: group.name,
            ownerId: group.ownerId,
            inviteCode: isOwner ? group.inviteCode : null,
            isOwner,
            members,
            requests,
            description: state.description,
          }
        : null,
      pendingFamily: pending[0]?.name ?? null,
      lists: state.lists,
      listHistory: state.listHistory,
      usageHistory: state.usage,
      purchaseHistory: state.purchases,
      importedPurchases: state.importedPurchases,
      fridge: state.fridge,
      recipes: state.recipes.map(({ savedBy, ...recipe }) => ({
        ...recipe,
        ...recipeCoverage({ ...recipe, savedBy }, state.fridge),
        saved: savedBy.includes(userId),
      })),
      meals: state.meals,
      notifications: marketNotices(state, userId, settings),
      settings,
      catalog,
      foods,
      personalFoods,
    };
  }

  async suggest(userId: string, body: unknown) {
    const input = object(body);
    const prompt = word(input, 'prompt', 500);
    const previous = Array.isArray(input.previous)
      ? input.previous.slice(0, 30).map((id: unknown) => uuid({ id }))
      : [];
    const group = await this.group(this.database.manager, userId);
    if (!group)
      throw new ForbiddenException(
        'Hãy tham gia một nhóm gia đình trước khi lập thực đơn.',
      );
    const state = marketData(group.data);
    const result = await this.ai.suggest(
      group.id,
      prompt,
      state.recipes,
      state.fridge,
      previous,
    );
    await this.database.query(
      'INSERT INTO market_audit(user_id, action) VALUES ($1, $2)',
      [userId, 'ai.suggest'],
    );
    return result;
  }

  async report(userId: string, input: MarketPayload) {
    const from =
      input.from === undefined ? calendarDay(-6) : dateOnly(input, 'from');
    const to = input.to === undefined ? calendarDay() : dateOnly(input, 'to');
    if (from > to)
      throw new BadRequestException('Ngày bắt đầu phải trước ngày kết thúc.');
    const group = await this.group(this.database.manager, userId);
    return marketReport(marketData(group?.data), from, to);
  }

  async image(userId: string, id: string) {
    const [row] = await this.database.query<{ content: Buffer }[]>(
      `
      SELECT i.content FROM market_recipe_images i JOIN market_members m ON m.group_id = i.group_id
      WHERE i.id = $1 AND m.user_id = $2
    `,
      [id, userId],
    );
    if (!row) throw new NotFoundException('Không tìm thấy ảnh.');
    return { data: row.content.toString('base64') };
  }

  async act(userId: string, body: unknown, photo?: Buffer) {
    const request = object(body);
    const action = word(request, 'action', 50);
    const payload = object(request.payload ?? {});
    await this.database.transaction(async (manager) => {
      if (action === 'preferences.save') {
        await manager.query(
          `
          INSERT INTO market_preferences(user_id, data) VALUES ($1, $2)
          ON CONFLICT (user_id) DO UPDATE SET data = EXCLUDED.data
        `,
          [userId, JSON.stringify(preferences(payload))],
        );
      } else if (action.startsWith('family.')) {
        await this.family(manager, userId, action, payload);
      } else {
        const group = await this.group(manager, userId, true);
        if (!group)
          throw new ForbiddenException(
            'Hãy tạo hoặc tham gia một nhóm gia đình.',
          );
        const state = marketData(group.data);
        const operation =
          payload.requestId === undefined
            ? null
            : `${action}:${uuid(payload, 'requestId')}`;
        if (operation && state.completedOperations.includes(operation)) return;
        const editsImage =
          action === 'recipe.save' || action === 'recipe.delete';
        const oldImage = editsImage
          ? state.recipes.find((row) => row.id === payload.id)?.imageId
          : undefined;
        const personalFood = applyMarketAction(
          state,
          {
            id: userId,
            isOwner: group.ownerId === userId,
            members: await this.people(manager, group.id),
          },
          action,
          payload,
        );
        if (operation) {
          state.completedOperations.unshift(operation);
          state.completedOperations.length = Math.min(
            state.completedOperations.length,
            250,
          );
        }
        if (photo) {
          const png = photo
            .subarray(0, 8)
            .equals(Buffer.from('89504e470d0a1a0a', 'hex'));
          const jpg = photo.subarray(0, 3).equals(Buffer.from('ffd8ff', 'hex'));
          const webp =
            photo.toString('ascii', 0, 4) === 'RIFF' &&
            photo.toString('ascii', 8, 12) === 'WEBP';
          if (!png && !jpg && !webp)
            throw new BadRequestException('Chỉ hỗ trợ ảnh JPG, PNG hoặc WebP.');
          const recipe = payload.id
            ? state.recipes.find((row) => row.id === payload.id)
            : state.recipes.at(-1);
          if (!recipe) throw new NotFoundException('Không tìm thấy công thức.');
          const [image] = await manager.query<{ id: string }[]>(
            'INSERT INTO market_recipe_images(group_id, content) VALUES ($1, $2) RETURNING id',
            [group.id, photo],
          );
          recipe.imageId = image.id;
          recipe.imageUrl = '';
        }
        if (
          oldImage &&
          (photo || action === 'recipe.delete' || payload.removeImage === true)
        ) {
          await manager.query(
            'DELETE FROM market_recipe_images WHERE id = $1 AND group_id = $2',
            [oldImage, group.id],
          );
        }
        await manager.query(
          'UPDATE market_groups SET data = $2 WHERE id = $1',
          [group.id, JSON.stringify(state)],
        );
        if (personalFood) await rememberMarketFood(manager, userId, personalFood);
      }
      await manager.query(
        'INSERT INTO market_audit(user_id, action) VALUES ($1, $2)',
        [userId, action],
      );
    });
    return this.view(userId);
  }

  private async family(
    manager: EntityManager,
    userId: string,
    action: string,
    payload: MarketPayload,
  ) {
    if (action === 'family.create' || action === 'family.join') {
      await manager.query('SELECT id FROM users WHERE id = $1 FOR UPDATE', [
        userId,
      ]);
      if (await this.group(manager, userId))
        throw new ConflictException('Bạn đã ở trong một nhóm gia đình.');
      if (action === 'family.create') {
        const [created] = await manager.query<{ id: string }[]>(
          `
          INSERT INTO market_groups(name, owner_id, invite_code, data) VALUES ($1, $2, $3, $4) RETURNING id
        `,
          [
            word(payload, 'name', 100),
            userId,
            randomBytes(6).toString('hex').toUpperCase(),
            JSON.stringify({
              description: word(payload, 'description', 500, false),
            }),
          ],
        );
        await manager.query(
          'INSERT INTO market_members(user_id, group_id) VALUES ($1, $2)',
          [userId, created.id],
        );
        await manager.query(
          'DELETE FROM market_join_requests WHERE user_id = $1',
          [userId],
        );
        return;
      }
      const [target] = await manager.query<{ id: string }[]>(
        'SELECT id FROM market_groups WHERE invite_code = $1',
        [word(payload, 'inviteCode', 16).toUpperCase()],
      );
      if (!target) throw new NotFoundException('Mã mời không hợp lệ.');
      await manager.query(
        `
        INSERT INTO market_join_requests(user_id, group_id) VALUES ($1, $2)
        ON CONFLICT (user_id) DO UPDATE SET group_id = EXCLUDED.group_id, requested_at = now()
      `,
        [userId, target.id],
      );
      return;
    }
    if (action === 'family.cancel') {
      await manager.query(
        'DELETE FROM market_join_requests WHERE user_id = $1',
        [userId],
      );
      return;
    }
    const group = await this.group(manager, userId, true);
    if (!group) throw new NotFoundException('Không tìm thấy nhóm gia đình.');
    if (action === 'family.leave') {
      if (group.ownerId === userId)
        throw new ForbiddenException(
          'Trưởng nhóm cần chuyển quyền trước khi rời nhóm.',
        );
      await this.removeMember(manager, group, userId);
      return;
    }
    requireOwner({ isOwner: group.ownerId === userId });
    if (action === 'family.invite') {
      const email = word(payload, 'email', 254).toLowerCase();
      const message = word(payload, 'message', 500, false);
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
        throw new BadRequestException('Địa chỉ email không hợp lệ.');
      }
      const [recent] = await manager.query<{ count: number }[]>(
        "SELECT count(*)::int AS count FROM market_audit WHERE user_id = $1 AND action = 'family.invite' AND created_at > now() - interval '1 minute'",
        [userId],
      );
      if (recent.count >= 3)
        throw new BadRequestException(
          'Vui lòng đợi một phút trước khi gửi thêm lời mời.',
        );
      await this.mailer.send(
        email,
        'Lời mời tham gia Đi chợ thông minh',
        `Bạn được mời tham gia nhóm ${group.name} với vai trò Thành viên.\nMã mời: ${group.inviteCode}\nMở tab Gia đình và nhập mã mời để gửi yêu cầu tham gia.${message ? `\n\n${message}` : ''}`,
      );
      return;
    }
    if (action === 'family.rename') {
      await manager.query('UPDATE market_groups SET name = $2 WHERE id = $1', [
        group.id,
        word(payload, 'name', 100),
      ]);
      return;
    }
    if (action === 'family.rotate') {
      await manager.query(
        'UPDATE market_groups SET invite_code = $2 WHERE id = $1',
        [group.id, randomBytes(6).toString('hex').toUpperCase()],
      );
      return;
    }
    const memberId = uuid(payload, 'memberId');
    if (action === 'family.review') {
      const [request] = await manager.query<{ user_id: string }[]>(
        'SELECT user_id FROM market_join_requests WHERE user_id = $1 AND group_id = $2 FOR UPDATE',
        [memberId, group.id],
      );
      if (!request)
        throw new NotFoundException('Không còn yêu cầu tham gia này.');
      if (toggle(payload, 'accept')) {
        const added = await manager.query<{ user_id: string }[]>(
          'INSERT INTO market_members(user_id, group_id) VALUES ($1, $2) ON CONFLICT DO NOTHING RETURNING user_id',
          [memberId, group.id],
        );
        if (!added.length)
          throw new ConflictException('Thành viên đã tham gia một nhóm khác.');
      }
      await manager.query(
        'DELETE FROM market_join_requests WHERE user_id = $1 AND group_id = $2',
        [memberId, group.id],
      );
      return;
    }
    const members = await this.people(manager, group.id);
    if (
      memberId === group.ownerId ||
      !members.some((member) => member.id === memberId)
    ) {
      throw new BadRequestException('Thành viên không hợp lệ.');
    }
    if (action === 'family.remove') {
      await this.removeMember(manager, group, memberId);
    } else if (action === 'family.transfer') {
      await manager.query(
        'UPDATE market_groups SET owner_id = $2 WHERE id = $1',
        [group.id, memberId],
      );
    } else {
      throw new BadRequestException('Thao tác nhóm không hợp lệ.');
    }
  }

  private async removeMember(
    manager: EntityManager,
    group: GroupRow,
    memberId: string,
  ) {
    const state = marketData(group.data);
    for (const item of state.lists.flatMap((list) => list.items)) {
      if (item.assigneeId === memberId) item.assigneeId = null;
    }
    await manager.query(
      'DELETE FROM market_members WHERE user_id = $1 AND group_id = $2',
      [memberId, group.id],
    );
    await manager.query('UPDATE market_groups SET data = $2 WHERE id = $1', [
      group.id,
      JSON.stringify(state),
    ]);
  }
}
