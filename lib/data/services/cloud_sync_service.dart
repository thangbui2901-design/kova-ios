import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../domain/models/finance_models.dart';
import '../../domain/use_cases/vault_merger.dart';
import 'cloud_sync_transport.dart';
import 'secure_crypto_service.dart';

enum CloudSyncState {
  disabled,
  connecting,
  connected,
  syncing,
  offline,
  error,
}

@immutable
class CloudSyncStatus {
  const CloudSyncStatus({
    required this.state,
    this.lastSyncedMs = 0,
    this.errorMessage,
    this.hasPendingUpload = false,
    this.lastSyncedDeviceName = '',
  });

  final CloudSyncState state;
  final int lastSyncedMs;
  final String? errorMessage;
  final bool hasPendingUpload;
  final String lastSyncedDeviceName;

  static const CloudSyncStatus disabled = CloudSyncStatus(
    state: CloudSyncState.disabled,
  );
}

/// Zero-knowledge End-to-End Encrypted (E2EE) Realtime Sync engine
/// backed by Firebase Realtime Database HTTPS + Server-Sent Events (SSE).
class CloudSyncService {
  CloudSyncService({
    required this._crypto,
    CloudSyncTransport? transport,
  }) : _transport = transport ?? createPlatformCloudSyncTransport();

  final SecureCryptoService _crypto;
  final CloudSyncTransport _transport;

  SyncConfig _config = const SyncConfig();
  SyncConfig get config => _config;

  CloudSyncStatus _status = CloudSyncStatus.disabled;
  CloudSyncStatus get status => _status;

  String _deviceId = '';
  String get deviceId => _deviceId;

  bool get isPlatformSupported => _transport.isSupported;

  VaultSnapshot Function()? _getLocalVault;
  Future<void> Function(VaultSnapshot merged, bool fromRemote)?
  _onMergedVault;
  VoidCallback? _onStatusChanged;

  StreamSubscription<CloudSseEvent>? _sseSub;
  Timer? _uploadDebounce;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  bool _hasPendingUpload = false;
  bool _disposed = false;

  Future<SyncConfig> loadConfig() async {
    _deviceId = await _crypto.getOrCreateDeviceId();
    final raw = await _crypto.readSyncConfigJson();
    if (raw != null && raw.isNotEmpty) {
      try {
        _config = SyncConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        _config = const SyncConfig();
      }
    }
    return _config;
  }

  Future<void> saveConfig(SyncConfig next) async {
    _config = next;
    await _crypto.writeSyncConfigJson(jsonEncode(next.toJson()));
  }

  void bindCallbacks({
    required VaultSnapshot Function() getLocalVault,
    required Future<void> Function(VaultSnapshot merged, bool fromRemote)
    onMergedVault,
    required VoidCallback onStatusChanged,
  }) {
    _getLocalVault = getLocalVault;
    _onMergedVault = onMergedVault;
    _onStatusChanged = onStatusChanged;
  }

  Uri? _endpointUri() {
    if (!_config.isConfigured) return null;
    final base = _config.normalizedDatabaseUrl;
    final roomId = _crypto.deriveSyncRoomId(_config.syncKey);
    return Uri.tryParse('$base/kova_vaults/$roomId.json');
  }

  void _emitStatus(
    CloudSyncState state, {
    int? lastSyncedMs,
    String? errorMessage,
    String? lastSyncedDeviceName,
  }) {
    if (_disposed) return;
    _status = CloudSyncStatus(
      state: state,
      lastSyncedMs: lastSyncedMs ?? _status.lastSyncedMs,
      errorMessage: errorMessage,
      hasPendingUpload: _hasPendingUpload,
      lastSyncedDeviceName:
          lastSyncedDeviceName ??
          (_config.lastSyncedDeviceName.isNotEmpty
              ? _config.lastSyncedDeviceName
              : _status.lastSyncedDeviceName),
    );
    _onStatusChanged?.call();
  }

  /// Starts realtime SSE listening and performs an immediate sync handshake.
  Future<void> start() async {
    await stop();
    if (!_config.enabled || !_config.isConfigured) {
      _emitStatus(CloudSyncState.disabled);
      return;
    }
    if (!_transport.isSupported) {
      _emitStatus(
        CloudSyncState.offline,
        errorMessage: 'Đồng bộ Realtime hoạt động trực tiếp trên iPhone (iOS).',
      );
      return;
    }
    if (_deviceId.isEmpty) {
      _deviceId = await _crypto.getOrCreateDeviceId();
    }

    _emitStatus(
      CloudSyncState.connecting,
      lastSyncedMs: _config.lastSyncedMs,
    );
    final ok = await syncNow();
    if (ok && !_disposed && _config.enabled) {
      _openSseConnection();
    } else if (!_disposed && _config.enabled) {
      _scheduleReconnect();
    }
  }

