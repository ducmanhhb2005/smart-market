import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/features/auth/account_security_api.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/ui/ui.dart';

class AccountSecurityScreen extends ConsumerStatefulWidget {
  const AccountSecurityScreen({
    super.key,
    required this.reset,
    this.email = '',
  });
  final bool reset;
  final String email;

  @override
  ConsumerState<AccountSecurityScreen> createState() =>
      _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends ConsumerState<AccountSecurityScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  bool _confirming = false;
  Timer? _ticker;
  DateTime? _expires;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.email.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_send(validate: false));
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _send({bool validate = true}) async {
    if (_busy ||
        _confirming ||
        (validate && !_sent && !(_form.currentState?.validate() ?? false))) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(accountSecurityApiProvider)
          .send(_email.text.trim(), reset: widget.reset);
      if (!mounted) return;
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
      setState(() {
        _sent = true;
        _expires = DateTime.now().add(const Duration(minutes: 5));
      });
    } on Object catch (error) {
      if (mounted) setState(() => _error = marketError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    if (_confirming || _busy || !(_form.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _confirming = true;
      _error = null;
    });
    try {
      await ref
          .read(accountSecurityApiProvider)
          .confirm(
            _email.text.trim(),
            _code.text,
            password: widget.reset ? _password.text : null,
          );
      if (!mounted) return;
      showAppToast(
        context,
        widget.reset ? 'Mật khẩu đã được đặt lại.' : 'Email đã được xác thực.',
      );
      context.go(AppRoutes.login);
    } on Object catch (error) {
      if (mounted) setState(() => _error = marketError(error));
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final secondsLeft = _expires?.difference(DateTime.now()).inSeconds ?? 0;
    final left = secondsLeft.clamp(0, 300);
    final title = widget.reset
        ? (_sent ? 'Đặt lại mật khẩu' : 'Quên mật khẩu?')
        : 'Xác thực email';
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          child: MarketPage(
            title: title,
            subtitle: _sent
                ? 'Nhập mã gồm 6 chữ số đã gửi đến ${_email.text.trim()}'
                : 'Nhập địa chỉ email để nhận mã xác minh.',
            children: [
              const SizedBox(height: AppSpacing.xl),
              Center(
                child: CircleAvatar(
                  radius: 49,
                  backgroundColor: context.colors.primarySoft,
                  child: Icon(
                    widget.reset ? Icons.lock_outline : Icons.mail_outline,
                    size: 40,
                    color: context.colors.primaryStrong,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (!_sent)
                AppTextField(
                  label: 'Địa chỉ email',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) =>
                      RegExp(r'^\S+@\S+\.\S+$').hasMatch(value?.trim() ?? '')
                      ? null
                      : 'Email không hợp lệ.',
                )
              else ...[
                AppTextField(
                  label: 'Mã xác minh',
                  controller: _code,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: (value) =>
                      value?.length == 6 ? null : 'Nhập đủ 6 chữ số.',
                ),
                Text(
                  left > 0
                      ? 'Mã có hiệu lực trong ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}'
                      : 'Mã đã hết hạn.',
                  textAlign: TextAlign.center,
                ),
                if (widget.reset) ...[
                  AppTextField(
                    label: 'Mật khẩu mới',
                    controller: _password,
                    obscureText: true,
                    validator: (value) => (value?.length ?? 0) >= 8
                        ? null
                        : 'Mật khẩu cần ít nhất 8 ký tự.',
                  ),
                  AppTextField(
                    label: 'Xác nhận mật khẩu',
                    controller: _repeat,
                    obscureText: true,
                    validator: (value) =>
                        value == _password.text ? null : 'Mật khẩu không khớp.',
                  ),
                ],
              ],
              if (_error case final error?)
                InfoBanner(message: error, tone: StatusTone.danger),
              AppButton(
                label: _sent
                    ? (widget.reset ? 'Đặt lại mật khẩu' : 'Xác nhận mã')
                    : 'Gửi mã xác minh',
                isLoading: _sent ? _confirming : _busy,
                onPressed: _sent
                    ? (left == 0 || _busy ? null : _confirm)
                    : _send,
              ),
              if (_sent)
                TextButton(
                  onPressed: _busy || _confirming || left > 240
                      ? null
                      : () => _send(validate: false),
                  child: const Text('Chưa nhận được mã? Gửi lại'),
                ),
              TextButton(
                onPressed: () => context.go(AppRoutes.login),
                child: const Text('Quay lại đăng nhập'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChangePasswordScreen extends ConsumerWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MarketEditor(
    title: 'Đổi mật khẩu',
    subtitle: 'Bảo mật tài khoản của bạn',
    fields: const [
      MarketField(
        'currentPassword',
        'Mật khẩu hiện tại',
        kind: MarketFieldKind.secret,
      ),
      MarketField('password', 'Mật khẩu mới', kind: MarketFieldKind.secret),
      MarketField(
        'repeat',
        'Xác nhận mật khẩu mới',
        kind: MarketFieldKind.secret,
      ),
    ],
    save: (values) async {
      final password = values['password'] as String;
      if (password.length < 8 || password != values['repeat']) {
        showAppToast(
          context,
          'Mật khẩu mới phải đủ 8 ký tự và khớp xác nhận.',
          isError: true,
        );
        return false;
      }
      try {
        await ref
            .read(accountSecurityApiProvider)
            .change(values['currentPassword'] as String, password);
        if (!context.mounted) return false;
        showAppToast(context, 'Mật khẩu đã được đổi. Hãy đăng nhập lại.');
        await ref.read(sessionControllerProvider.notifier).logout();
      } on Object catch (error) {
        if (context.mounted) {
          showAppToast(context, marketError(error), isError: true);
        }
      }
      return false;
    },
  );
}
