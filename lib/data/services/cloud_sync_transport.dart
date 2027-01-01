import 'dart:async';

import 'package:flutter/foundation.dart';

import 'cloud_sync_transport_stub.dart'
    if (dart.library.io) 'cloud_sync_transport_io.dart' as impl;

@immutable
class CloudSseEvent {
  const CloudSseEvent({required this.event, required this.data});

  final String event;
  final String data;
}

class CloudSyncHttpException implements Exception {
  const CloudSyncHttpException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

abstract class CloudSyncTransport {
  bool get isSupported;

  Future<Map<String, dynamic>?> getJson(Uri uri);

  Future<void> putJson(Uri uri, Map<String, dynamic> body);

  Stream<CloudSseEvent> openSseStream(Uri uri);

  void dispose();
}

CloudSyncTransport createPlatformCloudSyncTransport() =>
    impl.createTransport();
