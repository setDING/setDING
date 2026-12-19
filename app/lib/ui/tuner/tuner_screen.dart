import 'dart:async';
import 'dart:typed_data';

import 'package:chordpro/chordpro.dart' show ChordNotation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/microphone.dart';
import '../../audio/tuner.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/stage_wake_lock.dart';
import '../../settings/settings.dart';
import '../../util/log.dart';
import '../theme.dart' show StatusColors;
import '../widgets/dialogs.dart' show EmptyState, askText;
import '../widgets/page_width.dart';

/// The name of a MIDI [note] without its octave, in the notation of the
/// settings.
String tunerNoteName(int note, ChordNotation notation) {
  final german = notation == ChordNotation.german;
  return [
    'C',
    'C♯',
    'D',
    'E♭',
    'E',
    'F',
    'F♯',
    'G',
    'A♭',
    'A',
    german ? 'B' : 'B♭',
    german ? 'H' : 'B',
  ][note % 12];
}

/// The tuner for guitar and bass (ADR-0085). The microphone runs only while
/// this screen is visible.
class TunerScreen extends ConsumerStatefulWidget {
  const TunerScreen({super.key});

  @override
  ConsumerState<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends ConsumerState<TunerScreen> {
  static const _log = Log('tuner');

  late final Microphone _microphone;
  late final StageWakeLock _wakeLock = ref.read(stageWakeLockProvider);
  late final AppLifecycleListener _lifecycle;
  late TunerMode _mode;

  var _tracker = PitchTracker(sampleRate: Microphone.sampleRate);
  StreamSubscription<Uint8List>? _sound;
  MicrophoneProblem? _problem;
  double? _frequency;

  /// Whether the microphone should run, and the starts and stops one after
  /// another: the app can go to the background while it still starts.
  var _wanted = false;
  Future<void> _applied = Future.value();

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _mode = TunerMode.of(
      settings.instrument,
      bassStrings: settings.bassStrings,
    );
    // Listened to, so the provider lives as long as the screen.
    _microphone = ref.listenManual(microphoneProvider, (_, _) {}).read();
    _lifecycle = AppLifecycleListener(
      onHide: () => _listen(false),
      onShow: () => _listen(true),
    );
    unawaited(_wakeLock.acquire());
    _listen(true);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _wanted = false;
    // The provider switches the microphone off when it is disposed.
    unawaited(_sound?.cancel());
    unawaited(_wakeLock.release());
    super.dispose();
  }

  void _listen(bool on) {
    _wanted = on;
    _applied = _applied.then((_) => _apply());
  }

  Future<void> _apply() async {
    if (!mounted || _wanted == (_sound != null)) return;
    if (!_wanted) {
      unawaited(_sound?.cancel());
      _sound = null;
      try {
        await _microphone.stop();
      } catch (e) {
        _log.warning('Cannot stop the microphone', e);
      }
      return;
    }
    MicrophoneProblem? problem;
    try {
      final stream = await _microphone.start();
      if (!mounted) return;
      _tracker = PitchTracker(sampleRate: Microphone.sampleRate);
      _sound = stream.listen(
        _hear,
        onError: (Object e) {
          _log.warning('The microphone failed', e);
          _stopped();
        },
        onDone: _stopped,
      );
    } on MicrophoneException catch (e) {
      _log.warning('No microphone', e);
      problem = e.problem;
    }
    if (!mounted) return;
    setState(() {
      _problem = problem;
      _frequency = null;
    });
  }

  /// The stream ended by itself, e.g. the microphone was unplugged.
  void _stopped() {
    _sound = null;
    if (!mounted || !_wanted) return;
    setState(() {
      _problem = MicrophoneProblem.unavailable;
      _frequency = null;
    });
  }

