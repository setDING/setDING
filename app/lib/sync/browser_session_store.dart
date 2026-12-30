import 'dart:async';

import 'session_store.dart';

/// A synchronous key-value storage of the browser (`sessionStorage`,
/// `localStorage`).
abstract interface class KeyValueStorage {
  String? read(String key);

  void write(String key, String value);

  void remove(String key);
}

/// Messages between the open tabs of the web client (a `BroadcastChannel`;
/// a tab never receives its own messages).
abstract interface class TabChannel {
  void post(String message);

  Stream<String> get messages;
}

/// The session of the web client (ADR-0016, ADR-0018).
///
/// By default the session lasts as long as a tab of the web client is open:
/// it is kept in `sessionStorage`, and a new tab asks the open tabs for it.
/// With [keepSignedIn] (the "Stay signed in" checkbox, unchecked by default)
/// it is kept in `localStorage` and survives closing the browser. Signing out
/// in one tab signs out all tabs ([onSignedOutElsewhere]), also those that are
/// closed: a browser that reopens a closed tab restores its `sessionStorage`,
/// so every sign-out is counted in `localStorage`, and a session stored in a
/// tab before the last one is not used any more.
class BrowserSessionStore implements SessionStore {
  BrowserSessionStore({
    required this.tab,
    required this.persistent,
    TabChannel? channel,
    this.onSignedOutElsewhere,
    this.askTimeout = const Duration(milliseconds: 300),
  }) : _channel = channel {
    _subscription = channel?.messages.listen(_onMessage);
  }

  static const key = 'setding.session';

  /// [persistent]: how often someone signed out in this browser; [tab]: that
  /// number when the tab got its session.
  static const signOutsKey = 'setding.signOuts';
  static const _request = 'session?';
  static const _reply = 'session:';
  static const _signedOut = 'signed-out';

  /// `sessionStorage`: the session of this tab.
  final KeyValueStorage tab;

  /// `localStorage`: the session with [keepSignedIn].
  final KeyValueStorage persistent;
  final TabChannel? _channel;
  StreamSubscription<String>? _subscription;

  /// Called when another tab signs out (the web client reloads).
  final void Function()? onSignedOutElsewhere;

  /// How long a new tab waits for an open tab to share its session.
  final Duration askTimeout;

  /// Whether the session survives closing the browser. Set before signing
  /// in; restored by [load].
  bool keepSignedIn = false;

  /// The sign-outs in this browser so far.
  String get _signOuts => persistent.read(signOutsKey) ?? '0';

  /// Whether the session of this tab is from before the last sign-out.
  bool get _outdated => (tab.read(signOutsKey) ?? '0') != _signOuts;

  void _writeTab(String value) {
    // A refreshed token belongs to the session the tab has already.
    final refreshed = tab.read(key) != null;
    tab.write(key, value);
    if (!refreshed) tab.write(signOutsKey, _signOuts);
  }

  void _removeTab() {
    tab.remove(key);
    tab.remove(signOutsKey);
  }

  Completer<String>? _asking;
  String? _current;

  @override
  String? get current => _current;

  // One account per browser (ADR-0078): a browser profile separates people.
  @override
  Map<String, String> get remembered => const {};

  @override
  Future<void> remember(String userId, String value) async {}

  @override
  Future<void> forget(String userId) async {}

  @override
  Future<void> load() async {
    if (tab.read(key) != null && _outdated) _removeTab();
    if (tab.read(key) case final value?) {
      _current = value;
      keepSignedIn = false;
    } else if (persistent.read(key) case final value?) {
      _current = value;
      keepSignedIn = true;
    } else {
      _current = await _askOtherTabs();
      if (_current case final value?) _writeTab(value);
    }
  }

  Future<String?> _askOtherTabs() async {
    final channel = _channel;
    if (channel == null) return null;
    final asking = _asking = Completer<String>();
    channel.post(_request);
    try {
      return await asking.future.timeout(askTimeout);
    } on TimeoutException {
      return null;
    } finally {
      _asking = null;
    }
  }

  void _onMessage(String message) {
    if (message == _request) {
      if (_current case final value?) _channel?.post('$_reply$value');
    } else if (message.startsWith(_reply)) {
      final asking = _asking;
      if (asking != null && !asking.isCompleted) {
        asking.complete(message.substring(_reply.length));
      }
    } else if (message == _signedOut && _current != null) {
      _current = null;
      _removeTab();
      onSignedOutElsewhere?.call();
    }
  }

  @override
  Future<void> write(String value) async {
    _current = value;
    if (keepSignedIn) {
      persistent.write(key, value);
      _removeTab();
    } else {
      _writeTab(value);
      persistent.remove(key);
    }
  }

  @override
  Future<void> delete() async {
    final wasSignedIn = _current != null;
    _current = null;
    _removeTab();
    persistent.remove(key);
    if (wasSignedIn) {
      persistent.write(signOutsKey, '${(int.tryParse(_signOuts) ?? 0) + 1}');
      _channel?.post(_signedOut);
    }
  }

  /// Stops listening to the other tabs.
  Future<void> dispose() async => _subscription?.cancel();
}
