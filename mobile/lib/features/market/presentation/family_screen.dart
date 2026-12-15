import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_widgets.dart';
import 'package:smart_market/ui/ui.dart';

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final family = data.child('family');
      if (family == null) {
        final pending = data.text('pendingFamily');
        return MarketPage(
          title: 'Gia đình của tôi',
          subtitle: 'Cùng nhau lên kế hoạch và phân công',
          onRefresh: () => marketRefresh(ref),
          children: [
            MarketEmpty(
              title: pending.isEmpty
                  ? 'Bắt đầu cùng gia đình'
                  : 'Đang chờ duyệt',
              detail: pending.isEmpty
                  ? 'Tạo nhóm riêng hoặc nhập mã mời từ trưởng nhóm.'
                  : 'Yêu cầu tham gia $pending đang chờ trưởng nhóm xác nhận.',
              icon: Icons.people_outline,
            ),
            if (pending.isNotEmpty)
              AppButton(
                label: 'Hủy yêu cầu',
                variant: AppButtonVariant.secondary,
                onPressed: () =>
                    marketAction(context, ref, 'family.cancel', const {}),
              ),
            AppButton(
              label: 'Tạo nhóm gia đình',
              icon: Icons.add,
              onPressed: () => _familyForm(context, ref, null),
            ),
            AppButton(
              label: 'Tham gia bằng mã mời',
              variant: AppButtonVariant.secondary,
              onPressed: () {
                pushMarket(
                  context,
                  MarketEditor(
                    title: 'Tham gia nhóm gia đình',
                    subtitle: 'Nhận mã mời từ Trưởng nhóm',
                    button: 'Gửi yêu cầu tham gia',
                    banner: const MarketEmpty(
                      title: 'Mã mời gia đình',
                      detail: 'Khi được chấp nhận, bạn sẽ truy cập các danh sách và lịch chung.',
                      icon: Icons.mail_outline,
                    ),
                    fields: const [
                      MarketField(
                        'inviteCode',
                        'Mã mời gia đình',
                        placeholder: 'FAMILY2026',
                      ),
                    ],
                    save: (values) =>
                        marketAction(context, ref, 'family.join', values),
                  ),
                );
              },
            ),
          ],
        );
      }
      final owner = family.flag('isOwner');
      final members = family.rows('members');
      return MarketPage(
        title: 'Gia đình của tôi',
        subtitle: 'Cùng nhau lên kế hoạch và phân công',
        onRefresh: () => marketRefresh(ref),
        trailing: owner
            ? IconButton(
                tooltip: 'Sửa tên nhóm',
                onPressed: () => _familyForm(context, ref, family),
                icon: const Icon(Icons.edit_outlined),
              )
            : null,
        footer: owner
            ? AppButton(
                label: 'Mời thành viên',
                icon: Icons.person_add_alt,
                onPressed: () => openUpdate(context, MarketUpdateScreen.s48),
              )
            : null,
        children: [
          HeroCard(
            title: 'Nhóm gia đình',
            value: family.name,
            caption: owner
                ? "${members.length} thành viên · Mã mời: ${family.text('inviteCode')}"
                : '${members.length} thành viên',
            onTap: owner
                ? () => openUpdate(context, MarketUpdateScreen.s48)
                : null,
          ),
          if (family.text('description').isNotEmpty)
            AppCard(child: Text(family.text('description'))),
          const MarketSectionTitle('Thành viên'),
          for (final member in members)
            MarketRow(
              title: member.name,
              icon: Icons.person_outline,
              subtitle: member.id == family.text('ownerId')
                  ? 'Trưởng nhóm'
                  : 'Thành viên',
              lead: InitialsAvatar(
                initials: member.name
                    .trim()
                    .split(RegExp(r'\s+'))
                    .where((word) => word.isNotEmpty)
                    .take(2)
                    .map((word) => word.characters.first.toUpperCase())
                    .join(),
                size: AppSizes.avatarSmall,
              ),
            ),
          if (owner)
            AppButton(
              label: 'Thành viên & phân quyền',
              variant: AppButtonVariant.secondary,
              onPressed: () => pushMarket(context, const _MembersScreen()),
            )
          else
            AppButton(
              label: 'Rời nhóm',
              variant: AppButtonVariant.danger,
              onPressed: () async {
                if (await confirmMarket(context, 'Rời nhóm gia đình?') &&
                    context.mounted) {
                  await marketAction(context, ref, 'family.leave', const {});
                }
              },
            ),
        ],
      );
    },
  );
}