  void _hear(Uint8List bytes) {
    if (!_tracker.add(bytes) || !mounted) return;
    final frequency = _tracker.frequency;
    if (frequency != _frequency) setState(() => _frequency = frequency);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (notation, reference) = ref.watch(
      settingsProvider.select((s) => (s.notation, s.tunerReferencePitch)),
    );
    final problem = _problem;
    final frequency = _frequency;
    final reading = frequency == null
        ? null
        : readPitch(frequency, mode: _mode, referencePitch: reference);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tunerTitle)),
      body: SafeArea(
        child: PageWidth(
          maxWidth: formMaxWidth,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mode in TunerMode.values)
                    ChoiceChip(
                      key: ValueKey('tuner-mode-${mode.name}'),
                      label: Text(switch (mode) {
                        TunerMode.chromatic => l10n.tunerChromatic,
                        TunerMode.guitar => l10n.instrumentGuitar,
                        TunerMode.bass => l10n.tunerBassStrings(4),
                        TunerMode.bass5 => l10n.tunerBassStrings(5),
                      }),
                      selected: mode == _mode,
                      onSelected: (_) => setState(() => _mode = mode),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              if (problem != null)
                _Problem(problem: problem, onRetry: () => _listen(true))
              else ...[
                _Display(reading: reading, notation: notation),
                if (_mode.strings.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _Strings(
                    strings: _mode.strings,
                    reading: reading,
                    notation: notation,
                  ),
                ],
              ],
              const SizedBox(height: 24),
              _ReferencePitch(
                value: reference,
                onChanged: (v) => ref
                    .read(settingsProvider.notifier)
                    .update((s) => s.copyWith(tunerReferencePitch: v)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _colorOf(BuildContext context, TunerReading reading) => reading.inTune
    ? StatusColors.of(context).success
    : Theme.of(context).colorScheme.onSurface;

/// The note, the scale with the needle and what to do.
class _Display extends StatelessWidget {
  const _Display({required this.reading, required this.notation});

  final TunerReading? reading;
  final ChordNotation notation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reading = this.reading;
    final muted = theme.colorScheme.onSurfaceVariant;
    final cents = reading?.cents.round() ?? 0;
    return Column(
      children: [
        SizedBox(
          height: 120,
          child: FittedBox(
            child: reading == null
                ? Text(
                    '–',
                    style: theme.textTheme.displayLarge?.copyWith(color: muted),
                  )
                : Text.rich(
                    key: const Key('tuner-note'),
                    TextSpan(
                      text: tunerNoteName(reading.note, notation),
                      children: [
                        TextSpan(
                          text: '${reading.octave}',
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                    style: theme.textTheme.displayLarge?.copyWith(
                      color: _colorOf(context, reading),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        ExcludeSemantics(
          child: CustomPaint(
            key: const Key('tuner-scale'),
            size: const Size(double.infinity, 64),
            painter: _ScalePainter(
              cents: reading?.cents,
              line: theme.colorScheme.outline,
              target: StatusColors.of(context).success,
              needle: reading == null ? muted : _colorOf(context, reading),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          key: const Key('tuner-hint'),
          reading == null
              ? l10n.tunerPlay
              : reading.inTune
              ? l10n.tunerInTune
              : cents < 0
              ? l10n.tunerTooLow(-cents)
              : l10n.tunerTooHigh(cents),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            color: reading == null ? muted : _colorOf(context, reading),
          ),
        ),
        Text(
          reading == null ? '' : '${reading.frequency.toStringAsFixed(1)} Hz',
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }
}

/// A scale from −50 to +50 cents; further away the needle stays at its end.
class _ScalePainter extends CustomPainter {
  const _ScalePainter({
    required this.cents,
    required this.line,
    required this.target,
    required this.needle,
  });

  final double? cents;
  final Color line;
  final Color target;
  final Color needle;

  @override
  void paint(Canvas canvas, Size size) {
    double x(double cents) =>
        size.width * (0.5 + cents.clamp(-50.0, 50.0) / 100 * 0.94);
    final paint = Paint()..strokeCap = StrokeCap.round;
    canvas.drawRRect(
      RRect.fromLTRBR(
        x(-TunerReading.inTuneCents),
        0,
        x(TunerReading.inTuneCents),
        size.height,
        const Radius.circular(4),
      ),
      paint..color = target.withValues(alpha: 0.3),
    );
    for (var c = -50; c <= 50; c += 10) {
      final half = size.height * (c == 0 ? 0.5 : (c % 50 == 0 ? 0.35 : 0.2));
      canvas.drawLine(
        Offset(x(c.toDouble()), size.height / 2 - half),
        Offset(x(c.toDouble()), size.height / 2 + half),
        paint
          ..color = line
          ..strokeWidth = 2,
      );
    }
    if (cents case final cents?) {
      canvas.drawLine(
        Offset(x(cents), 0),
        Offset(x(cents), size.height),
        paint
          ..color = needle
          ..strokeWidth = 6,
      );
    }
  }

  @override
  bool shouldRepaint(_ScalePainter old) =>
      cents != old.cents ||
      line != old.line ||
      target != old.target ||
      needle != old.needle;
}

/// The strings, with the one the tuner hears marked.
class _Strings extends StatelessWidget {
  const _Strings({
    required this.strings,
    required this.reading,
    required this.notation,
  });

  final List<int> strings;
  final TunerReading? reading;
  final ChordNotation notation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final string in strings)
          Semantics(
            selected: string == reading?.note,
            child: CircleAvatar(
              key: ValueKey('tuner-string-$string'),
              backgroundColor: string != reading?.note
                  ? colors.surfaceContainerHighest
                  : reading!.inTune
                  ? StatusColors.of(context).success
                  : colors.primary,
              foregroundColor: string != reading?.note
                  ? colors.onSurfaceVariant
                  : reading!.inTune
                  ? colors.surface
                  : colors.onPrimary,
              child: Text(tunerNoteName(string, notation)),
            ),
          ),
      ],
    );
  }
}

class _ReferencePitch extends StatelessWidget {
  const _ReferencePitch({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  /// Asks for the reference pitch with the keyboard.
  Future<void> _type(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    const min = AppSettings.minTunerReferencePitch;
    const max = AppSettings.maxTunerReferencePitch;
    final text = await askText(
      context,
      title: l10n.tunerReferencePitch,
      initial: '$value',
      suffix: 'Hz',
      digitsOnly: true,
      validate: (text) {
        final hz = int.tryParse(text);
        return hz == null || hz < min || hz > max
            ? l10n.tunerReferenceRange(min, max)
            : null;
      },
    );
    final hz = text == null ? null : int.tryParse(text);
    if (hz != null && hz != value) onChanged(hz);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(child: Text(l10n.tunerReferencePitch)),
        IconButton(
          key: const Key('tuner-reference-down'),
          icon: const Icon(Icons.remove),
          tooltip: l10n.tunerReferenceLower,
          onPressed: value <= AppSettings.minTunerReferencePitch
              ? null
              : () => onChanged(value - 1),
        ),
        TextButton(
          key: const Key('tuner-reference'),
          onPressed: () => _type(context),
          child: Text('$value Hz'),
        ),
        IconButton(
          key: const Key('tuner-reference-up'),
          icon: const Icon(Icons.add),
          tooltip: l10n.tunerReferenceHigher,
          onPressed: value >= AppSettings.maxTunerReferencePitch
              ? null
              : () => onChanged(value + 1),
        ),
      ],
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({required this.problem, required this.onRetry});

  final MicrophoneProblem problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      key: const Key('tuner-problem'),
      icon: Icons.mic_off_outlined,
      message: problem == MicrophoneProblem.denied
          ? l10n.tunerMicrophoneDenied
          : l10n.tunerMicrophoneUnavailable,
      action: OutlinedButton(
        key: const Key('tuner-retry'),
        onPressed: onRetry,
        child: Text(l10n.tunerRetry),
      ),
    );
  }
}
