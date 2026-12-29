import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../platform/http_client.dart';

/// Makes the HTTP client for ProPresenter; tests put a fake here.
final proPresenterHttpProvider = Provider<http.Client Function()>(
  (ref) => createHttpClient,
);

/// The default port of ProPresenter's network API.
const proPresenterPort = 50001;

/// The base address of ProPresenter from what a person types, e.g.
/// `192.168.1.50` or `http://192.168.1.50:50001/`; null if it is none.
/// ProPresenter offers its API over plain HTTP only.
Uri? parseProPresenterAddress(String input) {
  var text = input.trim();
  if (text.isEmpty) return null;
  if (!text.contains('://')) text = 'http://$text';
  final uri = Uri.tryParse(text);
  if (uri == null || !uri.isScheme('http') || uri.host.isEmpty) return null;
  if (uri.host.contains(RegExp(r'[\s%]'))) return null;
  // A typed port 80 is the default of http, so [Uri.hasPort] misses it.
  final port = uri.hasPort || RegExp(r':80(/|$)').hasMatch(text)
      ? uri.port
      : proPresenterPort;
  return Uri(scheme: 'http', host: uri.host, port: port);
}

/// ProPresenter refused a request or answered something unexpected.
class ProPresenterException implements Exception {
  const ProPresenterException(this.message, {this.status});

  final String message;

  /// The HTTP status, null without a usable answer.
  final int? status;

  @override
  String toString() => message;
}

/// A library or a presentation of ProPresenter.
typedef ProPresenterItem = ({String uuid, String name, int? index});

/// An arrangement of a presentation: an order of its groups.
typedef ProPresenterArrangement = ({String uuid, String name});

/// The group names of a presentation in order, e.g. `Verse 1`, and its
/// arrangements.
typedef ProPresenterPresentation = ({
  List<String> groups,
  List<ProPresenterArrangement> arrangements,
});

/// What a ProPresenter answers when setDING connects to it: its version as
/// it calls itself, and what its libraries hold.
typedef ProPresenterConnection = ({
  String version,
  int libraries,
  List<ProPresenterItem> presentations,
});

/// The parts of ProPresenter's network API a playlist needs
/// (https://openapi.propresenter.com/, ADR-0086, #1806). It only creates a
/// playlist and sets the contents of a playlist; nothing else is changed.
class ProPresenterClient {
  ProPresenterClient(
    this._http,
    this.base, {
    this.onLog,
    this.timeout = const Duration(seconds: 8),
  });

  final http.Client _http;
  final Uri base;

  /// Gets a line per request and answer. Lyrics are never logged.
  final void Function(String line)? onLog;
  final Duration timeout;

  void close() => _http.close();

  /// Asks for the version and the presentations of all libraries.
  Future<ProPresenterConnection> connect() async {
    final info = await version();
    final all = await libraries();
    return (
      version: '${info['host_description'] ?? info['name'] ?? ''}',
      libraries: all.length,
      presentations: [
        for (final library in all) ...await presentations(library),
      ],
    );
  }

  /// Name, platform and version of the running ProPresenter.
  Future<Map<String, Object?>> version() async =>
      _map(await _request('GET', ['version']));

  Future<List<ProPresenterItem>> libraries() async =>
      _items(await _request('GET', ['v1', 'libraries']));

  /// The presentations of [library], asked for by name as the API advises.
  Future<List<ProPresenterItem>> presentations(ProPresenterItem library) async {
    final answer = _map(
      await _request('GET', ['v1', 'library', library.name], logBody: false),
    );
    final items = _items(answer['items']);
    onLog?.call('  ${library.name}: ${items.length} presentations');
    return items;
  }

