import 'cloud_sync_transport.dart';

CloudSyncTransport createTransport() => _StubCloudSyncTransport();

/// Safe non-IO fallback used on Web preview builds where `dart:io` is unavailable.
class _StubCloudSyncTransport implements CloudSyncTransport {
  @override
  bool get isSupported => false;

  @override
  Future<Map<String, dynamic>?> getJson(Uri uri) async {
    throw const CloudSyncHttpException(
      501,
      'Đồng bộ Realtime chạy trực tiếp trên iPhone (iOS).',
    );
  }

  @override
  Future<void> putJson(Uri uri, Map<String, dynamic> body) async {
    throw const CloudSyncHttpException(
      501,
      'Đồng bộ Realtime chạy trực tiếp trên iPhone (iOS).',
    );
  }

  @override
  Stream<CloudSseEvent> openSseStream(Uri uri) => const Stream.empty();

  @override
  void dispose() {}
}
