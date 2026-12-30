import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import '../data/database.dart' show NewerDatabaseException;
import '../l10n/generated/app_localizations.dart';
import '../settings/settings.dart';
import '../util/log.dart';
import 'theme.dart';
import 'widgets/dialogs.dart';
import 'widgets/page_width.dart';

/// Shown instead of the app when it could not start, e.g. because the upgrade
/// of the database failed (ADR-0084, #2043). It needs none of the services
/// that may be what failed; language and brightness are the system's, since
/// the settings are not loaded.
class StartFailedApp extends StatelessWidget {
  const StartFailedApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    debugShowCheckedModeBanner: false,
    theme: appTheme(Brightness.light, AccentColor.brand),
    darkTheme: appTheme(Brightness.dark, AccentColor.brand),
    supportedLocales: supportedUiLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    localeListResolutionCallback: (locales, supported) =>
        resolveLocale(null, locales ?? const []),
    home: _StartFailedScreen(error: error),
  );
}

class _StartFailedScreen extends StatelessWidget {
  const _StartFailedScreen({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: PageWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 56,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.startFailedTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    error is NewerDatabaseException
                        ? l10n.startFailedNewerHint
                        : l10n.startFailedHint,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 16),
                  SelectableText(
                    '$error',
                    key: const Key('start-failed-error'),
                    minLines: 1,
                    maxLines: 6,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    key: const Key('start-failed-copy-log'),
                    icon: const Icon(Icons.copy),
                    label: Text(l10n.settingsLogCopy),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: Log.export()),
                      );
                      if (context.mounted) {
                        showMessage(context, l10n.settingsLogCopied);
                      }
                    },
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