void _familyForm(BuildContext context, WidgetRef ref, MarketRecord? family) {
  if (family == null) {
    openUpdate(context, MarketUpdateScreen.s46);
    return;
  }
  pushMarket(
    context,
    MarketEditor(
      title: 'Sửa tên nhóm',
      subtitle: 'Cùng chia sẻ công việc đi chợ',
      button: 'Lưu thay đổi',
      banner: const MarketEmpty(
        title: 'Cùng đi chợ',
        detail: 'Trưởng nhóm có thể mời, duyệt và phân công cho thành viên.',
        icon: Icons.people_outline,
      ),
      fields: [
        MarketField(
          'name',
          'Tên nhóm gia đình',
          initial: family.name,
          placeholder: 'Nhà của Minh Anh',
        ),
      ],
      save: (values) => marketAction(context, ref, 'family.rename', values),
    ),
  );
}

class _MembersScreen extends StatelessWidget {
  const _MembersScreen();

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final family = data.child('family');
      if (family == null || !family.flag('isOwner')) {
        return const MarketPage(
          title: 'Thành viên & phân quyền',
          back: true,
          children: [
            MarketEmpty(
              title: 'Quyền trưởng nhóm',
              detail: 'Chỉ trưởng nhóm được quản lý thành viên và lời mời.',
            ),
          ],
        );
      }
      return MarketPage(
        title: 'Thành viên & phân quyền',
        subtitle: family.name,
        back: true,
        onRefresh: () => marketRefresh(ref),
        footer: AppButton(
          label: 'Mời thành viên',
          icon: Icons.add,
          onPressed: () => openUpdate(context, MarketUpdateScreen.s48),
        ),
        children: [
          HeroCard(
            title: 'Nhóm gia đình',
            value: family.name,
            caption: "${family.rows('members').length} thành viên",
          ),
          const MarketSectionTitle('Thành viên'),
          for (final member in family.rows('members'))
            MarketRow(
              title: member.name,
              icon: Icons.person_outline,
              subtitle: member.id == family.text('ownerId')
                  ? 'Trưởng nhóm · Đang hoạt động'
                  : 'Thành viên',
              onTap: () =>
                  openUpdate(context, MarketUpdateScreen.s50, data: member.id),
              trailing: member.id == family.text('ownerId')
                  ? null
                  : PopupMenuButton<String>(
                      tooltip: 'Quản lý ${member.name}',
                      onSelected: (action) async {
                        if (await confirmMarket(
                              context,
                              action == 'family.transfer'
                                  ? 'Chuyển quyền cho ${member.name}?'
                                  : 'Xóa ${member.name} khỏi nhóm?',
                            ) &&
                            context.mounted) {
                          await marketAction(context, ref, action, {
                            'memberId': member.id,
                          });
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'family.transfer',
                          child: Text('Chuyển quyền trưởng nhóm'),
                        ),
                        PopupMenuItem(
                          value: 'family.remove',
                          child: Text('Xóa khỏi nhóm'),
                        ),
                      ],
                    ),
            ),
          const MarketSectionTitle('Yêu cầu tham gia'),
          if (family.rows('requests').isEmpty)
            const MarketEmpty(
              title: 'Không có yêu cầu chờ',
              detail: 'Yêu cầu mới sẽ xuất hiện tại đây.',
              icon: Icons.mail_outline,
            ),
          for (final request in family.rows('requests'))
            MarketRow(
              title: request.name,
              icon: Icons.person_add_outlined,
              subtitle: 'Đang chờ duyệt',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Từ chối',
                    icon: const Icon(Icons.close),
                    onPressed: () => marketAction(
                      context,
                      ref,
                      'family.review',
                      {'memberId': request.id, 'accept': false},
                    ),
                  ),
                  IconButton(
                    tooltip: 'Chấp nhận',
                    icon: const Icon(Icons.check),
                    onPressed: () => marketAction(
                      context,
                      ref,
                      'family.review',
                      {'memberId': request.id, 'accept': true},
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