  /// The groups and arrangements of a presentation. The API description does
  /// not mention the arrangements, so what they look like goes into the log.
  Future<ProPresenterPresentation> presentation(String uuid) async {
    final answer = _map(
      await _request('GET', ['v1', 'presentation', uuid], logBody: false),
    );
    // Some versions wrap the answer in `presentation`.
    final presentation = answer['presentation'] is Map
        ? _map(answer['presentation'])
        : answer;
    onLog?.call('  fields: ${presentation.keys.join(', ')}');
    final groups = [
      if (presentation['groups'] case final List<Object?> list)
        for (final g in list)
          if (g is Map) (uuid: '${g['uuid']}', name: '${g['name']}'),
    ];
    onLog?.call('  groups: ${groups.map((g) => g.name).join(', ')}');
    final arrangements = <ProPresenterArrangement>[];
    if (presentation['arrangements'] case final List<Object?> list) {
      for (final a in list) {
        if (a is! Map) continue;
        // The groups of an arrangement are UUIDs; never log slides.
        onLog?.call(
          '  arrangement: ${jsonEncode({
            for (final e in a.entries)
              if (const {'id', 'uuid', 'name', 'index'}.contains(e.key)) '${e.key}': e.value,
          })} fields: ${a.keys.join(', ')}',
        );
        final id = a['id'] is Map ? a['id'] as Map : a;
        final uuid = id['uuid'], name = id['name'];
        if (uuid is! String || uuid.isEmpty || name is! String) continue;
        final order = [
          if (a['groups'] case final List<Object?> ids)
            for (final g in ids)
              groups
                      .where((x) => x.uuid == (g is Map ? g['uuid'] : g))
                      .firstOrNull
                      ?.name ??
                  '?',
        ];
        onLog?.call('  $name: ${order.join(', ')}');
        arrangements.add((uuid: uuid, name: name));
      }
    }
    if (presentation['current_arrangement'] case final Object current) {
      onLog?.call('  current arrangement: $current');
    }
    return (
      groups: [for (final g in groups) g.name],
      arrangements: arrangements,
    );
  }

  /// Creates an empty playlist and returns its UUID.
  Future<String> createPlaylist(String name) async {
    final answer = _map(
      await _request(
        'POST',
        ['v1', 'playlists'],
        body: {'name': name, 'type': 'playlist'},
      ),
    );
    final id = answer['id'];
    final uuid = id is Map ? id['uuid'] : null;
    if (uuid is! String || uuid.isEmpty) {
      throw const ProPresenterException('The new playlist has no UUID');
    }
    return uuid;
  }

  /// Replaces the contents of the playlist [uuid].
  Future<void> setPlaylist(String uuid, List<Map<String, Object?>> items) =>
      _request('PUT', ['v1', 'playlist', uuid], body: items);

  /// The items of the playlist [uuid].
  Future<List<Map<String, Object?>>> playlist(String uuid) async {
    final items = _map(
      await _request('GET', ['v1', 'playlist', uuid]),
    )['items'];
    return [
      if (items is List)
        for (final i in items)
          if (i is Map) i.cast<String, Object?>(),
    ];
  }

  Future<Object?> _request(
    String method,
    List<String> path, {
    Object? body,
    bool logBody = true,
  }) async {
    final url = base.replace(pathSegments: path);
    final request = http.Request(method, url);
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    onLog?.call('$method ${url.path}${body == null ? '' : ' ${request.body}'}');
    final http.Response response;
    try {
      // Android and iOS release builds refuse plain HTTP. ProPresenter
      // offers nothing else, so it is allowed for these requests only.
      response = await runZoned(
        () async => http.Response.fromStream(await _http.send(request)),
        zoneValues: {#flutter.io.allow_http: true},
      ).timeout(timeout);
    } on Object catch (e) {
      onLog?.call('→ $e');
      throw ProPresenterException('$e');
    }
    final text = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    final shown = text.length > 2000 ? '${text.substring(0, 2000)} …' : text;
    onLog?.call(
      '→ ${response.statusCode}${logBody || !ok ? ' $shown' : ''}'.trimRight(),
    );
    if (!ok) {
      throw ProPresenterException(
        'HTTP ${response.statusCode}',
        status: response.statusCode,
      );
    }
    if (text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      throw const ProPresenterException('The answer is not JSON');
    }
  }

  static Map<String, Object?> _map(Object? value) {
    if (value is Map) return value.cast<String, Object?>();
    throw const ProPresenterException('Unexpected answer');
  }

  /// Items as `{uuid, name, index}` or wrapped as `{id: {…}}`.
  static List<ProPresenterItem> _items(Object? value) {
    if (value is! List) throw const ProPresenterException('Unexpected answer');
    final items = <ProPresenterItem>[];
    for (final entry in value) {
      if (entry is! Map) continue;
      final id = entry['id'] is Map ? entry['id'] as Map : entry;
      final uuid = id['uuid'], name = id['name'], index = id['index'];
      if (uuid is! String || name is! String) continue;
      items.add((uuid: uuid, name: name, index: index is int ? index : null));
    }
    return items;
  }
}
