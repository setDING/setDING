import 'package:flutter/widgets.dart';

/// Selects the whole text of a search field when it gets the focus (#1935),
/// on every platform: a new search then replaces the old one at once.
///
/// Flutter's own `selectAllOnFocus` of a `TextField` is off on touch
/// platforms and loses against the caret a tap places; `SearchBar` does not
/// offer it. A tap places its caret before the field gets the focus, so the
/// selection made here wins; a second tap in the focused field places the
/// caret as usual.
class SelectAllOnFocus {
  SelectAllOnFocus(this.focusNode, this.controller) {
    focusNode.addListener(_onFocus);
  }

  final FocusNode focusNode;
  final TextEditingController controller;
  var _hadFocus = false;

  void _onFocus() {
    final has = focusNode.hasFocus;
    if (has && !_hadFocus) {
      controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: controller.text.length,
      );
    }
    _hadFocus = has;
  }

  void dispose() => focusNode.removeListener(_onFocus);
}
