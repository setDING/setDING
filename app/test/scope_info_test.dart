import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/ui/widgets/scope_info.dart';

/// Whom an option applies to (#1581): one icon per scope, the sentence on a
/// tap, and the badge on a control whose scope differs from its neighbours.
void main() {
  Widget app(Widget child) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: Center(child: child)),
  );

  const icons = {
    SettingScope.personal: Icons.person_outline,
    SettingScope.set: Icons.queue_music_outlined,
    SettingScope.band: Icons.groups_outlined,
    SettingScope.song: Icons.domain,
  };

  test('every scope has its own icon', () {
    expect(SettingScope.values.map(settingScopeIcon).toSet(), hasLength(4));
    for (final scope in SettingScope.values) {
      expect(settingScopeIcon(scope), icons[scope]);
    }
  });

  testWidgets('the icon tells the scope, a tap the sentence', (tester) async {
    await tester.pumpWidget(app(const ScopeInfo(SettingScope.band)));
    expect(find.byIcon(Icons.groups_outlined), findsOneWidget);
    expect(find.byIcon(Icons.help_outline), findsNothing);
    const sentence = 'For the whole band – applies in all its sets.';
    expect(find.text(sentence), findsNothing);
    await tester.tap(find.byKey(const ValueKey('scope-info-band')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(sentence), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('the line shows the sentence without a gesture', (tester) async {
    await tester.pumpWidget(app(const ScopeLine(SettingScope.set)));
    expect(
      find.text('For this set – applies to the whole band.'),
      findsOneWidget,
    );
  });

  testWidgets('the badge leaves the taps to its control', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        ScopeBadge(
          scope: SettingScope.personal,
          inset: 6,
          child: IconButton(
            tooltip: 'Choose',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => taps++,
          ),
        ),
      ),
    );
    final badge = find.byKey(const ValueKey('scope-badge-personal'));
    expect(
      find.descendant(of: badge, matching: find.byIcon(Icons.person_outline)),
      findsOneWidget,
    );
    // The badge sits in the corner of the control, inside it.
    final control = tester.getRect(find.byType(IconButton));
    expect(control.contains(tester.getCenter(badge)), isTrue);
    await tester.tapAt(tester.getCenter(badge));
    expect(taps, 1);
    // Screen readers hear the control only; its tooltip names the scope.
    expect(
      find.ancestor(of: badge, matching: find.byType(ExcludeSemantics)),
      findsWidgets,
    );
  });
}
