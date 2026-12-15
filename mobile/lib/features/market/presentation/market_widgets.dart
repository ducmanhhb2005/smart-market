import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/ui/ui.dart';

String marketDate(DateTime value) => DateFormat('yyyy-MM-dd').format(value);
String shownDate(String value) {
  final date = DateTime.tryParse(value);
  return date == null ? value : DateFormat('dd/MM/yyyy').format(date.toLocal());
}

String marketError(Object error) {
  final message = error is ApiException ? error.message : null;
  return message == null || message.isEmpty
      ? 'Không thể thực hiện thao tác. Vui lòng thử lại.'
      : message;
}

List<MarketChoice> catalogChoices(MarketRecord data, String kind) => [
  for (final row in data.rows('catalog'))
    if (row.text('kind') == kind) MarketChoice(row.name, row.name),
];

class MarketPage extends StatelessWidget {
  const MarketPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.back = false,
    this.trailing,
    this.onRefresh,
    this.footer,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool back;
  final Widget? trailing;
  final Future<void> Function()? onRefresh;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final scrollView = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        PageHeader(
          title: title,
          subtitle: subtitle,
          showBack: back,
          trailing: trailing,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: children,
          ),
        ),
      ],
    );
    final refresh = onRefresh;
    final action = footer;
    final body = refresh == null
        ? scrollView
        : RefreshIndicator(onRefresh: refresh, child: scrollView);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 650),
        child: action == null
            ? body
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: body),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.colors.background,
                      border: Border(
                        top: BorderSide(color: context.colors.border),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.page,
                        vertical: AppSpacing.xs,
                      ),
                      child: action,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class MarketSectionTitle extends StatelessWidget {
  const MarketSectionTitle(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label.toUpperCase(),
    semanticsLabel: label,
    style: Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.colors.textSecondary,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
    ),
  );
}

class MarketMetric extends StatelessWidget {
  const MarketMetric({
    super.key,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) => AppCard(
    color: highlight ? context.colors.warningSoft : context.colors.primarySoft,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        MarketSectionTitle(label),
        Text(value, style: Theme.of(context).textTheme.headlineSmall),
      ],
    ),
  );
}

class MarketDataView extends ConsumerWidget {
  const MarketDataView({super.key, required this.builder});

  final Widget Function(BuildContext context, WidgetRef ref, MarketRecord data)
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncValueView(
    value: ref.watch(marketProvider),
    onRetry: () => ref.invalidate(marketProvider),
    data: (data) => builder(context, ref, data),
  );
}

class MarketRow extends StatelessWidget {
  const MarketRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    this.onTap,
    this.trailing,
    this.lead,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Widget? lead;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.all(AppSpacing.sm),
    child: Row(
      children: [
        lead ??
            Container(
              height: AppSizes.minTapTarget,
              width: AppSizes.minTapTarget,
              decoration: BoxDecoration(
                color: context.colors.primarySoft,
                borderRadius: AppRadius.controlBorder,
              ),
              child: Icon(icon, color: context.colors.primaryStrong),
            ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              if (subtitle case final subtitle?) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null)
          trailing!
        else if (onTap != null)
          Icon(Icons.chevron_right, color: context.colors.textMuted),
      ],
    ),
  );
}

class MarketPills extends StatelessWidget {
  const MarketPills({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.xs,
    runSpacing: AppSpacing.xxs,
    children: [
      for (var index = 0; index < labels.length; index++)
        ChoiceChip(
          label: Text(labels[index]),
          selected: index == selected,
          showCheckmark: false,
          selectedColor: context.colors.primary,
          labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: index == selected
                ? context.colors.onPrimary
                : context.colors.textPrimary,
          ),
          backgroundColor: context.colors.surface,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          onSelected: (_) => onSelected(index),
        ),
    ],
  );
}

class MarketEmpty extends StatelessWidget {
  const MarketEmpty({
    super.key,
    required this.title,
    required this.detail,
    this.icon = Icons.inventory_2_outlined,
  });

  final String title;
  final String detail;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(AppSpacing.xxl),
    child: Column(
      spacing: AppSpacing.sm,
      children: [
        Icon(icon, color: context.colors.primaryStrong, size: 34),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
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

void pushMarket(BuildContext context, Widget page) {
  unawaited(
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(body: SafeArea(child: page)),
      ),
    ),
  );
}

Future<void> marketRefresh(WidgetRef ref) async {
  ref.invalidate(marketProvider);
  try {
    await ref.read(marketProvider.future);
  } on Object {
    // The provider displays its error and retry control.
  }
}

Future<bool> marketAction(
  BuildContext context,
  WidgetRef ref,
  String action,
  MarketJson payload, {
  Uint8List? photo,
}) async {
  try {
    final api = ref.read(marketApiProvider);
    if (photo == null) {
      await api.act(action, payload);
    } else {
      await api.saveRecipeWithPhoto(payload, photo);
    }
    if (context.mounted) {
      ref.invalidate(marketProvider);
      ref.invalidate(marketReportProvider);
    }
    return true;
  } on Object catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(marketError(error))));
    }
    return false;
  }
}

