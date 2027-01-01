import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/finance_models.dart';
import '../theme/kova_theme.dart';
import 'kova_brand_logo.dart';

/// Shared circular user avatar supporting real uploaded photo (base64 JPEG),
/// Apple pastel monogram initials, emoji character, or default Kova brand logo.
class KovaAvatarCircle extends StatelessWidget {
  const KovaAvatarCircle({
    super.key,
    required this.ownerName,
    required this.avatarType,
    required this.avatarValue,
    required this.avatarColorValue,
    required this.size,
    this.isDark = false,
  });

  factory KovaAvatarCircle.fromSettings({
    Key? key,
    required AppSettings settings,
    required double size,
    required bool isDark,
  }) {
    return KovaAvatarCircle(
      key: key,
      ownerName: settings.ownerName,
      avatarType: settings.avatarType,
      avatarValue: settings.avatarValue,
      avatarColorValue: settings.avatarColorValue,
      size: size,
      isDark: isDark,
    );
  }

  final String ownerName;
  final String avatarType;
  final String avatarValue;
  final int avatarColorValue;
  final double size;
  final bool isDark;

  static final Map<String, Uint8List> _decodedCache = {};

  static Uint8List? _decodePhoto(String b64) {
    if (b64.isEmpty) return null;
    final cached = _decodedCache[b64];
    if (cached != null) return cached;
    try {
      final bytes = base64Decode(b64);
      if (_decodedCache.length > 8) _decodedCache.clear();
      _decodedCache[b64] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  static String initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'K';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);

    if (avatarType == 'photo' && avatarValue.isNotEmpty) {
      final bytes = _decodePhoto(avatarValue);
      if (bytes != null) {
        return ClipOval(
          child: SizedBox(
            width: size,
            height: size,
            child: Image.memory(
              bytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
          ),
        );
      }
    }

    if (avatarType == 'emoji' && avatarValue.isNotEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(avatarColorValue),
        ),
        child: Center(
          child: Text(
            avatarValue,
            style: TextStyle(fontSize: size * 0.54, height: 1.0),
          ),
        ),
      );
    }

    if (avatarType == 'monogram') {
      final text = avatarValue.isNotEmpty ? avatarValue : initialsOf(ownerName);
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(avatarColorValue),
        ),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.39,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              height: 1.0,
            ),
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: p.splashBg,
      ),
      child: Center(
        child: KovaBrandLogo(isDark: isDark, size: size * 0.74),
      ),
    );
  }
}
