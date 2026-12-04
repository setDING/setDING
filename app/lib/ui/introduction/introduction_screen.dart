import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../platform/web_client.dart' show webClientProvider;
import '../../settings/settings.dart' show sharedPreferencesProvider;
import '../../settings/settings_providers.dart' show settingsProvider;
import '../home_tab.dart' show navigationRailWidth;
import '../routes.dart';
import '../settings/instrument_tiles.dart' show InstrumentTile;
import '../widgets/page_width.dart';
import 'introduction.dart' show completeIntroduction;

/// The pictures of the welcome pages, each as (wide, phone) screenshot of
/// the website (`docs/screenshots/`), copied by `tool/copy-screenshots.sh`.
/// The phone one is shown on screens narrower than the navigation rail, so
/// the picture shows the layout of the device (#1453, #1455).
const introductionPictures = {
  'join': ('join_scan_tablet', 'join_scan'),
  'set': ('set', 'set_phone'),
  'editor': ('editor', 'editor_phone'),
  'live': ('live', 'live_phone'),
};

/// The asset of the picture [name] (a key of [introductionPictures]) in
/// [languageCode]: the German screenshots for German, the English ones for
/// every other language; the phone screenshot on a [phone].
String introductionPicture(
  String name,
  String languageCode, {
  bool phone = false,
}) {
  final (wide, narrow) = introductionPictures[name]!;
  return introductionAsset(phone ? narrow : wide, languageCode);
}

/// The asset of the screenshot [shot] in [languageCode].
String introductionAsset(String shot, String languageCode) =>
    'assets/introduction/$shot${languageCode == 'de' ? '_de' : ''}.png';

/// One welcome page.
typedef _Page = ({
  String name,
  String title,
  String body,
  String? picture,
  Widget? extra,
});

/// The welcome pages on the first start (ADR-0076): the instrument first,
/// then joining a band, sets, the editor and live mode. Shown once on a new
/// installation and again from the settings; *Skip* on every page.
class IntroductionScreen extends ConsumerStatefulWidget {
  const IntroductionScreen({super.key});

  @override
  ConsumerState<IntroductionScreen> createState() => _IntroductionScreenState();
}

class _IntroductionScreenState extends ConsumerState<IntroductionScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The pages are done once they are closed on purpose, not when they open
  /// (#1457).
  void _complete() =>
      unawaited(completeIntroduction(ref.read(sharedPreferencesProvider)));

  void _close() {
    _complete();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppPaths.overview);
    }
  }

  void _next() => _controller.nextPage(
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
  );

  List<_Page> _pages(AppLocalizations l10n) => [
    (
      name: 'instrument',
      title: l10n.introductionWelcomeTitle,
      body: l10n.introductionWelcomeBody,
      picture: null,
      extra: Consumer(
        builder: (context, ref, _) => InstrumentTile(
          settings: ref.watch(settingsProvider),
          notifier: ref.read(settingsProvider.notifier),
        ),
      ),
    ),
    // The web client requires a band before it shows anything (ADR-0018).
    if (!ref.watch(webClientProvider))
      (
        name: 'join',
        title: l10n.introductionJoinTitle,
        body: l10n.introductionJoinBody,
        picture: 'join',
        extra: Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: const Key('introduction-join'),
            icon: const Icon(Icons.qr_code_scanner_outlined),
            label: Text(l10n.accountJoin),
            onPressed: () => context.push(AppPaths.join),
          ),
        ),
      ),
    (
      name: 'sets',
      title: l10n.introductionSetsTitle,
      body: l10n.introductionSetsBody,
      picture: 'set',
      extra: null,
    ),
    (
      name: 'editor',
      title: l10n.introductionEditorTitle,
      body: l10n.introductionEditorBody,
      picture: 'editor',
      extra: null,
    ),
    (
      name: 'live',
      title: l10n.introductionLiveTitle,
      body: l10n.introductionLiveBody,
      picture: 'live',
      extra: null,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pages = _pages(l10n);
    final last = _page >= pages.length - 1;
    final language = Localizations.localeOf(context).languageCode;
    // Esc and Back close the pages on purpose too (ADR-0049).
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _complete();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    for (final page in pages)
                      _IntroductionPage(
                        key: Key('introduction-page-${page.name}'),
                        page: page,
                        language: language,
                      ),
                  ],
                ),
              ),
              PageWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: last
                              ? null
                              : TextButton(
                                  key: const Key('introduction-skip'),
                                  onPressed: _close,
                                  child: Text(l10n.introductionSkip),
                                ),
                        ),
                      ),
                      _Dots(count: pages.length, current: _page),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: last
                              ? FilledButton(
                                  key: const Key('introduction-done'),
                                  onPressed: _close,
                                  child: Text(l10n.introductionDone),
                                )
                              : FilledButton(
                                  key: const Key('introduction-next'),
                                  onPressed: _next,
                                  child: Text(l10n.introductionNext),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroductionPage extends StatelessWidget {
  const _IntroductionPage({
    super.key,
    required this.page,
    required this.language,
  });

  final _Page page;
  final String language;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The same width that switches between navigation bar and rail.
    final phone = MediaQuery.sizeOf(context).width < navigationRailWidth;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(page.title, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(page.body, style: theme.textTheme.bodyLarge),
        if (page.extra case final extra?) ...[
          const SizedBox(height: 16),
          extra,
        ],
      ],
    );
    return PageWidth(
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        child: switch (page.picture) {
          null => Center(child: SingleChildScrollView(child: text)),
          final picture => Column(
            children: [
              Expanded(
                flex: 3,
                child: _Picture(
                  asset: introductionPicture(picture, language, phone: phone),
                ),
              ),
              const SizedBox(height: 24),
              Flexible(
                flex: 2,
                child: SingleChildScrollView(
                  child: SizedBox(width: double.infinity, child: text),
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

/// A screenshot with a thin outline, as large as fits.
class _Picture extends StatelessWidget {
  const _Picture({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            asset,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

/// Which page is shown, as dots.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: i == current ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current ? scheme.primary : scheme.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