  Future<void> stop() async {
    _uploadDebounce?.cancel();
    _uploadDebounce = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _sseSub?.cancel();
    _sseSub = null;
    _reconnectAttempt = 0;
  }

  /// Schedules a debounced E2EE upload after local vault mutation.
  void scheduleUpload(VaultSnapshot snapshot) {
    if (!_config.enabled || !_config.isConfigured) return;
    _hasPendingUpload = true;
    if (!_transport.isSupported) return;

    _uploadDebounce?.cancel();
    _uploadDebounce = Timer(const Duration(milliseconds: 350), () {
      unawaited(_uploadSnapshot(snapshot));
    });
  }

  /// Performs an immediate pull + merge + push handshake.
  Future<bool> syncNow() async {
    if (!_config.enabled || !_config.isConfigured) {
      _emitStatus(CloudSyncState.disabled);
      return false;
    }
    if (!_transport.isSupported) {
      _emitStatus(
        CloudSyncState.offline,
        errorMessage: 'Đồng bộ Realtime hoạt động trực tiếp trên iPhone (iOS).',
      );
      return false;
    }
    if (_config.looksLikeFirebaseConsoleUrl) {
      _emitStatus(
        CloudSyncState.error,
        errorMessage:
            'Bạn đang dán link trang chủ Firebase Console. Hãy vào Realtime Database → tab Data và copy link dạng https://...-default-rtdb.asia-southeast1.firebasedatabase.app',
      );
      return false;
    }
    final uri = _endpointUri();
    final localGetter = _getLocalVault;
    if (uri == null || localGetter == null) {
      _emitStatus(
        CloudSyncState.error,
        errorMessage: 'URL Firebase Database không hợp lệ.',
      );
      return false;
    }

    _emitStatus(CloudSyncState.syncing);
    try {
      final remoteEnvelope = await _transport.getJson(uri);
      final local = localGetter();

      if (remoteEnvelope == null) {
        // Brand-new cloud room: upload local encrypted vault immediately
        final uploaded = await _uploadSnapshot(local);
        return uploaded;
      }

      final handled = await _applyRemoteEnvelope(
        remoteEnvelope,
        allowSameDevice: false,
      );
      if (_hasPendingUpload) {
        await _uploadSnapshot(localGetter());
      } else if (handled) {
        final now = DateTime.now().millisecondsSinceEpoch;
        await _markSynced(now);
      } else {
        final now = DateTime.now().millisecondsSinceEpoch;
        await _markSynced(now);
      }
      return true;
    } on CloudSyncHttpException catch (e) {
      _emitStatus(CloudSyncState.error, errorMessage: e.message);
      return false;
    } on FormatException catch (e) {
      _emitStatus(CloudSyncState.error, errorMessage: e.message);
      return false;
    } catch (_) {
      _emitStatus(
        CloudSyncState.offline,
        errorMessage: 'Chưa có mạng — sẽ tự đồng bộ khi có Internet.',
      );
      return false;
    }
  }

  Future<bool> _uploadSnapshot(VaultSnapshot snapshot) async {
    final uri = _endpointUri();
    if (uri == null || !_config.enabled || !_transport.isSupported) {
      return false;
    }
    if (_deviceId.isEmpty) {
      _deviceId = await _crypto.getOrCreateDeviceId();
    }

    _emitStatus(CloudSyncState.syncing);
    try {
      final plainJson = jsonEncode(snapshot.toJson());
      final ciphertext = _crypto.encryptSyncPayload(plainJson, _config.syncKey);
      final now = DateTime.now().millisecondsSinceEpoch;
      final payload = <String, dynamic>{
        'ciphertext': ciphertext,
        'updatedAtMs': snapshot.updatedAtMs > 0 ? snapshot.updatedAtMs : now,
        'deviceId': _deviceId,
        'deviceName': _config.deviceName.trim().isNotEmpty
            ? _config.deviceName.trim()
            : 'iPhone này',
        'schemaVersion': 5,
      };
      await _transport.putJson(uri, payload);
      _hasPendingUpload = false;
      await _markSynced(
        now,
        syncedDeviceName: _config.deviceName.trim().isNotEmpty
            ? _config.deviceName.trim()
            : 'iPhone này',
      );
      return true;
    } on CloudSyncHttpException catch (e) {
      _emitStatus(CloudSyncState.error, errorMessage: e.message);
      return false;
    } catch (_) {
      _hasPendingUpload = true;
      _emitStatus(
        CloudSyncState.offline,
        errorMessage: 'Đang chờ mạng để đẩy thay đổi lên Cloud...',
      );
      return false;
    }
  }

