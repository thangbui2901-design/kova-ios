import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'cloud_sync_transport.dart';

CloudSyncTransport createTransport() => IoCloudSyncTransport();

/// Native HTTPS + Server-Sent Events (SSE) transport for Firebase Realtime Database
/// using Dart's built-in `dart:io` [HttpClient] — zero CocoaPods/gRPC bloat,
/// sub-second realtime push on iOS 15+ through iOS 26.
class IoCloudSyncTransport implements CloudSyncTransport {
  final Set<HttpClient> _activeClients = {};

  @override
  bool get isSupported => true;

  HttpClient _newClient({Duration timeout = const Duration(seconds: 12)}) {
    final c = HttpClient()..connectionTimeout = timeout;
    _activeClients.add(c);
    return c;
  }

  void _releaseClient(HttpClient c) {
    _activeClients.remove(c);
    c.close(force: true);
  }

  @override
  Future<Map<String, dynamic>?> getJson(Uri uri) async {
    final client = _newClient();
    try {
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 12));
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final res = await req.close().timeout(const Duration(seconds: 12));
      final body = await res
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 12));
      _checkStatus(res.statusCode, body);
      final trimmed = body.trim();
      if (trimmed.isEmpty || trimmed == 'null') return null;
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } finally {
      _releaseClient(client);
    }
  }

  @override
  Future<void> putJson(Uri uri, Map<String, dynamic> body) async {
    final client = _newClient();
    try {
      final req = await client.putUrl(uri).timeout(const Duration(seconds: 12));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(body)));
      final res = await req.close().timeout(const Duration(seconds: 12));
      final resBody = await res
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 12));
      _checkStatus(res.statusCode, resBody);
    } finally {
      _releaseClient(client);
    }
  }

  @override
  Stream<CloudSseEvent> openSseStream(Uri uri) {
    late StreamController<CloudSseEvent> controller;
    HttpClient? client;
    StreamSubscription<String>? lineSub;
    var closed = false;

    Future<void> startStream() async {
      client = _newClient(timeout: const Duration(seconds: 15));
      try {
        final req = await client!.getUrl(uri).timeout(
          const Duration(seconds: 15),
        );
        req.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
        req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
        req.followRedirects = true;

        final res = await req.close().timeout(const Duration(seconds: 15));
        if (res.statusCode < 200 || res.statusCode >= 300) {
          final errBody = await res.transform(utf8.decoder).join();
          throw _statusException(res.statusCode, errBody);
        }

        var currentEvent = 'message';
        final dataLines = <String>[];

        lineSub = res
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(
              (line) {
                if (closed) return;
                if (line.isEmpty) {
                  if (dataLines.isNotEmpty) {
                    final ev = CloudSseEvent(
                      event: currentEvent,
                      data: dataLines.join('\n'),
                    );
                    dataLines.clear();
                    currentEvent = 'message';
                    if (!controller.isClosed) controller.add(ev);
                  }
                  return;
                }
                if (line.startsWith('event:')) {
                  currentEvent = line.substring(6).trim();
                } else if (line.startsWith('data:')) {
                  dataLines.add(line.substring(5).trim());
                }
              },
              onError: (Object err, StackTrace st) {
                if (!closed && !controller.isClosed) {
                  controller.addError(err, st);
                  controller.close();
                }
              },
              onDone: () {
                if (!closed && !controller.isClosed) {
                  controller.close();
                }
              },
              cancelOnError: true,
            );
      } catch (err, st) {
        if (!closed && !controller.isClosed) {
          controller.addError(err, st);
          await controller.close();
        }
      }
    }

    controller = StreamController<CloudSseEvent>(
      onListen: startStream,
      onCancel: () async {
        closed = true;
        await lineSub?.cancel();
        if (client != null) _releaseClient(client!);
      },
    );

    return controller.stream;
  }

  void _checkStatus(int statusCode, String body) {
    if (statusCode >= 200 && statusCode < 300) return;
    throw _statusException(statusCode, body);
  }

  CloudSyncHttpException _statusException(int statusCode, String body) {
    if (statusCode == 401 || statusCode == 403) {
      return const CloudSyncHttpException(
        403,
        'Firebase chặn quyền truy cập (403). Hãy kiểm tra lại Rules trong Firebase Realtime Database.',
      );
    }
    if (statusCode == 404) {
      return const CloudSyncHttpException(
        404,
        'Không tìm thấy URL Firebase Realtime Database (404). Hãy kiểm tra lại đường dẫn.',
      );
    }
    return CloudSyncHttpException(
      statusCode,
      'Lỗi máy chủ đồng bộ (HTTP $statusCode): ${body.length > 100 ? body.substring(0, 100) : body}',
    );
  }

  @override
  void dispose() {
    for (final c in _activeClients.toList()) {
      c.close(force: true);
    }
    _activeClients.clear();
  }
}
