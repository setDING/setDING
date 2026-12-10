import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pocketbase/pocketbase.dart';

import '../data/attachment_storage.dart' show attachmentMimeType;
import '../platform/network_error.dart';
import '../util/log.dart';
import 'pocketbase_errors.dart';
import 'pocketbase_records.dart' as from;
import 'pocketbase_session.dart';
import 'sync_backend.dart';

const _log = Log('backend');

/// PDF and image attachments on PocketBase (ADR-0009, ADR-0070).
mixin PocketBaseAttachments on PocketBaseSession {
  @override
  Future<List<RemoteAttachment>> pullAttachments(
    String organizationId,
    int since,
  ) async => [
    for (final r in await recordsSince(
      'attachments',
      'organization',
      organizationId,
      since,
    ))
      from.attachment(r),
  ];

  @override
  Future<List<RemoteAttachment>> pullPersonalAttachments(
    String organizationId,
    int since,
  ) async => [
    // The server lists only the signed-in user's own (ADR-0083).
    for (final r in await recordsSince(
      'personal_attachments',
      'organization',
      organizationId,
      since,
    ))
      from.attachment(r),
  ];

  @override
  Future<RemoteAttachment> pushAttachment(
    RemoteAttachment attachment, {
    required bool create,
    List<int>? bytes,
  }) async {
    return signedIn(() async {
      final RecordModel r;
      if (create) {
        r = await pb
            .collection(attachment.collection)
            .create(
              body: {
                'id': attachment.id,
                'user': ?attachment.ownerId,
                'organization': attachment.organizationId,
                'song': attachment.songId,
                'name': attachment.name,
                'pages': ?attachment.pages,
                'size_bytes': attachment.sizeBytes,
                'deleted': attachment.deleted,
                'deleted_at': from.dateValue(attachment.deletedAt),
              },
              files: [
                http.MultipartFile.fromBytes(
                  'file',
                  bytes ?? const [],
                  // The local file's name (`<id>.png`, …) keeps the type
                  // for the other devices (#1227); the server checks the
                  // content.
                  filename: attachment.file ?? '${attachment.id}.pdf',
                  contentType: MediaType.parse(
                    attachmentMimeType(attachment.file ?? 'file.pdf'),
                  ),
                ),
              ],
            );
      } else {
        r = await pb
            .collection(attachment.collection)
            .update(
              attachment.id,
              body: {
                'name': attachment.name,
                'deleted': attachment.deleted,
                'deleted_at': from.dateValue(attachment.deletedAt),
                // Deleted permanently from the trash (ADR-0070).
                if (attachment.purged) 'purged': true,
              },
            );
      }
      return from.attachment(r);
    });
  }

  @override
  AttachmentDownloads openDownloads() =>
      _PocketBaseDownloads(this, pb, clientFactory());
}

/// Downloads with one HTTP client and a shared file token, renewed after a
/// minute (file tokens are short-lived).
class _PocketBaseDownloads implements AttachmentDownloads {
  _PocketBaseDownloads(this._backend, this._pb, this._client);

  static const _tokenAge = Duration(minutes: 1);

  final PocketBaseSession _backend;
  final PocketBase _pb;
  final http.Client _client;
  Future<String>? _token;
  DateTime _tokenTime = DateTime(0);

  Future<String> _fileToken() {
    final now = DateTime.now();
    if (_token == null || now.difference(_tokenTime) > _tokenAge) {
      _tokenTime = now;
      _token = _pb.files.getToken();
    }
    return _token!;
  }

  @override
  Future<void> download(
    RemoteAttachment attachment,
    StreamSink<List<int>> target,
  ) async {
    if (_backend.currentUser == null) {
      throw const BackendException(BackendErrorKind.signedOut);
    }
    try {
      final token = await _fileToken();
      final uri = Uri.parse(
        '${_backend.serverUrl}/api/files/${attachment.collection}/'
        '${attachment.id}/${attachment.file}',
      ).replace(queryParameters: {'token': token});
      var response = await _client.send(http.Request('GET', uri));
      for (final wait in _backend.rateLimitBackoff) {
        if (response.statusCode != 429) break;
        await response.stream.drain<void>();
        _log.info(
          'Rate limited (HTTP 429), retrying in ${wait.inMilliseconds} ms',
        );
        await Future<void>.delayed(wait);
        response = await _client.send(http.Request('GET', uri));
      }
      if (response.statusCode != 200) {
        await response.stream.drain<void>();
        throw BackendException(switch (response.statusCode) {
          404 => BackendErrorKind.notAllowed,
          429 => BackendErrorKind.rateLimited,
          _ => BackendErrorKind.server,
        }, response.statusCode);
      }
      await target.addStream(response.stream);
    } on ClientException catch (e) {
      _token = null; // e.g. a failed token request: ask again next time
      throw backendExceptionFrom(e);
    } on http.ClientException catch (e) {
      throw BackendException(BackendErrorKind.network, e);
    } catch (e) {
      // The connection broke while the file was arriving (native only).
      if (!isSocketException(e)) rethrow;
      throw BackendException(BackendErrorKind.network, e);
    }
  }

  @override
  void close() => _client.close();
}
