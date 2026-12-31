import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/biometric_auth_service.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_brand_logo.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

enum _IslandPhase { idle, scanning, verified, exiting }

/// Bespoke Frameless User-Logo Splash -> Top-Left Logo Glide + Editorial Greeting
/// + Floating 3D Brushed Emerald & Gold Kova Metal Card + Banking Password &
/// Native Dynamic Island Face ID Lock Screen.
class SplashLockOverlay extends StatefulWidget {
  const SplashLockOverlay({
    super.key,
    required this.viewModel,
    required this.replayToken,
    required this.onUnlocked,
  });

  final KovaViewModel viewModel;
  final int replayToken;
  final VoidCallback onUnlocked;

  @override
  State<SplashLockOverlay> createState() => _SplashLockOverlayState();
}

class _SplashLockOverlayState extends State<SplashLockOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _logoCtrl;
  late final AnimationController _ambientCtrl;
  late final AnimationController _faceScanCtrl;
  late final AnimationController _checkCtrl;
  late final AnimationController _shakeCtrl;

  final TextEditingController _passCtrl = TextEditingController();
  final FocusNode _passFocus = FocusNode();

  bool _isLoginPhase = false;
  bool _isUnlocking = false;
  bool _obscurePassword = true;
  bool _cardShimmer = false;
  _IslandPhase _islandPhase = _IslandPhase.idle;
  String? _statusText;
  Color? _statusColor;

  // Interactive 3D Metal Card tilt state
  Offset? _cardPointer;

  Timer? _phaseTimer;
  final List<Timer> _scanTimers = [];
  late final List<_Stardust> _particles;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(42);
    _particles = List.generate(
      36,
      (_) => _Stardust(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        r: 1.0 + rng.nextDouble() * 2.1,
        speed: 0.015 + rng.nextDouble() * 0.03,
        phase: rng.nextDouble() * math.pi * 2,
        isGold: rng.nextBool(),
      ),
    );

    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
    _faceScanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1120),
    );
    _checkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _startSplashSequence();
  }

  @override
  void didUpdateWidget(covariant SplashLockOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.replayToken != widget.replayToken) {
      _startSplashSequence();
    }
  }

  void _clearTimers() {
    _phaseTimer?.cancel();
    for (final t in _scanTimers) {
      t.cancel();
    }
    _scanTimers.clear();
  }

  void _startSplashSequence() {
    _clearTimers();
    _passCtrl.clear();
    _faceScanCtrl.reset();
    _checkCtrl.reset();
    setState(() {
      _isLoginPhase = false;
      _isUnlocking = false;
      _obscurePassword = true;
      _islandPhase = _IslandPhase.idle;
      _statusText = null;
      _statusColor = null;
    });
    _logoCtrl
      ..reset()
      ..forward();

    _phaseTimer = Timer(const Duration(milliseconds: 1320), () {
      if (!mounted) return;
      setState(() => _isLoginPhase = true);
    });
  }

  Future<void> _runFaceId() async {
    if (_isUnlocking || _islandPhase != _IslandPhase.idle) return;
    HapticFeedback.mediumImpact();
    final p = KovaThemeScope.of(context);
    setState(() {
      _islandPhase = _IslandPhase.scanning;
      _statusText = 'Đang quét Face ID...';
      _statusColor = p.accent;
    });
    _faceScanCtrl
      ..reset()
      ..forward();

    // Invoke real native Face ID on iOS/Android while keeping silky visual flow
    final authFuture = widget.viewModel.authenticateWithFaceId();
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 1080));
    final results = await Future.wait<dynamic>([authFuture, minDelay]);
    final outcome = results.first as BiometricAuthStatus;
    if (!mounted) return;

    if (outcome == BiometricAuthStatus.cancelledOrFailed) {
      setState(() {
        _islandPhase = _IslandPhase.idle;
        _statusText = 'Xác thực Face ID bị hủy · Hãy nhập mật khẩu';
        _statusColor = p.neg;
      });
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() {
      _islandPhase = _IslandPhase.verified;
      _statusText = 'Đã xác thực Face ID ✓';
      _statusColor = p.pos;
    });
    _checkCtrl
      ..reset()
      ..forward();

    _scanTimers.add(
      Timer(const Duration(milliseconds: 660), _completeUnlock),
    );
  }

  Future<void> _submitPassword() async {
    if (_isUnlocking || _islandPhase != _IslandPhase.idle) return;
    final p = KovaThemeScope.of(context);
    final candidate = _passCtrl.text.trim();
    final ok = await widget.viewModel.verifyPassword(candidate);
    if (!mounted) return;

    if (ok) {
      HapticFeedback.mediumImpact();
      setState(() {
        _statusText = 'Đăng nhập thành công ✓';
        _statusColor = p.pos;
      });
      _scanTimers.add(
        Timer(const Duration(milliseconds: 220), _completeUnlock),
      );
    } else {
      HapticFeedback.vibrate();
      _shakeCtrl
        ..reset()
        ..forward();
      setState(() {
        _statusText = 'Mật khẩu chưa đúng · Mật khẩu mặc định là 123456';
        _statusColor = p.neg;
      });
      _passFocus.requestFocus();
    }
  }

  void _completeUnlock() {
    if (_isUnlocking || !mounted) return;
    setState(() {
      _isUnlocking = true;
      if (_islandPhase != _IslandPhase.idle) {
        _islandPhase = _IslandPhase.exiting;
      }
    });
    _scanTimers.add(
      Timer(const Duration(milliseconds: 110), () {
        if (!mounted) return;
        setState(() => _islandPhase = _IslandPhase.idle);
      }),
    );
    _scanTimers.add(
      Timer(const Duration(milliseconds: 460), () {
        if (!mounted) return;
        widget.onUnlocked();
      }),
    );
  }

  @override
  void dispose() {
    _clearTimers();
    _logoCtrl.dispose();
    _ambientCtrl.dispose();
    _faceScanCtrl.dispose();
    _checkCtrl.dispose();
    _shakeCtrl.dispose();
    _passCtrl.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final now = DateTime.now();
    final greeting = VnFormat.greetingForHour(now.hour);
    final (weekday, dayMonth) = VnFormat.editorialDate(now);
    final ownerName = widget.viewModel.settings.ownerName;

    return AnimatedScale(
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      scale: _isUnlocking ? 1.07 : 1.0,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 440),
        curve: Curves.easeOutCubic,
        opacity: _isUnlocking ? 0.0 : 1.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final safeTop = MediaQuery.paddingOf(context).top;
            final topOffset = math.max(safeTop + 14.0, 48.0);

            return Stack(
              fit: StackFit.expand,
              children: [
                // Frosted Glass Backdrop transition from solid Splash -> translucent Login
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 620),
                  child: _isLoginPhase
                      ? ClipRect(
                          key: const ValueKey('glass_bg'),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                            child: Container(color: p.splashGlassBg),
                          ),
                        )
                      : Container(
                          key: const ValueKey('solid_bg'),
                          color: p.splashBg,
                        ),
                ),

                // Volumetric Botanical Emerald-Gold Aurora + 60fps Stardust Canvas
                IgnorePointer(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 650),
                    opacity: _isLoginPhase ? 0.34 : 1.0,
                    child: AnimatedBuilder(
                      animation: _ambientCtrl,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _AuroraStardustPainter(
                            t: _ambientCtrl.value,
                            isDark: p.isDark,
                            particles: _particles,
                          ),
                          size: Size(width, height),
                        );
                      },
                    ),
                  ),
                ),

                // Frameless Floating User Logo gliding smoothly from Center -> Top-Left
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 760),
                  curve: Curves.easeOutCubic,
                  left: _isLoginPhase ? 22 : (width - 144) / 2,
                  top: _isLoginPhase ? topOffset + 6 : (height - 176) / 2,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 760),
                        curve: Curves.easeOutCubic,
                        width: _isLoginPhase ? 60 : 144,
                        height: _isLoginPhase ? 60 : 144,
                        child: AnimatedBuilder(
                          animation: _logoCtrl,
                          builder: (context, _) {
                            return KovaBrandLogo(
                              isDark: p.isDark,
                              size: _isLoginPhase ? 60 : 144,
                              progress: _logoCtrl.value,
                            );
                          },
                        ),
                      ),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 280),
                        opacity: _isLoginPhase ? 0.0 : 1.0,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: ShaderMask(
                            shaderCallback: (bounds) => LinearGradient(
                              colors: p.isDark
                                  ? const [
                                      Color(0xFFD5F7DE),
                                      Color(0xFFF8B844),
                                      Color(0xFF68C48A),
                                    ]
                                  : const [
                                      Color(0xFF145938),
                                      Color(0xFFD99626),
                                      Color(0xFF145938),
                                    ],
                            ).createShader(bounds),
                            child: Text(
                              'KOVA',
                              style: p.textStyle(
                                size: 20,
                                weight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 4.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Phase 2 Login Content (Scroll-safe on short screens & keyboard open!)
                if (_isLoginPhase)
                  SafeArea(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0.0,
                            height -
                                safeTop -
                                MediaQuery.paddingOf(context).bottom,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    height: 64,
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              weekday,
                                              style: p.textStyle(
                                                size: 11,
                                                weight: FontWeight.w600,
                                                color: p.muted.withValues(
                                                  alpha: 0.7,
                                                ),
                                                letterSpacing: 1.8,
                                              ),
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              dayMonth,
                                              style: p.textStyle(
                                                size: 16,
                                                weight: FontWeight.w700,
                                                tabular: true,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // Editorial Personal Greeting tightly paired beneath top-left logo
                                  TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0, end: 1),
                                    duration: const Duration(milliseconds: 560),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, v, child) => Opacity(
                                      opacity: v,
                                      child: Transform.translate(
                                        offset: Offset(0, (1 - v) * 14),
                                        child: child,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          greeting,
                                          style: p.textStyle(
                                            size: 16,
                                            weight: FontWeight.w500,
                                            color: p.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          ownerName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: p.textStyle(
                                            size: 29,
                                            weight: FontWeight.w700,
                                            height: 1.15,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 20,
                                ),
                                child: _buildFloatingMetalCard(
                                  ownerName,
                                  math.max(240.0, width - 48.0),
                                ),
                              ),

                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Banking-Style Password Pill (Left) + Round Face ID Button (Right)
                                  _buildBankingControls(p),

                                  const SizedBox(height: 14),

                                  // Quiet Security Footer
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        CupertinoIcons.lock_fill,
                                        size: 12,
                                        color: p.muted.withValues(alpha: 0.6),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Bảo mật AES-256 · Keychain',
                                        style: p.textStyle(
                                          size: 11.5,
                                          weight: FontWeight.w500,
                                          color: p.muted.withValues(
                                            alpha: 0.65,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Native Dynamic Island Face ID Top Overlay
                Positioned(
                  top: math.max(safeTop + 6.0, 12.0),
                  left: 0,
                  right: 0,
                  child: Center(child: _buildDynamicIsland()),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFloatingMetalCard(String ownerName, double cardWidth) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 680),
      curve: Curves.easeOutCubic,
      builder: (context, enterV, child) => Opacity(
        opacity: enterV,
        child: Transform.translate(
          offset: Offset(0, (1 - enterV) * 26),
          child: Transform.scale(scale: 0.93 + 0.07 * enterV, child: child),
        ),
      ),
      child: AnimatedBuilder(
        animation: _ambientCtrl,
        builder: (context, _) {
          final wave = math.sin(_ambientCtrl.value * math.pi * 2);
          final isHovering = _cardPointer != null;
          final rotX = isHovering
              ? (0.5 - _cardPointer!.dy) * 0.28
              : (4 + wave * 2) * math.pi / 180;
          final rotY = isHovering
              ? (_cardPointer!.dx - 0.5) * 0.34
              : (-1 + wave * 6.5) * math.pi / 180;
          final floatY = isHovering ? -4.0 : -4.0 + wave * 4.0;
          final shadowScale = isHovering ? 0.88 : 0.88 - wave * 0.06;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MouseRegion(
                onHover: (e) {
                  setState(() {
                    _cardPointer = Offset(
                      (e.localPosition.dx / cardWidth).clamp(0.0, 1.0),
                      (e.localPosition.dy / 192).clamp(0.0, 1.0),
                    );
                  });
                },
                onExit: (_) => setState(() => _cardPointer = null),
                child: GestureDetector(
                  onPanUpdate: (d) {
                    setState(() {
                      _cardPointer = Offset(
                        (d.localPosition.dx / cardWidth).clamp(0.0, 1.0),
                        (d.localPosition.dy / 192).clamp(0.0, 1.0),
                      );
                    });
                  },
                  onPanEnd: (_) => setState(() => _cardPointer = null),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _cardShimmer = true);
                    Timer(const Duration(milliseconds: 820), () {
                      if (mounted) setState(() => _cardShimmer = false);
                    });
                  },
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..translateByDouble(0.0, floatY, 0.0, 1.0)
                      ..rotateX(rotX)
                      ..rotateY(rotY),
                    child: Container(
                      height: 192,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF134C30),
                                Color(0xFF092618),
                                Color(0xFF061A10),
                              ],
                            ),
                            border: Border.all(
                              color: const Color(0x4DF8C662),
                              width: 1.0,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x9E05180E),
                                blurRadius: 42,
                                spreadRadius: -14,
                                offset: Offset(0, 24),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(26),
                            child: Stack(
                              children: [
                                // Subtle geometric rings + gold ambient glow
                                Positioned(
                                  right: -46,
                                  bottom: -56,
                                  child: Container(
                                    width: 192,
                                    height: 192,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0x2BF8C662),
                                        width: 1.2,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: -24,
                                  top: -34,
                                  child: Container(
                                    width: 150,
                                    height: 150,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          Color(0x3DF8C662),
                                          Color(0x00F8C662),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                // Interactive pointer gold glare
                                if (_cardPointer != null)
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: RadialGradient(
                                          center: Alignment(
                                            _cardPointer!.dx * 2 - 1,
                                            _cardPointer!.dy * 2 - 1,
                                          ),
                                          radius: 0.72,
                                          colors: const [
                                            Color(0x52FDE8B0),
                                            Color(0x1A68C48A),
                                            Color(0x00000000),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                if (_cardShimmer)
                                  const Positioned.fill(
                                    child: ShimmerSweepOverlay(),
                                  ),

                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      // Card Header
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              ShaderMask(
                                                shaderCallback: (b) =>
                                                    const LinearGradient(
                                                      colors: [
                                                        Color(0xFFFDE8B0),
                                                        Color(0xFFE7B24B),
                                                        Color(0xFFFCE3A1),
                                                      ],
                                                    ).createShader(b),
                                                child: const Text(
                                                  'KOVA',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 2.6,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'PRIVATE',
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.52),
                                                  fontSize: 10.5,
                                                  letterSpacing: 1.6,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const ContactlessWaveIcon(
                                            color: Color(0xB8FDE8B0),
                                          ),
                                        ],
                                      ),

                                      // Middle EMV Chip & Locked Vault Badge
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const EmvChipBadge(
                                            width: 38,
                                            height: 27,
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(
                                                alpha: 0.08,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  CupertinoIcons.lock_fill,
                                                  size: 11,
                                                  color: Color(0xFFF7C968),
                                                ),
                                                SizedBox(width: 5),
                                                Text(
                                                  '•••••••• ₫',
                                                  style: TextStyle(
                                                    color: Color(0xD9FFF5DC),
                                                    fontSize: 11.5,
                                                    letterSpacing: 1.0,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),

                                      // Bottom Engraved Name
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'PRIVATE VAULT',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withValues(
                                                          alpha: 0.48,
                                                        ),
                                                    fontSize: 10,
                                                    letterSpacing: 1.4,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  ownerName.toUpperCase(),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Color(0xFFF8F5EC),
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 1.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '•••• 2026',
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.65,
                                              ),
                                              fontSize: 11.5,
                                              letterSpacing: 1.3,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

              // Realistic Soft Breathing Floor Shadow
              const SizedBox(height: 14),
              Transform.scale(
                scaleX: shadowScale,
                child: Container(
                  height: 14,
                  width: 230,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF061E12).withValues(alpha: 0.42),
                        const Color(0x00061E12),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBankingControls(KovaPalette p) {
    final faceIdEnabled = widget.viewModel.settings.faceIdEnabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedBuilder(
          animation: _shakeCtrl,
          builder: (context, child) {
            final dx = math.sin(_shakeCtrl.value * math.pi * 4) *
                (1 - _shakeCtrl.value) *
                8;
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Row(
            children: [
              // Liquid Glass Password Pill (Left)
              Expanded(
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: p.elevDock,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: p.dockBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(
                              alpha: p.isDark ? 0.16 : 0.8,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.lock,
                              size: 16,
                              color: p.muted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _passCtrl,
                                focusNode: _passFocus,
                                obscureText: _obscurePassword,
                                onSubmitted: (_) => _submitPassword(),
                                style: p.textStyle(
                                  size: 14,
                                  weight: FontWeight.w500,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: 'Nhập mật khẩu...',
                                  hintStyle: p.textStyle(
                                    size: 14,
                                    color: p.muted.withValues(alpha: 0.78),
                                  ),
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  _obscurePassword
                                      ? CupertinoIcons.eye
                                      : CupertinoIcons.eye_slash,
                                  size: 17,
                                  color: p.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              if (faceIdEnabled) ...[
                const SizedBox(width: 10),
                // Compact Circular Face ID Button (Right)
                GestureDetector(
                  onTap: _runFaceId,
                  child: Tooltip(
                    message: 'Mở khóa bằng Face ID',
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: p.elevDock,
                      ),
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: p.dockBg,
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: p.isDark ? 0.16 : 0.8,
                                ),
                              ),
                            ),
                            child: Center(
                              child: CustomPaint(
                                size: const Size(24, 24),
                                painter: _FaceIdGlyphPainter(
                                  bracketColor: p.accent,
                                  faceColor: p.accent,
                                  scanProgress: 0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Forest-Emerald Primary Login CTA
        GestureDetector(
          onTap: _submitPassword,
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF16653E), Color(0xFF0F4A2E)],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D0F4A2E),
                  blurRadius: 20,
                  spreadRadius: -4,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Center(
              child: Text(
                _isUnlocking ? 'Đang mở khóa ✓' : 'Đăng nhập',
                style: p.textStyle(
                  size: 14.5,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        Center(
          child: Text(
            _statusText ?? 'Mật khẩu mặc định: 123456 · Hoặc bấm icon Face ID',
            textAlign: TextAlign.center,
            style: p.textStyle(
              size: 12,
              weight: _statusText != null ? FontWeight.w600 : FontWeight.w400,
              color: _statusColor ?? p.muted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDynamicIsland() {
    final expanded =
        _islandPhase == _IslandPhase.scanning ||
        _islandPhase == _IslandPhase.verified;
    return AnimatedContainer(
      duration: Duration(
        milliseconds: _islandPhase == _IslandPhase.exiting ? 440 : 520,
      ),
      curve: expanded ? Curves.easeOutBack : Curves.easeInOutCubic,
      width: expanded ? 162 : 102,
      height: expanded ? 162 : 27,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(expanded ? 42 : 28),
        border: expanded
            ? Border.all(color: Colors.white.withValues(alpha: 0.12))
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: expanded ? 0.65 : 0.24),
            blurRadius: expanded ? 48 : 12,
            spreadRadius: expanded ? -8 : 0,
            offset: Offset(0, expanded ? 22 : 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(expanded ? 42 : 28),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Idle camera lens dot
            AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: expanded ? 0 : 1,
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF111827),
                      border: Border.all(color: const Color(0xFF24324E)),
                    ),
                  ),
                ),
              ),
            ),

            // Emerald halo glow on verified
            AnimatedScale(
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutCubic,
              scale: _islandPhase == _IslandPhase.verified ? 1.15 : 0.6,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 360),
                opacity: _islandPhase == _IslandPhase.verified ? 1 : 0,
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0x5230D158), Color(0x0030D158)],
                    ),
                  ),
                ),
              ),
            ),

            // Layer A: Smooth Apple Face ID Scanning Glyph
            AnimatedScale(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              scale: _islandPhase == _IslandPhase.scanning ? 1.0 : 0.65,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 260),
                opacity: _islandPhase == _IslandPhase.scanning ? 1.0 : 0.0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _faceScanCtrl,
                      builder: (context, _) {
                        return CustomPaint(
                          size: const Size(64, 64),
                          painter: _FaceIdGlyphPainter(
                            bracketColor: const Color(0xFFE2F8E9),
                            faceColor: Colors.white,
                            scanProgress: _faceScanCtrl.value,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Face ID',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Layer B: Apple Green (#30D158) Verified Ring & Checkmark
            AnimatedScale(
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              scale: _islandPhase == _IslandPhase.verified ? 1.0 : 0.62,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 240),
                opacity: _islandPhase == _IslandPhase.verified ? 1.0 : 0.0,
                child: AnimatedBuilder(
                  animation: _checkCtrl,
                  builder: (context, _) {
                    return CustomPaint(
                      size: const Size(74, 74),
                      painter: _VerifiedCheckPainter(progress: _checkCtrl.value),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stardust {
  const _Stardust({
    required this.x,
    required this.y,
    required this.r,
    required this.speed,
    required this.phase,
    required this.isGold,
  });

  final double x;
  final double y;
  final double r;
  final double speed;
  final double phase;
  final bool isGold;
}

class _AuroraStardustPainter extends CustomPainter {
  const _AuroraStardustPainter({
    required this.t,
    required this.isDark,
    required this.particles,
  });

  final double t;
  final bool isDark;
  final List<_Stardust> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final drift = math.sin(t * math.pi * 2);

    // Orb 1: Warm Gold / Mint
    final c1 = Offset(size.width * 0.16 + drift * 28, size.height * 0.24);
    canvas.drawCircle(
      c1,
      155,
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 54)
        ..color = (isDark
                ? const Color(0xFF68C48A)
                : const Color(0xFFF8B844))
            .withValues(alpha: isDark ? 0.28 : 0.28),
    );

    // Orb 2: Forest Emerald / Gold
    final c2 = Offset(size.width * 0.86 - drift * 26, size.height * 0.72);
    canvas.drawCircle(
      c2,
      150,
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 54)
        ..color = (isDark
                ? const Color(0xFFF8B844)
                : const Color(0xFF155C3B))
            .withValues(alpha: isDark ? 0.22 : 0.22),
    );

    // Stardust dots
    for (final p in particles) {
      final yNorm = (p.y - t * p.speed * 4.0) % 1.0;
      final y = (yNorm < 0 ? yNorm + 1.0 : yNorm) * size.height;
      final x =
          (p.x * size.width) + math.sin(t * math.pi * 2 + p.phase) * 8.0;
      final twinkle = 0.35 + 0.55 * (0.5 + 0.5 * math.sin(t * math.pi * 4 + p.phase));
      final color = p.isGold
          ? const Color(0xFFF8B844)
          : (isDark ? const Color(0xFF68C48A) : const Color(0xFF155C3B));
      canvas.drawCircle(
        Offset(x, y),
        p.r,
        Paint()..color = color.withValues(alpha: twinkle * (isDark ? 0.85 : 0.55)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraStardustPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark;
}

class _FaceIdGlyphPainter extends CustomPainter {
  const _FaceIdGlyphPainter({
    required this.bracketColor,
    required this.faceColor,
    required this.scanProgress,
  });

  final Color bracketColor;
  final Color faceColor;
  final double scanProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    canvas.save();
    canvas.scale(s, s);

    final breathe = scanProgress > 0
        ? 1.0 - 0.05 * math.sin(scanProgress * math.pi * 2)
        : 1.0;
    final bp = Paint()
      ..color = bracketColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(32, 32);
    canvas.scale(breathe, breathe);
    canvas.translate(-32, -32);

    // 4 Apple rounded corners
    canvas.drawPath(
      Path()
        ..moveTo(19, 8)
        ..lineTo(13, 8)
        ..quadraticBezierTo(8, 8, 8, 13)
        ..lineTo(8, 19),
      bp,
    );
    canvas.drawPath(
      Path()
        ..moveTo(45, 8)
        ..lineTo(51, 8)
        ..quadraticBezierTo(56, 8, 56, 13)
        ..lineTo(56, 19),
      bp,
    );
    canvas.drawPath(
      Path()
        ..moveTo(19, 56)
        ..lineTo(13, 56)
        ..quadraticBezierTo(8, 56, 8, 51)
        ..lineTo(8, 45),
      bp,
    );
    canvas.drawPath(
      Path()
        ..moveTo(45, 56)
        ..lineTo(51, 56)
        ..quadraticBezierTo(56, 56, 56, 51)
        ..lineTo(56, 45),
      bp,
    );
    canvas.restore();

    // Inner face look-around + natural blink
    final lookX = scanProgress > 0
        ? math.sin(scanProgress * math.pi * 2) * -2.2
        : 0.0;
    final lookY = scanProgress > 0
        ? math.cos(scanProgress * math.pi * 2) * 0.8
        : 0.0;
    final isBlinking = scanProgress > 0.39 && scanProgress < 0.46;
    final eyeH = isBlinking ? 0.8 : 5.0;

    final fp = Paint()
      ..color = faceColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(lookX, lookY);
    canvas.drawLine(Offset(23, 25.5 - eyeH / 2), Offset(23, 25.5 + eyeH / 2), fp);
    canvas.drawLine(Offset(41, 25.5 - eyeH / 2), Offset(41, 25.5 + eyeH / 2), fp);
    canvas.drawPath(
      Path()
        ..moveTo(32, 23)
        ..lineTo(32, 34)
        ..quadraticBezierTo(32, 36.5, 29.5, 36.5)
        ..lineTo(28.5, 36.5),
      fp,
    );
    canvas.drawPath(
      Path()
        ..moveTo(22.5, 41.5)
        ..quadraticBezierTo(32, 48.2, 41.5, 41.5),
      fp,
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FaceIdGlyphPainter oldDelegate) =>
      oldDelegate.scanProgress != scanProgress ||
      oldDelegate.bracketColor != bracketColor;
}

class _VerifiedCheckPainter extends CustomPainter {
  const _VerifiedCheckPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 72.0;
    canvas.save();
    canvas.scale(s, s);

    const green = Color(0xFF30D158);
    final ringT = Curves.easeOutCubic.transform((progress / 0.82).clamp(0.0, 1.0));
    final checkT = Curves.easeOutCubic.transform(
      ((progress - 0.25) / 0.72).clamp(0.0, 1.0),
    );

    if (ringT > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(36, 36), radius: 31),
        -math.pi / 2,
        math.pi * 2 * ringT,
        false,
        Paint()
          ..color = green
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round,
      );
    }

    if (checkT > 0) {
      final fullPath = Path()
        ..moveTo(22, 36.8)
        ..lineTo(31.6, 46.2)
        ..lineTo(50.5, 27.2);
      final metrics = fullPath.computeMetrics().first;
      final sub = metrics.extractPath(0, metrics.length * checkT);
      canvas.drawPath(
        sub,
        Paint()
          ..color = green
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VerifiedCheckPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
