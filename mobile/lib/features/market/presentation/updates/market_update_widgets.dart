import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/storage/key_value_store.dart';
import 'package:smart_market/features/market/market_model.dart';
import 'package:smart_market/features/market/market_planning.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/ui/ui.dart';

const updateWidth = 390.0;

void openUpdate(
  BuildContext context,
  MarketUpdateScreen screen, {
  Object? data,
}) {
  unawaited(
    context.push<void>(AppRoutes.marketUpdate(screen.code), extra: data),
  );
}

String updateMoney(num amount) => NumberFormat.currency(
  locale: 'vi_VN',
  symbol: '₫',
  decimalDigits: 0,
).format(amount);

String updateAmount(num amount) =>
    NumberFormat('0.###', 'vi_VN').format(amount);

num? updateNumber(String value) {
  final number = num.tryParse(value.trim().replaceAll(',', '.'));
  return number != null && number.isFinite ? number : null;
}

bool updatePurchased(MarketRecord row) => row.text('purchasedAt').isNotEmpty;

class UpdateFoodPhoto extends StatelessWidget {
  const UpdateFoodPhoto(this.name, {super.key, this.cover = false});

  final String name;
  final bool cover;

  @override
  Widget build(BuildContext context) {
    final food = searchFood(name);
    final tile = switch (food) {
      final value when value.startsWith('ca chua') => 0,
      'rau cai' || 'cai xanh' || 'cai be xanh' => 1,
      final value when value.startsWith('trung ga') => 2,
      'thit ba chi' || 'thit lon' || 'thit heo' => 3,
      final value when value.startsWith('sua tuoi') => 4,
      'gao' || 'gao te' || 'gao trang' => 5,
      _ => null,
    };
    Widget photo(double width, double height) => ClipRRect(
      borderRadius: AppRadius.controlBorder,
      child: SizedBox(
        width: width,
        height: height,
        child: tile == null
            ? ColoredBox(
                color: context.colors.primarySoft,
                child: Icon(
                  Icons.eco_outlined,
                  color: context.colors.primaryStrong,
                ),
              )
            : Stack(
                children: [
                  Positioned(
                    left: -(tile % 3) * width,
                    top: -(tile ~/ 3) * width - (width - height) / 2,
                    width: width * 3,
                    height: width * 2,
                    child: Image.asset(
                      'assets/images/grocery-ingredients.jpg',
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
              ),
      ),
    );
    if (!cover) return photo(AppSizes.minTapTarget, AppSizes.minTapTarget);
    return LayoutBuilder(
      builder: (context, constraints) => photo(
        constraints.maxWidth,
        (constraints.maxWidth * 0.62).clamp(0, 124).toDouble(),
      ),
    );
  }
}

class UpdateCardGrid extends StatelessWidget {
  const UpdateCardGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppSpacing.xs;
      final width = constraints.maxWidth;
      final oneColumn =
          width < 290 || MediaQuery.textScalerOf(context).scale(16) > 24;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children)
            SizedBox(
              width: oneColumn ? width : (width - gap) / 2,
              child: child,
            ),
        ],
      );
    },
  );
}

class UpdatePage extends ConsumerWidget {
  const UpdatePage({
    super.key,
    required this.screen,
    this.title,
    this.detail,
    this.action,
    required this.children,
  });

  final MarketUpdateScreen screen;
  final String? title;
  final String? detail;
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: ref.watch(appConfigProvider).useFakeApi ? updateWidth : 650,
      ),
      child: MarketPage(
        title: title ?? screen.title,
        subtitle: detail,
        back: true,
        trailing: ref.watch(appConfigProvider).useFakeApi
            ? Text(screen.code, style: Theme.of(context).textTheme.labelSmall)
            : null,
        footer: action,
        children: children,
      ),
    ),
  );
}

class UpdateAction extends StatelessWidget {
  const UpdateAction(
    this.label,
    this.onPressed, {
    super.key,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) =>
      AppButton(label: label, onPressed: onPressed, isLoading: busy);
}

class UpdateNote extends StatelessWidget {
  const UpdateNote(this.message, {super.key, this.warning = false, this.title});

  final String message;
  final String? title;
  final bool warning;

  @override
  Widget build(BuildContext context) => AppCard(
    color: warning ? context.colors.warningSoft : context.colors.primarySoft,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xxs,
      children: [
        if (title case final value?) MarketSectionTitle(value),
        Text(message),
      ],
    ),
  );
}

class UpdateForm extends ConsumerStatefulWidget {
  const UpdateForm({
    super.key,
    required this.screen,
    required this.fields,
    required this.label,
    required this.submit,
    this.title,
    this.detail,
    this.banner,
    this.draftId,
    this.summary,
    this.allowResubmit = false,
  });

  final MarketUpdateScreen screen;
  final List<MarketField> fields;
  final String label;
  final Future<void> Function(Map<String, String>) submit;
  final String? title;
  final String? detail;
  final Widget? banner;
  final String? draftId;
  final Widget Function(Map<String, String>)? summary;
  final bool allowResubmit;

  @override
  ConsumerState<UpdateForm> createState() => _UpdateFormState();
}

