import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/format/formatters.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/core/state/state.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/presentation/account_screen.dart';
import 'package:smart_market/features/profile/presentation/edit_profile_screen.dart';
import 'package:smart_market/features/profile/profile.dart';
import 'package:smart_market/features/profile/profile_api.dart';
import 'package:smart_market/features/profile/profile_providers.dart';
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

  testWidgets('opened without a profile: explains, no form to save', (
    tester,
  ) async {
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [
        profileApiProvider.overrideWithValue(
          FakeProfileApi(latency: Duration.zero),
        ),
      ],
      location: AppRoutes.accountEdit,
    );

    expect(find.text(l10n.profileNotCreated), findsOneWidget);
    expect(find.text(l10n.actionSave), findsNothing);
  });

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

  testWidgets('a date picked in the calendar is saved as YYYY-MM-DD', (
    tester,
  ) async {
    await openEditor(tester);

    // Opens on the stored date (8 March 1995).
    final dateField = fieldLabelled(l10n.profileDateOfBirth);
    await tester.ensureVisible(dateField);
    await tester.tap(dateField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    final materialL10n = MaterialLocalizations.of(
      tester.element(find.byType(DatePickerDialog)),
    );
    await tester.tap(find.text(materialL10n.okButtonLabel));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(
        TextFormField,
        formatDate(DateTime(1995, 3, 15), 'vi'),
      ),
      findsOneWidget,
    );

    await save(tester);

    expect((await stored(tester)).dateOfBirth, '1995-03-15');
  });

  testWidgets('saving twice in a row sends one request', (tester) async {
    final counting = _CountingApi(FakeProfileApi.seeded());
    api = counting;
    await openEditor(tester);

    final label = find.widgetWithText(FilledButton, l10n.actionSave);
    await tester.ensureVisible(label);
    // The same button by position: while saving, a spinner replaces the label.
    final button = tester.getCenter(label);
    await tester.tapAt(button);
    await tester.pump();
    await tester.tapAt(button);
    await tester.pumpAndSettle();

    expect(counting.updates, 1);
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

  testWidgets('a background refetch failing offline, with the app retry '
      'policy, keeps the edits', (tester) async {
    final flaky = _OfflineReadsApi(
      FakeProfileApi.seeded(latency: Duration.zero),
    );
    api = flaky;
    final container = await pumpApp(
      tester,
      signedIn: true,
      overrides: [profileApiProvider.overrideWithValue(api)],
      location: AppRoutes.account,
      retry: appRetryPolicy,
    );
    await tester.tap(find.text(l10n.profileEdit));
    await tester.pumpAndSettle();
    await tester.enterText(fieldLabelled(l10n.profileDisplayName), 'Mẹ');

    // The app comes back to the foreground offline (refetchOnResume).
    flaky.offline = true;
    container.invalidate(myProfileProvider);
    // Through every retry (0.5 s, 1 s, 2 s), then the final failure.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.widgetWithText(TextFormField, 'Mẹ'), findsOneWidget);
    }
    await tester.pumpAndSettle();

    expect(flaky.offlineReads, maxRetries + 1);
    expect(find.widgetWithText(TextFormField, 'Mẹ'), findsOneWidget);
  });
}

/// Reads fail with [NetworkException] while [offline].
class _OfflineReadsApi implements ProfileApi {
  _OfflineReadsApi(this._inner);

  final ProfileApi _inner;
  bool offline = false;
  int offlineReads = 0;

  @override
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  }) async {
    if (offline) {
      offlineReads++;
      throw const NetworkException();
    }
    return _inner.getByUserId(userId, cancelToken: cancelToken);
  }

  @override
  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  ) => _inner.update(userId, dto);
}

/// Counts the saves sent to [_inner].
class _CountingApi implements ProfileApi {
  _CountingApi(this._inner);

  final ProfileApi _inner;
  int updates = 0;

  @override
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  }) => _inner.getByUserId(userId, cancelToken: cancelToken);

  @override
  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  ) {
    updates++;
    return _inner.update(userId, dto);
  }
}
