import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/app/app_state_sync.dart';
import 'package:smart_market/app/router/app_router.dart';
import 'package:smart_market/core/settings/app_settings.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/theme/app_theme.dart';

/// The root widget: theme, localization and router.
class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppStateSync(
      child: MaterialApp.router(
        routerConfig: ref.watch(routerProvider),
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ref.watch(themeModeControllerProvider),
        locale: ref.watch(localeControllerProvider),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