class _UpdateFormState extends ConsumerState<UpdateForm> {
  final _form = GlobalKey<FormState>();
  late final _store = ref.read(keyValueStoreProvider);
  late final _key = widget.draftId == null
      ? null
      : 'market-update-${widget.screen.code}-${widget.draftId}';
  late final _values = _restore();
  late final _restored = _key != null && _store.getString(_key) != null;
  bool _busy = false;
  bool _completed = false;
  String? _error;
  Future<void> _draftWrite = Future<void>.value();

  Map<String, String> _restore() {
    final values = {
      for (final field in widget.fields) field.key: field.initial,
    };
    if (_key case final key?) {
      try {
        final saved = _store.getString(key);
        if (saved != null) {
          if (jsonDecode(saved) case final Map<String, Object?> draft) {
            for (final field in widget.fields) {
              if (draft[field.key] case final String value) {
                if (field.kind != MarketFieldKind.select ||
                    field.options.any((option) => option.value == value) ||
                    (field.optional && value.isEmpty)) {
                  values[field.key] = value;
                }
              }
            }
          }
        }
      } on FormatException {
        // A corrupt draft leaves the form defaults intact.
      }
    }
    return values;
  }

  void _change(String field, String value) {
    setState(() => _values[field] = value);
    if (_key case final key?) {
      final snapshot = jsonEncode(_values);
      _draftWrite = _draftWrite
          .then((_) => _store.setString(key, snapshot))
          .catchError((Object _) {
            if (mounted) {
              setState(() => _error = 'Thiết bị chưa lưu được bản nháp.');
            }
          });
    }
  }

  Future<void> _save() async {
    if (_busy || _completed || _form.currentState?.validate() != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.submit(
        Map.unmodifiable(
          _values.map((key, value) => MapEntry(key, value.trim())),
        ),
      );
      if (mounted && !widget.allowResubmit) setState(() => _completed = true);
      if (_key case final key?) {
        await _draftWrite;
        try {
          await _store.remove(key);
        } on Object {
          if (mounted) {
            setState(
              () => _error =
                  'Đã ghi nhận dữ liệu. Thiết bị chưa xóa được bản nháp.',
            );
          }
        }
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = updateError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(MarketField field) {
    final value = _values[field.key] ?? '';
    String? validate(String? raw) {
      final input = raw?.trim() ?? '';
      if (input.isEmpty) {
        return field.optional
            ? null
            : 'Vui lòng nhập ${field.label.toLowerCase()}.';
      }
      if (field.kind == MarketFieldKind.number && updateNumber(input) == null) {
        return 'Nhập số hợp lệ.';
      }
      return null;
    }

    if (field.kind == MarketFieldKind.select) {
      final options = {
        if (field.optional) '': 'Không chọn',
        for (final option in field.options) option.value: option.label,
      };
      return DropdownButtonFormField<String>(
        initialValue: options.containsKey(value) ? value : null,
        decoration: InputDecoration(labelText: field.label),
        isExpanded: true,
        validator: validate,
        items: [
          for (final option in options.entries)
            DropdownMenuItem(value: option.key, child: Text(option.value)),
        ],
        onChanged: _busy ? null : (value) => _change(field.key, value ?? ''),
      );
    }
    if (field.kind == MarketFieldKind.date) {
      return FormField<String>(
        initialValue: value,
        validator: validate,
        builder: (state) => InputDecorator(
          decoration: InputDecoration(
            labelText: field.label,
            errorText: state.errorText,
          ),
          child: TextButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: DateTime.tryParse(value) ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (selected == null || !mounted) return;
                    final date = marketDate(selected);
                    state.didChange(date);
                    _change(field.key, date);
                  },
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(value.isEmpty ? 'Chọn ngày' : shownDate(value)),
          ),
        ),
      );
    }
    return TextFormField(
      initialValue: value,
      enabled: !_busy,
      maxLines: field.multiline ? 3 : 1,
      decoration: InputDecoration(
        labelText: field.label,
        hintText: field.placeholder,
      ),
      keyboardType: field.kind == MarketFieldKind.number
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      validator: validate,
      onChanged: (value) => _change(field.key, value),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: UpdatePage(
      screen: widget.screen,
      title: widget.title,
      detail: widget.detail,
      action: UpdateAction(
        widget.label,
        _completed ? null : _save,
        busy: _busy,
      ),
      children: [
        if (_restored)
          const UpdateNote(
            'Đã khôi phục dữ liệu đang nhập.',
            title: 'Bản nháp',
          ),
        ?widget.banner,
        for (final field in widget.fields) _field(field),
        if (widget.summary case final summary?) summary(_values),
        if (_error case final error?) UpdateNote(error, warning: true),
      ],
    ),
  );
}

String updateError(Object error) =>
    error is FormatException ? error.message : marketError(error);

class UpdateEmpty extends StatelessWidget {
  const UpdateEmpty(this.title, this.detail, this.icon, {super.key});

  final String title;
  final String detail;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
    child: Column(
      spacing: AppSpacing.sm,
      children: [
        CircleAvatar(
          radius: 38,
          backgroundColor: context.colors.primarySoft,
          foregroundColor: context.colors.primaryStrong,
          child: Icon(icon, size: 31),
        ),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}
