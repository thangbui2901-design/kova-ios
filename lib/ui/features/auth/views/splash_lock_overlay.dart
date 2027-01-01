import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/biometric_auth_service.dart';
import '../../../../data/services/kova_native_service.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_brand_logo.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

/// Bespoke Frameless User-Logo Splash -> Silky Diagonal Top-Left Logo Glide
/// + Editorial Greeting + Floating 3D Brushed Emerald & Gold Kova Metal Card
/// + Banking Password & Native iOS Face ID (NO fake Dynamic Island).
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
  late final AnimationController _dockCtrl;
  late final AnimationController _ambientCtrl;
  late final AnimationController _shakeCtrl;

  final TextEditingController _passCtrl = TextEditingController();
  final FocusNode _passFocus = FocusNode();
  final ScrollController _loginScrollCtrl = ScrollController();

  bool _isLoginPhase = false;
  bool _isUnlocking = false;
  bool _isAuthenticating = false;
  bool _obscurePassword = true;
  bool _cardShimmer = false;
  String? _statusText;
  Color? _statusColor;

  Offset? _cardPointer;
  StreamSubscription<DeviceTiltReading>? _tiltSub;
  Timer? _startTimer;
  Timer? _phaseTimer;
  Timer? _unlockTimer;
  late final List<_Stardust> _particles;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(42);
    _particles = List.generate(
      30,
      (_) => _Stardust(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        r: 1.0 + rng.nextDouble() * 1.9,
        speed: 0.014 + rng.nextDouble() * 0.026,
        phase: rng.nextDouble() * math.pi * 2,
        isGold: rng.nextBool(),
      ),
    );

    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1180),
    );
    _dockCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startSplashSequence();
    });

    if (widget.viewModel.nativeService.isNativeIos) {
      unawaited(widget.viewModel.nativeService.startTiltUpdates());
      _tiltSub = widget.viewModel.nativeService.tiltStream.listen((reading) {
        if (!mounted || !_isLoginPhase) return;
        setState(() {
          _cardPointer = Offset(
            (0.5 + reading.dx * 0.44).clamp(0.04, 0.96),
            (0.5 + reading.dy * 0.44).clamp(0.04, 0.96),
          );
        });
      });
    }
  }

  @override
  void didUpdateWidget(covariant SplashLockOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.replayToken != widget.replayToken) {
      _startSplashSequence();
    }
  }

  void _clearTimers() {
    _startTimer?.cancel();
    _phaseTimer?.cancel();
    _unlockTimer?.cancel();
  }

  void _startSplashSequence() {
    _clearTimers();
    _passCtrl.clear();
    _logoCtrl.reset();
    _dockCtrl.reset();
    setState(() {
      _isLoginPhase = false;
      _isUnlocking = false;
      _isAuthenticating = false;
      _obscurePassword = true;
      _statusText = null;
      _statusColor = null;
    });

    // Brief 80ms post-frame settle so iOS cold-start never clips opening frames
    _startTimer = Timer(const Duration(milliseconds: 80), () {
      if (!mounted) return;
      _logoCtrl.forward();
    });

    // Hold full bloomed logo + KOVA wordmark cleanly before gliding to top-left
    _phaseTimer = Timer(const Duration(milliseconds: 1550), () {
      if (!mounted) return;
      setState(() => _isLoginPhase = true);
      _dockCtrl.forward();
    });
  }

  Future<void> _triggerNativeFaceId() async {
    if (_isUnlocking || _isAuthenticating) return;
    HapticFeedback.lightImpact();
    final p = KovaThemeScope.of(context);
    setState(() {
      _isAuthenticating = true;
      _statusText = null;
      _statusColor = null;
    });

    final outcome = await widget.viewModel.authenticateWithFaceId();
    if (!mounted) return;

    if (outcome == BiometricAuthStatus.cancelledOrFailed) {
      final bioLabel = widget.viewModel.biometricLabel;
      setState(() {
        _isAuthenticating = false;
        _statusText =
            'Xác thực $bioLabel chưa hoàn tất · Hãy thử lại hoặc nhập mật khẩu';
        _statusColor = p.neg;
      });
      return;
    }

    HapticFeedback.mediumImpact();
    _completeUnlock();
  }

  Future<void> _submitPassword() async {
    if (_isUnlocking || _isAuthenticating) return;
    final p = KovaThemeScope.of(context);
    final candidate = _passCtrl.text.trim();
    final ok = await widget.viewModel.verifyPassword(candidate);
    if (!mounted) return;

    if (ok) {
      HapticFeedback.mediumImpact();
      setState(() {
        _statusText = 'Đăng nhập thành công';
        _statusColor = p.pos;
      });
      _unlockTimer = Timer(const Duration(milliseconds: 140), _completeUnlock);
    } else {
      HapticFeedback.vibrate();
      _shakeCtrl
        ..reset()
        ..forward();
      setState(() {
        _statusText = 'Mật khẩu chưa đúng · Vui lòng thử lại';
        _statusColor = p.neg;
      });
      _passFocus.requestFocus();
    }
  }

  void _completeUnlock() {
    if (_isUnlocking || !mounted) return;
    setState(() => _isUnlocking = true);
    _unlockTimer = Timer(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      widget.onUnlocked();
    });
  }

  @override
  void dispose() {
    _tiltSub?.cancel();
    if (widget.viewModel.nativeService.isNativeIos) {
      unawaited(widget.viewModel.nativeService.stopTiltUpdates());
    }
    _clearTimers();
    _logoCtrl.dispose();
    _dockCtrl.dispose();
    _ambientCtrl.dispose();
    _shakeCtrl.dispose();
    _passCtrl.dispose();
    _passFocus.dispose();
    _loginScrollCtrl.dispose();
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
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutQuart,
      scale: _isUnlocking ? 1.05 : 1.0,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutQuart,
        opacity: _isUnlocking ? 0.0 : 1.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final isCompact = height < 700 || width < 380;
            final safeTop = MediaQuery.paddingOf(context).top;
            final safeBottom = MediaQuery.paddingOf(context).bottom;
            final kbInset = MediaQuery.viewInsetsOf(context).bottom;
            final kbOpen = kbInset > 40;
            final hideCardForKeyboard = kbOpen && (height - kbInset < 560);

            const logoCanvasSize = 156.0;
            final startLeft = (width - logoCanvasSize) / 2;
            final startTop = (height - logoCanvasSize) / 2 - 20;
            // Dock top-left aligned cleanly below iOS status bar
            const dockedScale = 0.42;
            final scaledVisualSize = logoCanvasSize * dockedScale;
            final endLeft = 22.0 - (logoCanvasSize - scaledVisualSize) / 2;
            final endTop =
                safeTop + 10.0 - (logoCanvasSize - scaledVisualSize) / 2;

            return AnimatedBuilder(
              animation: Listenable.merge([_logoCtrl, _dockCtrl]),
              builder: (context, _) {
                final dockT = Curves.easeOutQuart.transform(_dockCtrl.value);
                final curLeft = lerpDouble(startLeft, endLeft, dockT)!;
                final curTop = lerpDouble(startTop, endTop, dockT)!;
                final curScale = lerpDouble(1.0, dockedScale, dockT)!;

                // Bloom entrance during Splash
                final bloomT = Curves.easeOutCubic.transform(
                  (_logoCtrl.value / 0.55).clamp(0.0, 1.0),
                );
                final splashBloomScale = lerpDouble(0.76, 1.0, bloomT)!;

                // KOVA wordmark wide-to-tight convergence matching demo
                final wordInT = Curves.easeOutQuart.transform(
                  ((_logoCtrl.value - 0.24) / 0.58).clamp(0.0, 1.0),
                );
                final wordOutT = (1.0 - (dockT / 0.36)).clamp(0.0, 1.0);
                final wordOpacity = wordInT * wordOutT;
                final wordSpacing = lerpDouble(11.0, 4.2, wordInT)!;
                final wordDy = lerpDouble(10.0, 0.0, wordInT)! - dockT * 12.0;

                // Staggered Login content reveal
                final greetT = Curves.easeOutQuart.transform(
                  ((dockT - 0.14) / 0.62).clamp(0.0, 1.0),
                );
                final cardT = Curves.easeOutQuart.transform(
                  ((dockT - 0.24) / 0.68).clamp(0.0, 1.0),
                );
                final ctrlT = Curves.easeOutQuart.transform(
                  ((dockT - 0.34) / 0.66).clamp(0.0, 1.0),
                );

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Solid warm splash -> soft translucent glass on Login
                    ColoredBox(
                      color: Color.lerp(p.splashBg, p.splashGlassBg, dockT)!,
                    ),
                    if (dockT > 0.05)
                      Opacity(
                        opacity: dockT,
                        child: ClipRect(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(
                              sigmaX: isCompact ? 14 : 22,
                              sigmaY: isCompact ? 14 : 22,
                            ),
                            child: ColoredBox(color: p.splashGlassBg),
                          ),
                        ),
                      ),

                    // Volumetric Botanical Aurora + 60fps Stardust Canvas
                    IgnorePointer(
                      child: RepaintBoundary(
                        child: Opacity(
                          opacity: lerpDouble(1.0, 0.36, dockT)!,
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
                    ),

                    // Phase 2 Login Content (Editorial Date + Greeting + 3D Metal Card + Banking Controls)
                    if (_isLoginPhase)
                      GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () => FocusScope.of(context).unfocus(),
                        child: Padding(
                          padding: EdgeInsets.only(bottom: kbInset),
                          child: SafeArea(
                            bottom: !kbOpen,
                            child: SingleChildScrollView(
                              controller: _loginScrollCtrl,
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              physics: const ClampingScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: math.max(
                                    0.0,
                                    height -
                                        safeTop -
                                        (kbOpen ? 0.0 : safeBottom) -
                                        kbInset,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                  ),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          // Top-right editorial date aligned cleanly with docked top-left logo
                                          Opacity(
                                            opacity: greetT,
                                            child: SizedBox(
                                              height: kbOpen ? 54 : 68,
                                              child: Align(
                                                alignment:
                                                    Alignment.centerRight,
                                                child: Padding(
                                                  padding: EdgeInsets.only(
                                                    top: kbOpen ? 4 : 10,
                                                  ),
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.end,
                                                    children: [
                                                      Text(
                                                        weekday,
                                                        style: p.textStyle(
                                                          size: 11,
                                                          weight:
                                                              FontWeight.w600,
                                                          color: p.muted
                                                              .withValues(
                                                                alpha: 0.72,
                                                              ),
                                                          letterSpacing: 1.8,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 1),
                                                      Text(
                                                        dayMonth,
                                                        style: p.textStyle(
                                                          size: 16,
                                                          weight:
                                                              FontWeight.w700,
                                                          tabular: true,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),

                                          SizedBox(height: kbOpen ? 4 : 10),

                                          // Editorial Personal Greeting tightly paired beneath top-left logo
                                          Opacity(
                                            opacity: greetT,
                                            child: Transform.translate(
                                              offset: Offset(
                                                0,
                                                (1 - greetT) * 14,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    greeting,
                                                    style: p.textStyle(
                                                      size: kbOpen ? 13.5 : 16,
                                                      weight: FontWeight.w500,
                                                      color: p.muted,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    ownerName,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: p.textStyle(
                                                      size: kbOpen
                                                          ? 21
                                                          : (isCompact
                                                                ? 24
                                                                : 29),
                                                      weight: FontWeight.w700,
                                                      height: 1.15,
                                                      letterSpacing: -0.5,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),

                                      // Floating 3D Brushed Emerald & Gold Kova Metal Card
                                      // Smoothly collapses when keyboard opens so password field is NEVER covered!
                                      AnimatedSize(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        curve: Curves.easeOutQuart,
                                        alignment: Alignment.topCenter,
                                        child: hideCardForKeyboard
                                            ? const SizedBox.shrink()
                                            : Opacity(
                                                opacity: cardT,
                                                child: Transform.translate(
                                                  offset: Offset(
                                                    0,
                                                    (1 - cardT) * 24,
                                                  ),
                                                  child: Transform.scale(
                                                    scale: 0.94 + 0.06 * cardT,
                                                    child: Padding(
                                                      padding:
                                                          EdgeInsets.symmetric(
                                                            vertical: isCompact
                                                                ? 10
                                                                : 18,
                                                          ),
                                                      child:
                                                          _buildFloatingMetalCard(
                                                            ownerName,
                                                            math.max(
                                                              240.0,
                                                              width - 48.0,
                                                            ),
                                                            cardHeight:
                                                                isCompact
                                                                ? 168
                                                                : 192,
                                                            year: now.year,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                      ),

                                      // Banking Controls (always visible right above the iOS keyboard)
                                      Opacity(
                                        opacity: ctrlT,
                                        child: Transform.translate(
                                          offset: Offset(0, (1 - ctrlT) * 18),
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                              bottom: kbOpen
                                                  ? 10
                                                  : (isCompact ? 14 : 24),
                                            ),
                                            child: _buildBankingControls(p),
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
                      ),

                    // Frameless Floating User Logo gliding continuously Center -> Top-Left (ZERO clipping!)
                    Positioned(
                      left: curLeft,
                      top: curTop,
                      child: IgnorePointer(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Opacity(
                              opacity: bloomT,
                              child: Transform.scale(
                                scale: curScale * splashBloomScale,
                                child: KovaBrandLogo(
                                  isDark: p.isDark,
                                  size: logoCanvasSize,
                                  progress: _logoCtrl.value,
                                ),
                              ),
                            ),
                            if (dockT < 0.45)
                              Transform.translate(
                                offset: Offset(0, wordDy),
                                child: Opacity(
                                  opacity: wordOpacity,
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
                                        letterSpacing: wordSpacing,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildFloatingMetalCard(
    String ownerName,
    double cardWidth, {
    double cardHeight = 192,
    int year = 2027,
  }) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ambientCtrl,
        builder: (context, _) {
          final wave = math.sin(_ambientCtrl.value * math.pi * 2);
          final isHovering = _cardPointer != null;
          final rotX = isHovering
              ? (0.5 - _cardPointer!.dy) * 0.26
              : (4 + wave * 2) * math.pi / 180;
          final rotY = isHovering
              ? (_cardPointer!.dx - 0.5) * 0.32
              : (-1 + wave * 6.0) * math.pi / 180;
          final floatY = isHovering ? -4.0 : -4.0 + wave * 3.8;
          final shadowScale = isHovering ? 0.88 : 0.88 - wave * 0.06;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MouseRegion(
                onHover: (e) {
                  setState(() {
                    _cardPointer = Offset(
                      (e.localPosition.dx / cardWidth).clamp(0.0, 1.0),
                      (e.localPosition.dy / cardHeight).clamp(0.0, 1.0),
                    );
                  });
                },
                onExit: (_) => setState(() => _cardPointer = null),
                child: GestureDetector(
                  onPanUpdate: (d) {
                    setState(() {
                      _cardPointer = Offset(
                        (d.localPosition.dx / cardWidth).clamp(0.0, 1.0),
                        (d.localPosition.dy / cardHeight).clamp(0.0, 1.0),
                      );
                    });
                  },
                  onPanEnd: (_) => setState(() => _cardPointer = null),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _cardShimmer = true);
                    Timer(const Duration(milliseconds: 780), () {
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
                      height: cardHeight,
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
                          color: const Color(0x47F8C662),
                          width: 0.9,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x9E05180E),
                            blurRadius: 40,
                            spreadRadius: -14,
                            offset: Offset(0, 22),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Stack(
                          children: [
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
                                              color: Colors.white.withValues(
                                                alpha: 0.52,
                                              ),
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
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const EmvChipBadge(width: 38, height: 27),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.08,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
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
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'PRIVATE VAULT',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white.withValues(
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
                                              overflow: TextOverflow.ellipsis,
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
                                        '•••• $year',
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
                        const Color(0xFF061E12).withValues(alpha: 0.4),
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
            final dx =
                math.sin(_shakeCtrl.value * math.pi * 4) *
                (1 - _shakeCtrl.value) *
                8;
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Row(
            children: [
              // Borderless Glass Password Pill (Left)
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
                        color: p.dockBg,
                        child: Row(
                          children: [
                            Icon(CupertinoIcons.lock, size: 16, color: p.muted),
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
                // Compact Borderless Circular Face ID / Touch ID Button (auto-adapts for iOS 15 Home-button iPhones!)
                GestureDetector(
                  onTap: _triggerNativeFaceId,
                  child: Tooltip(
                    message: 'Mở khóa bằng ${widget.viewModel.biometricLabel}',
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
                          child: ColoredBox(
                            color: p.dockBg,
                            child: Center(
                              child: CustomPaint(
                                size: const Size(23, 23),
                                painter: widget.viewModel.isTouchIdDevice
                                    ? _TouchIdButtonIconPainter(color: p.accent)
                                    : _FaceIdButtonIconPainter(color: p.accent),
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
                _isUnlocking ? 'Đang mở khóa...' : 'Đăng nhập',
                style: p.textStyle(
                  size: 14.5,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),

        if (_statusText != null) ...[
          const SizedBox(height: 10),
          Center(
            child: Text(
              _statusText!,
              textAlign: TextAlign.center,
              style: p.textStyle(
                size: 12,
                weight: FontWeight.w600,
                color: _statusColor ?? p.muted,
              ),
            ),
          ),
        ],
      ],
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

    // Hardware-cheap RadialGradient aurora orbs (replaces heavy MaskFilter.blur(54)!)
    final c1 = Offset(size.width * 0.16 + drift * 28, size.height * 0.24);
    final col1 = isDark ? const Color(0xFF68C48A) : const Color(0xFFF8B844);
    canvas.drawCircle(
      c1,
      215,
      Paint()
        ..shader = RadialGradient(
          colors: [
            col1.withValues(alpha: 0.28),
            col1.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: c1, radius: 215)),
    );

    final c2 = Offset(size.width * 0.86 - drift * 26, size.height * 0.72);
    final col2 = isDark ? const Color(0xFFF8B844) : const Color(0xFF155C3B);
    canvas.drawCircle(
      c2,
      210,
      Paint()
        ..shader = RadialGradient(
          colors: [
            col2.withValues(alpha: 0.22),
            col2.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: c2, radius: 210)),
    );

    for (final p in particles) {
      final yNorm = (p.y - t * p.speed * 4.0) % 1.0;
      final y = (yNorm < 0 ? yNorm + 1.0 : yNorm) * size.height;
      final x = (p.x * size.width) + math.sin(t * math.pi * 2 + p.phase) * 8.0;
      final twinkle =
          0.35 + 0.55 * (0.5 + 0.5 * math.sin(t * math.pi * 4 + p.phase));
      final color = p.isGold
          ? const Color(0xFFF8B844)
          : (isDark ? const Color(0xFF68C48A) : const Color(0xFF155C3B));
      canvas.drawCircle(
        Offset(x, y),
        p.r,
        Paint()..color = color.withValues(alpha: twinkle * (isDark ? 0.82 : 0.5)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraStardustPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark;
}

class _FaceIdButtonIconPainter extends CustomPainter {
  const _FaceIdButtonIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 4 subtle corners
    canvas.drawPath(
      Path()
        ..moveTo(7, 3)
        ..lineTo(5, 3)
        ..quadraticBezierTo(3, 3, 3, 5)
        ..lineTo(3, 7),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(17, 3)
        ..lineTo(19, 3)
        ..quadraticBezierTo(21, 3, 21, 5)
        ..lineTo(21, 7),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(7, 21)
        ..lineTo(5, 21)
        ..quadraticBezierTo(3, 21, 3, 19)
        ..lineTo(3, 17),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(17, 21)
        ..lineTo(19, 21)
        ..quadraticBezierTo(21, 21, 21, 19)
        ..lineTo(21, 17),
      p,
    );
    // Minimal face glyph
    canvas.drawLine(const Offset(9, 9), const Offset(9, 10.6), p);
    canvas.drawLine(const Offset(15, 9), const Offset(15, 10.6), p);
    canvas.drawPath(
      Path()
        ..moveTo(12, 9)
        ..lineTo(12, 12.6)
        ..lineTo(11, 12.6),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(9, 15.2)
        ..quadraticBezierTo(12, 17.5, 15, 15.2),
      p,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FaceIdButtonIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Crisp Apple Touch ID concentric fingerprint arcs vector for iOS 15 Home-button iPhones.
class _TouchIdButtonIconPainter extends CustomPainter {
  const _TouchIdButtonIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round;

    // Outer arc
    canvas.drawArc(
      const Rect.fromLTRB(3.5, 2.5, 20.5, 21.5),
      -math.pi * 0.88,
      math.pi * 0.76,
      false,
      p,
    );
    // Mid-outer left/right ridges
    canvas.drawArc(
      const Rect.fromLTRB(6.0, 5.2, 18.0, 20.5),
      -math.pi * 0.92,
      math.pi * 1.38,
      false,
      p,
    );
    // Inner ridge
    canvas.drawArc(
      const Rect.fromLTRB(8.6, 8.0, 15.4, 19.2),
      -math.pi * 0.82,
      math.pi * 1.15,
      false,
      p,
    );
    // Core line
    canvas.drawPath(
      Path()
        ..moveTo(12, 11.2)
        ..quadraticBezierTo(12.2, 15.2, 10.6, 19.8),
      p,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TouchIdButtonIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
