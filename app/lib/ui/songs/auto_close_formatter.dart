import 'package:chordpro/chordpro.dart';
import 'package:flutter/services.dart';

/// Closes brackets and section blocks while typing in the ChordPro editor
/// (#747), see [autoClose], and renames the end of a section together with
/// its start and the other way round (#755), see [syncSectionPartner].
///
/// A formatter rather than key handling, so software keyboards (Android,
/// iOS) get it too; the closing part lands in the same undo step as the
/// keystroke. Text set by the editor itself (snippets, commands) does not
/// pass formatters and stays as it is.
class AutoCloseFormatter extends TextInputFormatter {
  const AutoCloseFormatter({this.typingAids = true});

  /// The setting *Close brackets and sections automatically*. Without it only
  /// Enter in a section start is handled, which would break the directive
  /// (#1977).
  final bool typingAids;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final old = oldValue.selection;
    final sel = newValue.selection;
    // While an IME composes a word, the text is not final yet.
    if (!old.isValid ||
        !sel.isValid ||
        !sel.isCollapsed ||
        (newValue.composing.isValid && !newValue.composing.isCollapsed) ||
        oldValue.text == newValue.text) {
      return newValue;
    }
    if (!typingAids) return _leaveSectionStart(oldValue, newValue);
    final edit =
        autoClose(
          oldValue.text,
          old.start,
          old.end,
          newValue.text,
          sel.baseOffset,
        ) ??
        syncSectionPartner(oldValue.text, newValue.text, sel.baseOffset);
    return edit == null ? newValue : _value(edit);
  }

  TextEditingValue _leaveSectionStart(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final old = oldValue.selection;
    final enter = oldValue.text.replaceRange(old.start, old.end, '\n');
    if (newValue.text != enter) return newValue;
    final edit = leaveSectionStart(
      oldValue.text,
      old.start,
      old.end,
      close: false,
    );
    return edit == null ? newValue : _value(edit);
  }

  TextEditingValue _value(SourceEdit edit) => TextEditingValue(
    text: edit.text,
    selection: TextSelection(baseOffset: edit.base, extentOffset: edit.extent),
  );
}
