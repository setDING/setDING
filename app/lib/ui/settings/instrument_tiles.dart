import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';

/// The instruments to choose from, by their stored name (ADR-0012).
Map<String, String> instrumentNames(AppLocalizations l10n) => {
  'guitar': l10n.instrumentGuitar,
  'ukulele': l10n.instrumentUkulele,
  'violin': l10n.instrumentViolin,
  'bass': l10n.instrumentBass,
  'keyboard': l10n.instrumentKeyboard,
  'vocals': l10n.instrumentVocals,
  'drums': l10n.instrumentDrums,
};

/// The instrument [instrument] in the current language, or as entered.
String instrumentLabel(AppLocalizations l10n, String instrument) =>
    instrumentNames(l10n)[instrument.trim().toLowerCase()] ?? instrument.trim();

/// Whether [voice] names one of the instruments to choose from, by its
/// stored name or its label (#939): the instrument setting already matches
/// such selectors, so the voice or role setting is not needed for it.
bool voiceIsInstrument(AppLocalizations l10n, String voice) {
  final v = voice.trim().toLowerCase();
  if (v.isEmpty) return false;
  return instrumentNames(l10n).entries
      .any((e) => e.key == v || e.value.toLowerCase() == v);
}

/// The optional voice or role for conditional ChordPro parts (ADR-0012).
class VoiceTile extends StatelessWidget {
  const VoiceTile({super.key, required this.settings, required this.notifier});

  final AppSettings settings;
  final SettingsNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final voice = settings.userName.trim();
    return ListTile(
      key: const Key('settings-voice'),
      leading: const Icon(Icons.record_voice_over_outlined),
      title: Text(l10n.settingsUserName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            voice.isEmpty
                ? '${l10n.notSet} – ${l10n.settingsUserNameHint}'
                : voice,
          ),
          if (voiceIsInstrument(l10n, voice))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.settingsUserNameIsInstrument(voice),
                style: TextStyle(color: StatusColors.of(context).warning),
              ),
            ),
        ],
      ),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () async {
        final name = await askText(
          context,
          title: l10n.settingsUserName,
          initial: settings.userName,
          hint: l10n.settingsUserNameHint,
          allowEmpty: true,
        );
        if (name != null) {
          await notifier.update((s) => s.copyWith(userName: name));
        }
      },
    );
  }
}

class InstrumentTile extends StatelessWidget {
  const InstrumentTile({
    super.key,
    required this.settings,
    required this.notifier,
  });

  final AppSettings settings;
  final SettingsNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final names = instrumentNames(l10n);
    final current = settings.instrument.trim().toLowerCase();
    final isPreset = names.containsKey(current);
    return ListTile(
      leading: const Icon(Icons.music_note_outlined),
      title: Text(l10n.settingsInstrument),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(l10n.settingsInstrumentHint),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in names.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: current == e.key,
                  onSelected: (_) =>
                      notifier.update((s) => s.withInstrument(e.key)),
                ),
              ChoiceChip(
                label: Text(
                  isPreset || current.isEmpty
                      ? l10n.instrumentOther
                      : settings.instrument,
                ),
                selected: !isPreset && current.isNotEmpty,
                onSelected: (_) async {
                  final value = await askText(
                    context,
                    title: l10n.settingsInstrument,
                    initial: isPreset ? '' : settings.instrument,
                  );
                  if (value != null && value.isNotEmpty) {
                    await notifier.update(
                      (s) => s.withInstrument(value.toLowerCase()),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