Future<bool> confirmMarket(
  BuildContext context,
  String title, {
  String label = 'Xác nhận',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(label),
          ),
        ],
      ),
    ) ??
    false;

class MarketChoice {
  const MarketChoice(this.value, this.label);
  final String value;
  final String label;
}

enum MarketFieldKind { text, number, date, select, secret }

class MarketField {
  const MarketField(
    this.key,
    this.label, {
    this.kind = MarketFieldKind.text,
    this.initial = '',
    this.placeholder,
    this.options = const [],
    this.optional = false,
    this.multiline = false,
  });

  final String key;
  final String label;
  final MarketFieldKind kind;
  final String initial;
  final String? placeholder;
  final List<MarketChoice> options;
  final bool optional;
  final bool multiline;
}

class MarketEditor extends StatefulWidget {
  const MarketEditor({
    super.key,
    required this.title,
    this.subtitle,
    required this.fields,
    required this.save,
    this.button = 'Lưu thay đổi',
    this.remove,
    this.banner,
  });

  final String title;
  final String? subtitle;
  final List<MarketField> fields;
  final Future<bool> Function(MarketJson data) save;
  final String button;
  final Future<bool> Function()? remove;
  final Widget? banner;

  @override
  State<MarketEditor> createState() => _MarketEditorState();
}

class _MarketEditorState extends State<MarketEditor> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _inputs = {
    for (final field in widget.fields)
      field.key: TextEditingController(text: field.initial),
  };
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in _inputs.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit({bool delete = false}) async {
    if (_busy || (!delete && !_form.currentState!.validate())) return;
    if (delete && !await confirmMarket(context, 'Xóa mục này?', label: 'Xóa')) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    final values = <String, Object?>{
      for (final field in widget.fields)
        field.key: field.kind == MarketFieldKind.number
            ? num.tryParse(_inputs[field.key]!.text.trim().replaceAll(',', '.'))
            : _inputs[field.key]!.text.trim(),
    };
    final ok = delete ? await widget.remove!() : await widget.save(values);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: MarketPage(
      title: widget.title,
      subtitle: widget.subtitle,
      back: true,
      footer: AppButton(
        label: widget.button,
        isLoading: _busy,
        onPressed: _submit,
      ),
      children: [
        ?widget.banner,
        for (final field in widget.fields)
          Column(
            spacing: AppSpacing.xs,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(field.label, style: Theme.of(context).textTheme.titleSmall),
              _input(context, field),
            ],
          ),
        if (widget.remove != null)
          AppButton(
            label: 'Xóa',
            variant: AppButtonVariant.danger,
            onPressed: _busy ? null : () => _submit(delete: true),
          ),
      ],
    ),
  );

  Widget _input(BuildContext context, MarketField field) {
    final controller = _inputs[field.key]!;
    String? validate(String? input) {
      final value = input?.trim() ?? '';
      if (value.isEmpty) {
        return field.optional
            ? null
            : 'Vui lòng nhập ${field.label.toLowerCase()}.';
      }
      if (field.kind == MarketFieldKind.number) {
        final parsed = num.tryParse(value.replaceAll(',', '.'));
        if (parsed == null || !parsed.isFinite || parsed < 0) {
          return 'Số không hợp lệ.';
        }
      }
      return null;
    }

    if (field.kind == MarketFieldKind.select) {
      final options = {
        if (field.optional &&
            !field.options.any((entry) => entry.value.isEmpty))
          '': 'Không chọn',
        for (final entry in field.options) entry.value: entry.label,
        if (field.initial.isNotEmpty &&
            !field.options.any((entry) => entry.value == field.initial))
          field.initial: field.initial,
      };
      return DropdownButtonFormField<String>(
        initialValue: options.containsKey(controller.text)
            ? controller.text
            : null,
        isExpanded: true,
        items: [
          for (final entry in options.entries)
            DropdownMenuItem(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _busy ? null : (value) => controller.text = value ?? '',
        validator: validate,
        decoration: InputDecoration(
          hintText: field.placeholder ?? 'Chọn ${field.label.toLowerCase()}',
        ),
      );
    }
    return TextFormField(
      controller: controller,
      enabled: !_busy,
      validator: validate,
      keyboardType: field.kind == MarketFieldKind.number
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      obscureText: field.kind == MarketFieldKind.secret,
      maxLines: field.multiline ? 5 : 1,
      readOnly: field.kind == MarketFieldKind.date,
      onTap: field.kind == MarketFieldKind.date
          ? () async {
              final date = await showDatePicker(
                context: context,
                initialDate:
                    DateTime.tryParse(controller.text) ?? DateTime.now(),
                firstDate: DateTime(1900),
                lastDate: DateTime(2100),
              );
              if (date != null && context.mounted) {
                controller.text = marketDate(date);
              }
            }
          : null,
      decoration: InputDecoration(
        hintText: field.placeholder,
        suffixIcon: field.kind == MarketFieldKind.date
            ? const Icon(Icons.calendar_today_outlined)
            : null,
      ),
    );
  }
}
