import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@immutable
class ReceiptScanResult {
  const ReceiptScanResult({
    required this.ocrText,
    required this.imagePath,
  });

  final String ocrText;
  final String imagePath;
}

@immutable
class VoiceInputEvent {
  const VoiceInputEvent({
    required this.text,
    required this.isFinal,
    this.error,
  });

  final String text;
  final bool isFinal;
  final String? error;
}

@immutable
class IncomingNativeIntent {
  const IncomingNativeIntent({
    required this.kind,
    this.url,
    this.actionType,
  });

  /// 'url' or 'quick_action'
  final String kind;
  final String? url;
  final String? actionType;
}

enum NativeBiometryKind { faceId, touchId, none }

@immutable
class DeviceCapabilities {
  const DeviceCapabilities({
    this.biometryKind = NativeBiometryKind.faceId,
    this.deviceName = 'iPhone',
  });

  final NativeBiometryKind biometryKind;
  final String deviceName;

  bool get isTouchId => biometryKind == NativeBiometryKind.touchId;
  String get biometricLabel => isTouchId ? 'Touch ID' : 'Face ID';
}

@immutable
class DeviceTiltReading {
  const DeviceTiltReading(this.dx, this.dy);

  /// Normalized horizontal roll in [-1.0, 1.0].
  final double dx;

  /// Normalized vertical pitch in [-1.0, 1.0].
  final double dy;
}

@immutable
class BillNotificationPayload {
  const BillNotificationPayload({
    required this.id,
    required this.title,
    required this.body,
    required this.day,
    required this.hour,
  });

  final String id;
  final String title;
  final String body;
  final int day;
  final int hour;

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'body': body,
    'day': day,
    'hour': hour,
  };
}

/// Bridges Flutter to native iOS frameworks (Apple Vision OCR, SFSpeechRecognizer,
/// UIActivityViewController, UIDocumentPicker, UNUserNotificationCenter,
/// URL Schemes `kova://`, Home Screen Quick Actions, and WidgetKit UserDefaults).
/// Falls back cleanly on Web & widget tests without throwing.
class KovaNativeService {
  KovaNativeService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.kova.app/native');

  final MethodChannel _channel;
  bool _attached = false;

  void attachHandler() {
    if (_attached || !isNativeIos) return;
    _attached = true;
    _channel.setMethodCallHandler(_handleNativeCallback);
  }
  final StreamController<VoiceInputEvent> _voiceCtrl =
      StreamController<VoiceInputEvent>.broadcast();
  final StreamController<IncomingNativeIntent> _intentCtrl =
      StreamController<IncomingNativeIntent>.broadcast();
  final StreamController<DeviceTiltReading> _tiltCtrl =
      StreamController<DeviceTiltReading>.broadcast();

  Stream<VoiceInputEvent> get voiceStream => _voiceCtrl.stream;
  Stream<IncomingNativeIntent> get intentStream => _intentCtrl.stream;
  Stream<DeviceTiltReading> get tiltStream => _tiltCtrl.stream;

  bool get isNativeIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<dynamic> _handleNativeCallback(MethodCall call) async {
    switch (call.method) {
      case 'onVoiceResult':
        final args = (call.arguments as Map?)?.cast<String, dynamic>() ?? {};
        _voiceCtrl.add(
          VoiceInputEvent(
            text: args['text'] as String? ?? '',
            isFinal: args['isFinal'] as bool? ?? false,
          ),
        );
      case 'onVoiceError':
        final msg = call.arguments as String? ?? 'Không thể nhận diện giọng nói';
        _voiceCtrl.add(VoiceInputEvent(text: '', isFinal: true, error: msg));
      case 'onDeepLink':
        final url = call.arguments as String?;
        if (url != null && url.isNotEmpty) {
          _intentCtrl.add(IncomingNativeIntent(kind: 'url', url: url));
        }
      case 'onQuickAction':
        final action = call.arguments as String?;
        if (action != null && action.isNotEmpty) {
          _intentCtrl.add(
            IncomingNativeIntent(kind: 'quick_action', actionType: action),
          );
        }
      case 'onTiltUpdate':
        final args = (call.arguments as Map?)?.cast<String, dynamic>() ?? {};
        final dx = (args['dx'] as num?)?.toDouble() ?? 0.0;
        final dy = (args['dy'] as num?)?.toDouble() ?? 0.0;
        _tiltCtrl.add(DeviceTiltReading(dx.clamp(-1.0, 1.0), dy.clamp(-1.0, 1.0)));
    }
  }

