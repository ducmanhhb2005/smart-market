import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/core/forms/validators.dart';
import 'package:smart_market/core/state/state.dart';
import 'package:smart_market/features/auth/auth_providers.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/ui.dart';

/// Figma "01 · Đăng nhập".
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref
        .read(loginMutation.notifier)
        .run(LoginRequest(email: _email.text.trim(), password: _password.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final validators = Validators(l10n);
    final login = ref.watch(loginMutation);
    final sessionExpired = ref.watch(
      sessionControllerProvider.select(
        (session) => switch (session.value) {
          Unauthenticated(:final expired) => expired,
          _ => false,
        },
      ),
    );
    final useFakeApi = ref.watch(appConfigProvider).useFakeApi;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.md),
                  const AppBrandHeader(),
                  const SizedBox(height: AppSpacing.xl),
                  Text(l10n.authLoginTitle, style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(l10n.appTagline, style: textTheme.bodySmall),
                  const SizedBox(height: AppSpacing.xl),
                  if (sessionExpired) ...[
                    InfoBanner(
                      message: l10n.authSessionExpired,
                      tone: StatusTone.warning,
                      icon: Icons.lock_clock_outlined,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (useFakeApi) ...[
                    InfoBanner(
                      message: l10n.authFakeApiHint(
                        DemoAccount.email,
                        DemoAccount.password,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppTextField(
                    label: l10n.authEmail,
                    hint: l10n.authEmailHint,
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: validators.all([
                      validators.required(l10n.authEmail),
                      validators.email(),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: l10n.authPassword,
                    hint: l10n.authPasswordHint,
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: (_) => _submit(),
                    validator: validators.all([
                      validators.required(l10n.authPassword),
                      validators.password(),
                    ]),
                  ),
                  if (login case MutationFailure(:final error)) ...[
                    const SizedBox(height: AppSpacing.md),
                    InfoBanner(
                      message: errorMessageOf(error, l10n),
                      tone: StatusTone.danger,
                      icon: Icons.error_outline_rounded,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: l10n.authLogin,
                    isLoading: login.isPending,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (!useFakeApi)
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => context.go(
                            AppRoutes.forgot,
                            extra: _email.text.trim(),
                          ),
                          child: const Text('Quên mật khẩu?'),
                        ),
                        TextButton(
                          onPressed: () => context.go(
                            AppRoutes.verify,
                            extra: _email.text.trim(),
                          ),
                          child: const Text('Xác thực email'),
                        ),
                      ],
                    ),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.register),
                    child: Text(l10n.authNoAccount),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
