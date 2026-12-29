import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A ProPresenter in memory with one playlist of its own ("Sunday").
class FakeProPresenter {
  /// The names of its presentations; their UUIDs are P1, P2, …
  List<String> presentations = ['Amazing Grace', 'Grosser Gott (Franz)'];

  /// What it calls itself.
  String version = 'ProPresenter 7.8';

  /// Item types it answers with an error.
  Set<String> refused = {};

  /// Item types it drops without an error.
  Set<String> dropped = {};

  /// Names of items it answers with an error.
  Set<String> refusedNames = {};

  /// Presentations need `presentation_info`.
  bool needsInfo = false;

  /// The arrangements of the presentations by their UUID, name by UUID.
  Map<String, Map<String, String>> arrangements = {};

  /// Whether it takes the arrangement of an item by its UUID or its name;
  /// otherwise it sets its own ("Standard").
  bool takesUuid = true, takesName = true;

  final playlists = <String, List<Object?>>{'sunday': []};
  final requests = <String>[];
  final sentItems = <List<Object?>>[];
  final plainHttpAllowed = <Object?>[];
  String? createdName;

  late final client = MockClient((request) async {
    requests.add('${request.method} ${request.url.path}');
    plainHttpAllowed.add(Zone.current[#flutter.io.allow_http]);
    final path = request.url.pathSegments;
    http.Response json(Object? body) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
    switch ((request.method, path)) {
      case ('GET', ['version']):
        return json({'name': 'Church', 'host_description': version});
      case ('GET', ['v1', 'libraries']):
        return json([
          {
            'id': {'uuid': 'L1', 'name': 'Lieder & mehr', 'index': 0},
          },
        ]);
      case ('GET', ['v1', 'library', 'Lieder & mehr']):
        return json({
          'updateType': 'all',
          'items': [
            for (final (i, name) in presentations.indexed)
              {'uuid': 'P${i + 1}', 'name': name, 'index': i},
          ],
        });
      case ('GET', ['v1', 'presentation', final id]):
        return json({
          'current_arrangement': '',
          'arrangements': [
            for (final MapEntry(:key, :value)
                in (arrangements[id] ?? const {}).entries)
              {
                'id': {'uuid': key, 'name': value, 'index': 0},
                'groups': ['G1', 'G1'],
              },
          ],
          'groups': [
            {
              'uuid': 'G1',
              'name': 'Verse 1',
              'slides': [
                {'text': 'How sweet the sound'},
              ],
            },
          ],
        });
      case ('POST', ['v1', 'playlists']):
        createdName = (jsonDecode(request.body) as Map)['name'] as String;
        playlists['new'] = [];
        return json({
          'id': {'uuid': 'new', 'name': 'x', 'index': 1},
          'type': 'playlist',
        });
      case ('PUT', ['v1', 'playlist', final id]):
        final items = jsonDecode(request.body) as List;
        sentItems.add(items);
        for (final i in items.cast<Map<String, Object?>>()) {
          // As ProPresenter 22.1 does: one bad item refuses the whole list.
          final info = i['presentation_info'];
          if ((i['id'] as Map)['uuid'] is! String) {
            return http.Response('invalid type: null, expected a string', 400);
          }
          if (info is Map && info['arrangement_name'] is! String) {
            return http.Response('missing field `arrangement_name`', 400);
          }
          if (refused.contains(i['type']) ||
              refusedNames.contains((i['id'] as Map)['name']) ||
              (needsInfo &&
                  i['type'] == 'presentation' &&
                  i['presentation_info'] == null)) {
            return http.Response('bad item', 400);
          }
        }
        playlists[id] = [
          for (final i in items)
            if (!dropped.contains((i as Map)['type']))
              {
                ...i,
                if (i['type'] == 'presentation')
                  'presentation_info': _info(i.cast<String, Object?>()),
              },
        ];
        return http.Response('', 204);
      case ('GET', ['v1', 'playlist', final id]):
        return json({
          'id': {'uuid': id},
          'items': playlists[id],
        });
    }
    return http.Response('', 404);
  });

  Map<String, Object?> _info(Map<String, Object?> item) {
    final uuid = (item['id']! as Map)['uuid'];
    final sent = item['presentation_info'] as Map? ?? const {};
    final own = arrangements[uuid] ?? const {};
    final chosen = own.entries
        .where(
          (a) =>
              takesUuid && a.key == sent['arrangement_uuid'] ||
              takesName && a.value == sent['arrangement_name'],
        )
        .firstOrNull;
    return {
      'presentation_uuid': uuid,
      'arrangement_name': chosen?.value ?? 'Standard',
      'arrangement_uuid': chosen?.key ?? 'A1',
    };
  }
}
