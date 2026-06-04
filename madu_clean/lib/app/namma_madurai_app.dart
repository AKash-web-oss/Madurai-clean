import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../presentation/screens/shared/splash_screen.dart';
import '../presentation/state/app_state.dart';

class NammaMaduraiApp extends StatelessWidget {
  const NammaMaduraiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          locale: state.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          themeMode: state.themeMode,
          theme: AppTheme.light(
            locale: state.locale,
            highContrast: state.highContrast,
          ),
          darkTheme: AppTheme.dark(
            locale: state.locale,
            highContrast: state.highContrast,
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}
