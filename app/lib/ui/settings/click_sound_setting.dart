import 'dart:async';

import 'package:chordpro/chordpro.dart' hide Key;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/beat_timeline.dart' show barDuration;
import '../../audio/metronome.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../widgets/dialogs.dart';
import 'settings_layout.dart';

/// The choice of the click sound and its pitch (ADR-0026). A tapped sound is
/// selected and plays at once, the button below plays the selected one again
/// (#2074): one bar with the volume, accent and subdivision of the settings.
/// Each sound has its own pitch; it plays when the slider is released
/// (#2185).
class ClickSoundSetting extends ConsumerStatefulWidget {
  const ClickSoundSetting({
    super.key,
    required this.settings,
    required this.onChanged,
    required this.onPitchChanged,
  });

  final AppSettings settings;
  final ValueChanged<ClickSound> onChanged;

  /// The new pitch of the chosen sound.
  final ValueChanged<int> onPitchChanged;

  @override
  ConsumerState<ClickSoundSetting> createState() => _ClickSoundSettingState();
}

class _ClickSoundSettingState extends ConsumerState<ClickSoundSetting> {
  static const _bpm = 120;

  /// The sample ends by itself; this frees it shortly after.
  static final _length =
      Metronome.lead +
      barDuration(Meter.common, _bpm) +
      const Duration(milliseconds: 200);

  late final Metronome _metronome = ref.read(metronomeProvider);
  Timer? _end;

  /// The pitch under the finger; stored when the slider is released.
  int? _dragged;

  /// Counts the samples: only the last one started goes on.
  var _sample = 0;

  @override
  void dispose() {
    _end?.cancel();
    if (_sample > 0) unawaited(_metronome.stop());
    super.dispose();
  }

  void _setPitch(int pitch) {
    setState(() => _dragged = null);
    widget.onPitchChanged(pitch);
    final settings = widget.settings;
    unawaited(_play(settings.withPitch(settings.clickSound, pitch)));
  }

  Future<void> _play(AppSettings settings) async {
    final sample = ++_sample;
    _end?.cancel();
    await _metronome.start(
      meter: Meter.common,
      bpm: _bpm,
      countInBars: 1,
      countInOnly: true,
      config: ClickConfig.of(settings),
    );
    if (!mounted || sample != _sample) return;
    if (_metronome.clickUnavailable.value) {
      unawaited(_metronome.stop());
      showMessage(context, AppLocalizations.of(context).clickNoAudio);
      return;
    }
    // Nobody asks for the position here, which would end the count-in.
    _end = Timer(_length, () => unawaited(_metronome.stop()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pitch = _dragged ?? widget.settings.clickPitch;
    final sound = SettingsChoice(
      tileKey: const Key('settings-click-sound'),
      icon: Icons.surround_sound_outlined,
      title: l10n.settingsClickSound,
      value: widget.settings.clickSound,
      options: {
        ClickSound.click: l10n.clickSoundClick,
        ClickSound.woodblock: l10n.clickSoundWoodblock,
        ClickSound.beep: l10n.clickSoundBeep,
      },
      onChanged: (sound) {
        widget.onChanged(sound);
        unawaited(_play(widget.settings.copyWith(clickSound: sound)));
      },
      link: TextButton.icon(
        key: const Key('settings-click-sound-listen'),
        onPressed: () => unawaited(_play(widget.settings)),
        icon: const Icon(Icons.play_arrow),
        label: Text(l10n.clickSoundListen),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sound,
        ListTile(
          key: const Key('settings-click-pitch'),
          leading: const Icon(Icons.height),
          title: Text(l10n.settingsClickPitch),
          subtitle: Slider(
            value: pitch.toDouble(),
            min: -AppSettings.maxClickPitch.toDouble(),
            max: AppSettings.maxClickPitch.toDouble(),
            divisions: 2 * AppSettings.maxClickPitch,
            label: _signed(pitch),
            semanticFormatterCallback: (v) => _signed(v.round()),
            onChanged: (v) => setState(() => _dragged = v.round()),
            onChangeEnd: (v) => _setPitch(v.round()),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_signed(pitch)),
              IconButton(
                key: const Key('settings-click-pitch-reset'),
                tooltip: l10n.clickPitchReset,
                icon: const Icon(Icons.restart_alt),
                onPressed: pitch == 0 ? null : () => _setPitch(0),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A shift in semitones with its sign: +3, 0, −3.
String _signed(int semitones) => switch (semitones) {
  > 0 => '+$semitones',
  < 0 => '−${-semitones}',
  _ => '0',
};
