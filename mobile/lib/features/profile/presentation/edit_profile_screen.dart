import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/core/format/formatters.dart';
import 'package:smart_market/core/forms/validators.dart';
import 'package:smart_market/core/state/state.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/profile.dart';
import 'package:smart_market/features/profile/profile_providers.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/ui.dart';

/// Figma "6 · Chỉnh sửa hồ sơ". The reference form: loads with
/// [AsyncValueView], validates offline, saves through a mutation, then
/// reacts at the call site (toast + back).
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: l10n.profileEditTitle, showBack: true),
            Expanded(
              child: AsyncValueView(
                value: ref.watch(myProfileProvider),
                onRetry: () => ref.invalidate(myProfileProvider),
                // A failed background refetch must not drop unsaved edits.
                keepDataOnError: true,
                // Reached by a link while the account has no profile: the
                // backend can't create one, so there is nothing to save to.
                data: (profile) => profile == null
                    ? EmptyState(
                        icon: Icons.person_off_outlined,
                        message: l10n.profileNotCreated,
                      )
                    : _ProfileForm(profile: profile),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.profile});

  final UserProfileResponse? profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  /// With no date yet, the picker opens this many years back: closer to most
  /// users' birth year than today, so fewer taps through the years.
  static const _pickerStartAge = 25;

  final _formKey = GlobalKey<FormState>();
  late final _lastName = TextEditingController(text: widget.profile?.lastName);
  late final _firstName = TextEditingController(
    text: widget.profile?.firstName,
  );
  late final _displayName = TextEditingController(
    text: widget.profile?.displayName,
  );
  late final _phone = TextEditingController(text: widget.profile?.phone);
  final _dateOfBirthText = TextEditingController();
  late DateTime? _dateOfBirth = parseDateOfBirth(widget.profile?.dateOfBirth);
  late String _gender = widget.profile?.gender ?? '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncDateText();
  }

  @override
  void dispose() {
    _lastName.dispose();
    _firstName.dispose();
    _displayName.dispose();
    _phone.dispose();
    _dateOfBirthText.dispose();
    super.dispose();
  }

  void _syncDateText() {
    final date = _dateOfBirth;
    _dateOfBirthText.text = date == null
        ? ''
        : formatDate(date, Localizations.localeOf(context).toLanguageTag());
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - _pickerStartAge),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() => _dateOfBirth = picked);
    _syncDateText();
  }

  /// Saving with no date clears it in the backend (`buildProfileUpdate`).
  void _clearDateOfBirth() {
    setState(() => _dateOfBirth = null);
    _syncDateText();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(updateMyProfileMutation.notifier)
        .run(
          buildProfileUpdate(
            firstName: _firstName.text,
            lastName: _lastName.text,
            displayName: _displayName.text,
            phone: _phone.text,
            dateOfBirth: _dateOfBirth,
            gender: _gender.isEmpty ? null : _gender,
          ),
        );
    if (!mounted) return;
    switch (result) {
      case MutationSuccess():
        showAppToast(context, l10n.profileSaved);
        context.pop();
      case MutationFailure(:final error):
        showAppToast(context, errorMessageOf(error, l10n), isError: true);
      case MutationIdle() || MutationPending():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validators = Validators(l10n);
    final saving = ref.watch(updateMyProfileMutation).isPending;
    final session = ref.watch(sessionControllerProvider).value;
    final email = session is Authenticated ? session.user.email : null;

    Validator name(String label) =>
        validators.maxLength(label, ProfileRules.nameMaxLength);

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: [
          SectionTitle(l10n.profilePersonalInfo),
          if (email != null) ...[
            Text('Email', style: Theme.of(context).textTheme.labelLarge),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: SelectableText(email),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          AppTextField(
            label: l10n.profileLastName,
            controller: _lastName,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.familyName],
            validator: name(l10n.profileLastName),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: l10n.profileFirstName,
            controller: _firstName,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.givenName],
            validator: name(l10n.profileFirstName),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: l10n.profileDisplayName,
            controller: _displayName,
            textInputAction: TextInputAction.next,
            suffixIcon: const Icon(Icons.person_outline_rounded),
            validator: name(l10n.profileDisplayName),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: l10n.profilePhone,
            controller: _phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.telephoneNumber],
            suffixIcon: const Icon(Icons.phone_outlined),
            validator: validators.maxLength(
              l10n.profilePhone,
              ProfileRules.phoneMaxLength,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: l10n.profileDateOfBirth,
            controller: _dateOfBirthText,
            readOnly: true,
            onTap: _pickDateOfBirth,
            suffixIcon: _dateOfBirth == null
                ? const Icon(Icons.calendar_today_outlined)
                : IconButton(
                    tooltip: l10n.profileClearDateOfBirth,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _clearDateOfBirth,
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'Giới tính'),
            initialValue: _gender,
            items: const [
              DropdownMenuItem(value: '', child: Text('Không chọn')),
              DropdownMenuItem(value: 'female', child: Text('Nữ')),
              DropdownMenuItem(value: 'male', child: Text('Nam')),
              DropdownMenuItem(value: 'other', child: Text('Khác')),
            ],
            onChanged: saving
                ? null
                : (value) => setState(() => _gender = value ?? ''),
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppButton(
            label: l10n.actionSave,
            isLoading: saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
