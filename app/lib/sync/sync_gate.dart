import 'dart:async';

/// Lets one sync run or one change of the signed-in account happen at a
/// time (#1779). A sync run belongs to the account it started with, but the
/// backend's session is shared: a switch during a run would make the rest
/// of the run talk to the server as another account.
class SyncGate {
  /// Completes when the current holder is done; null when free.
  Future<void>? _busy;

  /// Runs [action] once nothing else holds the gate, and holds it until
  /// [action] ended. [action] must not wait for another holder.
  ///
  /// No chain of futures: a future kept across calls would tie later runs
  /// to the zone of the first one.
  Future<T> run<T>(Future<T> Function() action) async {
    for (var busy = _busy; busy != null; busy = _busy) {
      await busy;
    }
    final done = Completer<void>();
    _busy = done.future;
    try {
      return await action();
    } finally {
      _busy = null;
      done.complete();
    }
  }
}
