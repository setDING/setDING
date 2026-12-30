import 'package:flutter/foundation.dart';

import 'log.dart';

const _log = Log('app');

/// Writes every error nobody catches to the diagnostic log: errors of the
/// framework (building, layout, gestures) and of futures that are not awaited.
/// They went only to the console before, where support never saw them (#2043).
void logUncaughtErrors() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    _write(details.exceptionAsString(), details.stack);
    previous?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _write('$error', stack);
    return true;
  };
}

String? _last;

void _write(String error, StackTrace? stack) {
  // The first lines tell where it comes from; the log keeps only text.
  final where = '$stack'.split('\n').take(6).join('\n');
  final text = stack == null ? error : '$error\n$where';
  // An error in a layout comes back with every frame and would push all
  // other entries out of the log.
  if (text == _last && Log.recent.isNotEmpty) return;
  _last = text;
  _log.error('Uncaught error', text, stack);
}