  Future<IncomingNativeIntent?> consumeInitialIntent() async {
    if (!isNativeIos) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getInitialIntent',
      );
      if (raw == null) return null;
      final kind = raw['kind'] as String?;
      if (kind == null) return null;
      return IncomingNativeIntent(
        kind: kind,
        url: raw['url'] as String?,
        actionType: raw['actionType'] as String?,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Opens native iOS Camera or Photo Library with built-in cropper and returns
  /// a compact 240x240 base64 JPEG ready for offline storage & E2EE Cloud Sync.
  Future<String?> pickAvatarPhoto({bool useCamera = false}) async {
    if (!isNativeIos) return null;
    try {
      return await _channel.invokeMethod<String>('pickAvatarPhoto', {
        'source': useCamera ? 'camera' : 'gallery',
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<ReceiptScanResult?> scanReceipt({bool useCamera = true}) async {
    if (!isNativeIos) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'scanReceipt',
        {'source': useCamera ? 'camera' : 'gallery'},
      );
      if (raw == null) return null;
      final path = raw['imagePath'] as String? ?? '';
      final text = raw['text'] as String? ?? '';
      if (path.isEmpty && text.isEmpty) return null;
      return ReceiptScanResult(ocrText: text, imagePath: path);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<Uint8List?> readReceiptImage(String relativePath) async {
    if (!isNativeIos || relativePath.isEmpty) return null;
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'readReceiptImage',
        {'path': relativePath},
      );
      return bytes;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> deleteReceiptImage(String relativePath) async {
    if (!isNativeIos || relativePath.isEmpty) return;
    try {
      await _channel.invokeMethod<void>('deleteReceiptImage', {
        'path': relativePath,
      });
    } on PlatformException {
      // Ignore cleanup failures
    } on MissingPluginException {
      // Ignore on unsupported platforms
    }
  }

  Future<String?> startVoiceInput({String locale = 'vi-VN'}) async {
    if (!isNativeIos) {
      return 'Tính năng nhận diện giọng nói offline hoạt động trên iPhone (iOS).';
    }
    try {
      final error = await _channel.invokeMethod<String>('startVoiceInput', {
        'locale': locale,
      });
      return error;
    } on PlatformException catch (e) {
      return e.message ?? 'Không thể mở micro';
    } on MissingPluginException {
      return 'Chưa hỗ trợ micro trên nền tảng này';
    }
  }

  Future<void> stopVoiceInput() async {
    if (!isNativeIos) return;
    try {
      await _channel.invokeMethod<void>('stopVoiceInput');
    } on PlatformException {
      // Ignore
    } on MissingPluginException {
      // Ignore
    }
  }

  Future<bool> shareFile({
    required String filename,
    required String content,
    String? subject,
  }) async {
    if (!isNativeIos) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('shareFile', {
        'filename': filename,
        'content': content,
        'subject': subject ?? filename,
      });
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<String?> pickBackupFile() async {
    if (!isNativeIos) return null;
    try {
      return await _channel.invokeMethod<String>('pickBackupFile');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> scheduleNotifications({
    required bool dailyEnabled,
    required int dailyHour,
    required int dailyMinute,
    required List<BillNotificationPayload> bills,
  }) async {
    if (!isNativeIos) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('scheduleNotifications', {
        'dailyEnabled': dailyEnabled,
        'dailyHour': dailyHour,
        'dailyMinute': dailyMinute,
        'bills': bills.map((b) => b.toMap()).toList(),
      });
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> syncWidgetSummary({
    required int dailySafeSpend,
    required int monthExpense,
    required int monthBudget,
    required int availableCash,
    required int creditDebt,
  }) async {
    if (!isNativeIos) return;
    try {
      await _channel.invokeMethod<void>('syncWidgetSummary', {
        'dailySafeSpend': dailySafeSpend,
        'monthExpense': monthExpense,
        'monthBudget': monthBudget,
        'availableCash': availableCash,
        'creditDebt': creditDebt,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } on PlatformException {
      // Ignore widget sync failures
    } on MissingPluginException {
      // Ignore
    }
  }

  Future<DeviceCapabilities> getDeviceCapabilities() async {
    if (!isNativeIos) return const DeviceCapabilities();
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getDeviceCapabilities',
      );
      if (raw == null) return const DeviceCapabilities();
      final bio = raw['biometryType'] as String? ?? 'faceId';
      final kind = switch (bio) {
        'touchId' => NativeBiometryKind.touchId,
        'none' => NativeBiometryKind.none,
        _ => NativeBiometryKind.faceId,
      };
      final name = (raw['deviceName'] as String?)?.trim() ?? 'iPhone';
      return DeviceCapabilities(
        biometryKind: kind,
        deviceName: name.isEmpty ? 'iPhone' : name,
      );
    } on PlatformException {
      return const DeviceCapabilities();
    } on MissingPluginException {
      return const DeviceCapabilities();
    }
  }

  /// Generates a sharp high-DPI QR PNG via native Apple CoreImage `CIQRCodeGenerator`.
  Future<Uint8List?> generateQrCodePng(String content) async {
    if (!isNativeIos || content.isEmpty) return null;
    try {
      return await _channel.invokeMethod<Uint8List>('generateQrCode', {
        'content': content,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Opens native iOS AVCaptureSession QR scanner and returns scanned string (or null).
  Future<String?> scanQrCode() async {
    if (!isNativeIos) return null;
    try {
      return await _channel.invokeMethod<String>('scanQrCode');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> startTiltUpdates() async {
    if (!isNativeIos) return;
    try {
      await _channel.invokeMethod<void>('startTiltUpdates');
    } on PlatformException {
      // Ignore on unsupported devices
    } on MissingPluginException {
      // Ignore
    }
  }

  Future<void> stopTiltUpdates() async {
    if (!isNativeIos) return;
    try {
      await _channel.invokeMethod<void>('stopTiltUpdates');
    } on PlatformException {
      // Ignore
    } on MissingPluginException {
      // Ignore
    }
  }

  void dispose() {
    _voiceCtrl.close();
    _intentCtrl.close();
    _tiltCtrl.close();
  }
}
