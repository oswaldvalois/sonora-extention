import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/aurora.dart';

/// Menampilkan intro logo sekali saat aplikasi dibuka.
///
/// Pengujian mematikan [enabled] agar langsung masuk ke layar utama.
class IntroGate extends StatefulWidget {
  const IntroGate({
    super.key,
    required this.child,
    this.reduceMotion = false,
  });

  static bool enabled = true;

  final Widget child;
  final bool reduceMotion;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {
  static const _introOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFFF7F1FF),
    systemNavigationBarIconBrightness: Brightness.dark,
  );
  static const _appOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF0B0C14),
    systemNavigationBarIconBrightness: Brightness.light,
  );

  late bool _showIntro = IntroGate.enabled;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _showIntro ? _introOverlay : _appOverlay,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        child: _showIntro
            ? IntroScreen(
                key: const ValueKey('intro'),
                reduceMotion: widget.reduceMotion,
                onFinished: () {
                  if (mounted) setState(() => _showIntro = false);
                },
              )
            : KeyedSubtree(
                key: const ValueKey('app'),
                child: widget.child,
              ),
      ),
    );
  }
}

class IntroScreen extends StatefulWidget {
  const IntroScreen({
    super.key,
    required this.onFinished,
    this.reduceMotion = false,
  });

  final VoidCallback onFinished;
  final bool reduceMotion;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _wordOpacity;
  late final Animation<Offset> _wordSlide;
  late final Animation<double> _screenOpacity;

  bool get _animate =>
      !widget.reduceMotion && AuroraBackdrop.animationsEnabled;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _animate
          ? const Duration(milliseconds: 2700)
          : const Duration(milliseconds: 900),
    );
    _logoScale = Tween<double>(begin: .55, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, .45, curve: Curves.elasticOut),
      ),
    );
    _logoOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, .22, curve: Curves.easeOut),
      ),
    );
    _wordOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(.28, .55, curve: Curves.easeOut),
      ),
    );
    _wordSlide = Tween<Offset>(
      begin: const Offset(0, .35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(.28, .6, curve: Curves.easeOutCubic),
      ),
    );
    _screenOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(.86, 1, curve: Curves.easeIn),
      ),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onFinished();
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _skip() {
    if (_controller.isCompleted) return;
    _controller.animateTo(
      1,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF7F1FF),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final pulse = _animate
                ? .28 + .12 * math.sin(t * math.pi * 3)
                : .28;
            return Opacity(
              opacity: _screenOpacity.value.clamp(0, 1),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _IntroBackgroundPainter(
                        t,
                        animate: _animate,
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Opacity(
                            opacity: _logoOpacity.value.clamp(0, 1),
                            child: Transform.scale(
                              scale: _logoScale.value,
                              child: Container(
                                width: 136,
                                height: 136,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(32),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF8B5CF6,
                                      ).withValues(alpha: pulse),
                                      blurRadius: 64,
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(32),
                                  child: Image.asset(
                                    'assets/images/sonora-icon.png',
                                    fit: BoxFit.cover,
                                    filterQuality: FilterQuality.medium,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 30),
                          SlideTransition(
                            position: _wordSlide,
                            child: Opacity(
                              opacity: _wordOpacity.value.clamp(0, 1),
                              child: Column(
                                children: [
                                  Text(
                                    'SONORA',
                                    style: Theme.of(context)
                                        .textTheme
                                        .displaySmall
                                        ?.copyWith(
                                          color: const Color(0xFF3B1E6E),
                                          fontSize: 34,
                                          letterSpacing: 9,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'YOUR MUSIC, YOUR SPACE',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: const Color(
                                            0xFF6B54B9,
                                          ).withValues(alpha: .85),
                                          letterSpacing: 3.4,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 10,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 22),
                        child: Opacity(
                          opacity: (_wordOpacity.value * .7).clamp(0, 1),
                          child: Text(
                            'TAP TO SKIP',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: const Color(0xFF8B7BB8),
                                  letterSpacing: 2.2,
                                  fontSize: 9,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Latar gradasi ungu–putih dengan tiga sumber cahaya yang bergerak.
class _IntroBackgroundPainter extends CustomPainter {
  _IntroBackgroundPainter(this.t, {required this.animate});

  final double t;
  final bool animate;

  void _blob(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double alpha,
  ) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFF1E6FF),
            Color(0xFFD9C2FF),
          ],
          stops: [0, .5, 1],
        ).createShader(rect),
    );

    final angle = animate ? t * math.pi * 2 : 1.2;
    final w = size.width;
    final h = size.height;

    _blob(
      canvas,
      Offset(
        w * (.18 + .10 * math.sin(angle)),
        h * (.18 + .06 * math.cos(angle)),
      ),
      w * .85,
      const Color(0xFF8B5CF6),
      .3,
    );
    _blob(
      canvas,
      Offset(
        w * (.86 + .08 * math.cos(angle * 1.2)),
        h * (.32 + .08 * math.sin(angle * .9)),
      ),
      w * .8,
      const Color(0xFFFFFFFF),
      .75,
    );
    _blob(
      canvas,
      Offset(
        w * (.5 + .2 * math.sin(angle * .7)),
        h * (.88 + .08 * math.cos(angle * .8)),
      ),
      w * .9,
      const Color(0xFFC4B5FD),
      .45,
    );

    // Kilau diagonal tipis agar latar terasa hidup tanpa mengganggu logo.
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: .0),
          Colors.white.withValues(alpha: .35),
          Colors.white.withValues(alpha: .0),
        ],
        stops: const [.35, .5, .65],
      ).createShader(
        Rect.fromLTWH(
          -w + (animate ? t * w * 2.4 : w * .4),
          0,
          w * 2,
          h,
        ),
      );
    canvas.drawRect(rect, sheen);
  }

  @override
  bool shouldRepaint(covariant _IntroBackgroundPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.animate != animate;
}
