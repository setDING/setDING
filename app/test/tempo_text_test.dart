import 'package:chordpro/chordpro.dart' show Meter;
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/l10n/generated/app_localizations_en.dart';
import 'package:setding/ui/render/song_header.dart' show tempoText;

/// The tempo names the note it counts in compound meters (#1961).
void main() {
  String text(String time) =>
      tempoText(AppLocalizationsEn(), 52, Meter.tryParse(time)!);

  test('compound meters: the dotted note', () {
    for (final time in ['6/8', '9/8', '12/8']) {
      expect(text(time), '♩. = 52', reason: time);
    }
    expect(text('6/16'), '♪. = 52');
  });

  test('all others: BPM', () {
    for (final time in ['4/4', '3/4', '2/2', '7/8', '3/8']) {
      expect(text(time), '52 BPM', reason: time);
    }
  });
}
