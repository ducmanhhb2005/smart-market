import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/core/forms/validators.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/core/state/state.dart';
import 'package:smart_market/features/auth/auth_providers.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/ui.dart';

/// Figma "2 · Đăng ký tài khoản". The backend accepts only email, password
/// and an optional username (HTTP-8); the full name is set later in the
/// profile.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final username = _username.text.trim();
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(registerMutation.notifier)
        .run(
          RegisterRequest(
            email: _email.text.trim(),
            password: _password.text,
            username: username.isEmpty ? null : username,
          ),
        );
    // An active account is signed in and the router leaves this screen; a
    // pending (or otherwise inactive) one must verify the email first; an
    // active one whose sign-in failed (offline) signs in from the login
    // screen.
    if (result case MutationSuccess(:final data) when mounted) {
      if (!canSignIn(data.status)) {
        showAppToast(context, l10n.authRegisteredPending);
        context.go(AppRoutes.login);
      } else if (ref.read(sessionControllerProvider).value is! Authenticated) {
        showAppToast(context, l10n.authRegisteredSignIn);
        context.go(AppRoutes.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final validators = Validators(l10n);
    final register = ref.watch(registerMutation);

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
                  const SizedBox(height: AppSpacing.xl),
                  Text(l10n.authRegisterTitle, style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(l10n.authRegisterSubtitle, style: textTheme.bodySmall),
                  const SizedBox(height: AppSpacing.xl),
                  AppTextField(
                    label: l10n.authUsername,
                    hint: l10n.authUsernameHint,
                    controller: _username,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newUsername],
                    suffixIcon: const Icon(Icons.person_outline_rounded),
                    validator: validators.username(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: l10n.authEmail,
                    hint: l10n.authEmailHint,
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    suffixIcon: const Icon(Icons.mail_outline_rounded),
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
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    suffixIcon: const Icon(Icons.lock_outline_rounded),
                    validator: validators.all([
                      validators.required(l10n.authPassword),
                      validators.password(),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: l10n.authConfirmPassword,
                    hint: l10n.authConfirmPasswordHint,
                    controller: _confirmPassword,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    suffixIcon: const Icon(Icons.lock_outline_rounded),
                    onFieldSubmitted: (_) => _submit(),
                    validator: validators.all([
                      validators.required(l10n.authConfirmPassword),
                      validators.matches(() => _password.text),
                    ]),
                  ),
                  if (register case MutationFailure(:final error)) ...[
                    const SizedBox(height: AppSpacing.md),
                    InfoBanner(
                      message: errorMessageOf(
                        error,
                        l10n,
                        byCode: {
                          ApiErrorCodes.conflict: l10n.errorAccountTaken,
                        },
                      ),
                      tone: StatusTone.danger,
                      icon: Icons.error_outline_rounded,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: l10n.authRegister,
                    isLoading: register.isPending,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.login),
                    child: Text(l10n.authHaveAccount),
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