  void _openSseConnection() {
    final uri = _endpointUri();
    if (uri == null || _disposed || !_config.enabled) return;

    _sseSub?.cancel();
    _sseSub = _transport.openSseStream(uri).listen(
      (event) async {
        if (_disposed) return;
        _reconnectAttempt = 0;

        if (event.event == 'keep-alive') {
          if (_status.state != CloudSyncState.connected) {
            _emitStatus(CloudSyncState.connected);
          }
          return;
        }
        if (event.event == 'cancel' || event.event == 'auth_revoked') {
          _emitStatus(
            CloudSyncState.error,
            errorMessage: 'Kết nối Firebase bị từ chối. Kiểm tra lại Rules.',
          );
          return;
        }
        if (event.event == 'put' || event.event == 'patch') {
          if (_status.state != CloudSyncState.connected) {
            _emitStatus(CloudSyncState.connected);
          }
          await _handleSseDataEvent(event.data);
        }
      },
      onError: (Object err) {
        if (_disposed || !_config.enabled) return;
        if (err is CloudSyncHttpException) {
          _emitStatus(CloudSyncState.error, errorMessage: err.message);
        } else {
          _emitStatus(
            CloudSyncState.offline,
            errorMessage: 'Mất kết nối realtime — đang tự kết nối lại...',
          );
          _scheduleReconnect();
        }
      },
      onDone: () {
        if (_disposed || !_config.enabled) return;
        _scheduleReconnect();
      },
      cancelOnError: true,
    );
  }

  Future<void> _handleSseDataEvent(String rawData) async {
    try {
      final decoded = jsonDecode(rawData);
      if (decoded is! Map<String, dynamic>) return;
      final path = decoded['path'] as String? ?? '/';
      final data = decoded['data'];
      if (path != '/' || data is! Map<String, dynamic>) return;
      final applied = await _applyRemoteEnvelope(data, allowSameDevice: false);
      if (applied) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final remoteDev = (data['deviceName'] as String?)?.trim() ?? '';
        await _markSynced(now, syncedDeviceName: remoteDev);
      }
    } on FormatException catch (e) {
      _emitStatus(CloudSyncState.error, errorMessage: e.message);
    } catch (_) {
      // Ignore malformed SSE chunks
    }
  }

  Future<bool> _applyRemoteEnvelope(
    Map<String, dynamic> envelope, {
    required bool allowSameDevice,
  }) async {
    final senderId = envelope['deviceId'] as String? ?? '';
    if (!allowSameDevice && senderId.isNotEmpty && senderId == _deviceId) {
      return false;
    }
    final ciphertext = envelope['ciphertext'] as String?;
    if (ciphertext == null || ciphertext.isEmpty) return false;

    final plainJson = _crypto.decryptSyncPayload(ciphertext, _config.syncKey);
    final remoteMap = jsonDecode(plainJson) as Map<String, dynamic>;
    final remoteVault = VaultSnapshot.fromJson(remoteMap);

    final localGetter = _getLocalVault;
    final mergerCallback = _onMergedVault;
    if (localGetter == null || mergerCallback == null) return false;

    final local = localGetter();
    final hadPending = _hasPendingUpload;
    final merged = VaultMerger.merge(
      local: local,
      remote: remoteVault,
      hasUnsyncedLocalChanges: hadPending,
    );

    final remoteDeviceName = (envelope['deviceName'] as String?)?.trim() ?? '';
    await mergerCallback(merged, true);
    if (remoteDeviceName.isNotEmpty) {
      _config = _config.copyWith(lastSyncedDeviceName: remoteDeviceName);
    }
    if (hadPending) {
      // Push back converged snapshot so both devices match 100%
      await _uploadSnapshot(merged);
    }
    return true;
  }

  Future<void> _markSynced(
    int timestampMs, {
    String? syncedDeviceName,
  }) async {
    final dev = (syncedDeviceName != null && syncedDeviceName.isNotEmpty)
        ? syncedDeviceName
        : _config.lastSyncedDeviceName;
    _config = _config.copyWith(
      lastSyncedMs: timestampMs,
      lastSyncedDeviceName: dev,
    );
    await _crypto.writeSyncConfigJson(jsonEncode(_config.toJson()));
    _emitStatus(
      CloudSyncState.connected,
      lastSyncedMs: timestampMs,
      lastSyncedDeviceName: dev,
    );
  }

  void _scheduleReconnect() {
    if (_disposed || !_config.enabled) return;
    _reconnectTimer?.cancel();
    final delaySec = math.min(30, 2 * (1 << math.min(_reconnectAttempt, 4)));
    _reconnectAttempt++;
    _reconnectTimer = Timer(Duration(seconds: delaySec), () {
      if (_disposed || !_config.enabled) return;
      unawaited(start());
    });
  }

  void dispose() {
    _disposed = true;
    _uploadDebounce?.cancel();
    _reconnectTimer?.cancel();
    _sseSub?.cancel();
    _transport.dispose();
  }
}
