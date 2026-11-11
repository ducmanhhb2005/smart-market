import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/presentation/account_screen.dart';
import 'package:smart_market/features/profile/presentation/edit_profile_screen.dart';
import 'package:smart_market/features/profile/profile.dart';
import 'package:smart_market/features/profile/profile_api.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

import '../../../support/test_app.dart';

/// Reads like the fake; every save fails with a server error.
class _FailingSaveApi implements ProfileApi {
  _FailingSaveApi(this._inner);

  final ProfileApi _inner;

  @override
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  }) => _inner.getByUserId(userId, cancelToken: cancelToken);

  @override
  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  ) async => throw const ServerException();
}

void main() {
  late AppLocalizations l10n;
  late ProfileApi api;

  setUpAll(() async => l10n = await loadL10n());
  setUp(() => api = FakeProfileApi.seeded(latency: Duration.zero));

  Future<void> openEditor(WidgetTester tester) async {
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [profileApiProvider.overrideWithValue(api)],
      location: AppRoutes.account,
    );
    await tester.tap(find.text(l10n.profileEdit));
    await tester.pumpAndSettle();
  }

  Future<UserProfileResponse> stored(WidgetTester tester) async =>
      (await tester.runAsync(() => api.getByUserId('user-1')))!;

  Future<void> save(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, l10n.actionSave);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the stored profile', (tester) async {
    await openEditor(tester);

    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Minh Anh'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Nguyễn'), findsOneWidget);
  });

  testWidgets('saves, then goes back with a confirmation', (tester) async {
    await openEditor(tester);

    await tester.enterText(fieldLabelled(l10n.profileDisplayName), 'Mẹ');
    await save(tester);

    expect(find.text(l10n.profileSaved), findsOneWidget);
    expect(find.byType(AccountScreen), findsOneWidget);
    expect((await stored(tester)).displayName, 'Mẹ');
  });

  testWidgets('a too long name is rejected before sending', (tester) async {
    await openEditor(tester);

    await tester.enterText(
      fieldLabelled(l10n.profileFirstName),
      'a' * (ProfileRules.nameMaxLength + 1),
    );
    await save(tester);

    expect(
      find.text(
        l10n.validationTooLong(
          l10n.profileFirstName,
          ProfileRules.nameMaxLength,
        ),
      ),
      findsOneWidget,
    );
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect((await stored(tester)).firstName, 'Minh Anh');
  });

  testWidgets('the date of birth can be cleared', (tester) async {
    await openEditor(tester);

    await tester.tap(find.byTooltip(l10n.profileClearDateOfBirth));
    await tester.pump();
    await save(tester);

    expect((await stored(tester)).dateOfBirth, isNull);
  });

  testWidgets('a failed save says why and keeps the edits', (tester) async {
    api = _FailingSaveApi(FakeProfileApi.seeded(latency: Duration.zero));
    await openEditor(tester);

    await tester.enterText(fieldLabelled(l10n.profileDisplayName), 'Mẹ');
    await save(tester);

    expect(find.text(l10n.errorServer), findsOneWidget);
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Mẹ'), findsOneWidget);
  });
}
