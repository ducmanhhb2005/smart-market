import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/features/auth/presentation/login_screen.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/presentation/account_screen.dart';
import 'package:smart_market/features/profile/profile_api.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

import '../../../support/test_app.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async => l10n = await loadL10n());

  Future<void> openAccount(WidgetTester tester) => pumpApp(
    tester,
    signedIn: true,
    overrides: [
      profileApiProvider.overrideWithValue(
        FakeProfileApi.seeded(latency: Duration.zero),
      ),
    ],
    location: AppRoutes.account,
  );

  Future<void> tapLogout(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, l10n.profileLogout);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('without a profile, editing is off and says why', (tester) async {
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [
        profileApiProvider.overrideWithValue(
          FakeProfileApi(latency: Duration.zero),
        ),
      ],
      location: AppRoutes.account,
    );

    expect(find.text(l10n.profileNotCreated), findsOneWidget);
    await tester.tap(find.text(l10n.profileEdit));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
  });

  testWidgets('shows the profile name and email', (tester) async {
    await openAccount(tester);

    expect(find.text('Nguyễn Minh Anh'), findsOneWidget);
    expect(find.text('demo@smartmarket.vn'), findsOneWidget);
  });

  testWidgets('logging out asks first; cancelling stays signed in', (
    tester,
  ) async {
    await openAccount(tester);

    await tapLogout(tester);
    expect(find.text(l10n.profileLogoutConfirm), findsOneWidget);

    await tester.tap(find.text(l10n.actionCancel));
    await tester.pumpAndSettle();

    expect(find.byType(AccountScreen), findsOneWidget);
  });

  testWidgets('confirming signs out and returns to login', (tester) async {
    final container = await pumpApp(
      tester,
      signedIn: true,
      location: AppRoutes.account,
    );

    await tapLogout(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(l10n.profileLogout),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(
      container.read(sessionControllerProvider).value,
      const Session.unauthenticated(),
    );
  });

  testWidgets('a profile that fails to load says why; Retry loads it', (
    tester,
  ) async {
    final api = _FlakyProfileApi()..offline = true;
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [profileApiProvider.overrideWithValue(api)],
      location: AppRoutes.account,
    );
    expect(find.text(l10n.errorNetwork), findsOneWidget);
    expect(find.text('Nguyễn Minh Anh'), findsNothing);

    api.offline = false;
    await tester.tap(find.text(l10n.actionRetry));
    await tester.pumpAndSettle();

    expect(find.text(l10n.errorNetwork), findsNothing);
    expect(find.text('Nguyễn Minh Anh'), findsOneWidget);
  });

  testWidgets('a failed pull-to-refresh shows the error, without an '
      'uncaught error', (tester) async {
    final api = _FlakyProfileApi();
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [profileApiProvider.overrideWithValue(api)],
      location: AppRoutes.account,
    );
    expect(find.text('Nguyễn Minh Anh'), findsOneWidget);

    api.offline = true;
    await tester.fling(
      find.text(l10n.profileTitle),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(l10n.errorNetwork), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });
}

/// The seeded fake profiles, failing with [NetworkException] while
/// [offline].
class _FlakyProfileApi implements ProfileApi {
  final _profiles = FakeProfileApi.seeded(latency: Duration.zero);
  bool offline = false;

  @override
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  }) async {
    if (offline) throw const NetworkException();
    return _profiles.getByUserId(userId, cancelToken: cancelToken);
  }

  @override
  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  ) => _profiles.update(userId, dto);
}
