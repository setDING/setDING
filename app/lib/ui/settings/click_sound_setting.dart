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

/// The choice of the click sound (ADR-0026). A tapped sound is selected and
/// plays at once, the button below plays the selected one again (#2074): one
/// bar with the volume, accent and subdivision of the settings.
class ClickSoundSetting extends ConsumerStatefulWidget {
  const ClickSoundSetting({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  final AppSettings settings;
  final ValueChanged<ClickSound> onChanged;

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

  /// Counts the samples: only the last one started goes on.
  var _sample = 0;

  @override
  void dispose() {
    _end?.cancel();
    if (_sample > 0) unawaited(_metronome.stop());
    super.dispose();
  }

  Future<void> _play(ClickSound sound) async {
    final sample = ++_sample;
    _end?.cancel();
    await _metronome.start(
      meter: Meter.common,
      bpm: _bpm,
      countInBars: 1,
      countInOnly: true,
      config: ClickConfig.of(widget.settings.copyWith(clickSound: sound)),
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
    return SettingsChoice(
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
        unawaited(_play(sound));
      },
      link: TextButton.icon(
        key: const Key('settings-click-sound-listen'),
        onPressed: () => unawaited(_play(widget.settings.clickSound)),
        icon: const Icon(Icons.play_arrow),
        label: Text(l10n.clickSoundListen),
      ),
    );
  }
}
