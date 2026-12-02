import 'package:material_ui/material_ui.dart';

/// The room a [MenuAnchor] menu keeps free at the screen edges: 8 pixels
/// plus the system bars and the on-screen keyboard (#1418).
///
/// Every `MenuAnchor` passes it as `reservedPadding`
/// (`test/ui_rules_test.dart`). Flutter places a menu inside the safe area
/// but limits its height only by `reservedPadding` (8 pixels by default),
/// so a long menu reached under an Android three-button navigation bar,
/// where its last entries showed through but could not be tapped.
///
/// The insets come from the view, as a `Scaffold` body's `MediaQuery` has
/// the keyboard removed; reading the `MediaQuery` makes the anchor rebuild
/// when they change.
EdgeInsets menuReservedPadding(BuildContext context) {
  MediaQuery.of(context);
  final view = MediaQueryData.fromView(View.of(context));
  return const EdgeInsets.all(8) + view.padding + view.viewInsets;
}
