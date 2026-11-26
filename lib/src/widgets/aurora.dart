import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Latar aurora bergerak pelan dengan tiga sumber cahaya.
///
/// Sengaja memakai radial gradient, bukan blur, supaya tetap murah di GPU.
/// Saat Reduce Motion aktif atau [animate] false, posisi dibekukan.
class AuroraBackdrop extends StatefulWidget {
  const AuroraBackdrop({super.key, this.animate = true});

  /// Dimatikan oleh pengujian agar `pumpAndSettle` tidak menunggu animasi
  /// yang berulang tanpa henti.
  static bool animationsEnabled = true;

  final bool animate;

  @override
  State<AuroraBackdrop> createState() => _AuroraBackdropState();
}

class _AuroraBackdropState extends State<AuroraBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  );

  bool get _shouldAnimate =>
      widget.animate && AuroraBackdrop.animationsEnabled;

  @override
  void initState() {
    super.initState();
    if (_shouldAnimate) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant AuroraBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!_shouldAnimate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _AuroraPainter(_controller.value),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.t);

  final double t;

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
        stops: const [0, 1],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = SonoraColors.background);

    final angle = t * 2 * math.pi;
    final w = size.width;
    final h = size.height;

    _blob(
      canvas,
      Offset(
        w * (0.18 + 0.10 * math.sin(angle)),
        h * (0.02 + 0.05 * math.cos(angle)),
      ),
      w * 0.95,
      SonoraColors.primary,
      .34,
    );
    _blob(
      canvas,
      Offset(
        w * (0.92 + 0.06 * math.cos(angle * 1.3)),
        h * (0.22 + 0.06 * math.sin(angle * .8)),
      ),
      w * 0.75,
      SonoraColors.accent,
      .2,
    );
    _blob(
      canvas,
      Offset(
        w * (0.45 + 0.22 * math.sin(angle * .7)),
        h * (0.62 + 0.12 * math.cos(angle * .9)),
      ),
      w * 0.9,
      const Color(0xFFFF6FB5),
      .11,
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) => oldDelegate.t != t;
}

/// Teks dengan gradasi warna aksen.
class GradientText extends StatelessWidget {
  const GradientText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
    this.maxLines,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, SonoraColors.primary, SonoraColors.accent],
        stops: [0, .55, 1],
      ).createShader(bounds),
      child: Text(
        text,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: style.copyWith(color: Colors.white),
      ),
    );
  }
}

/// Tombol utama dengan isian gradasi dan bayangan halus.
class GradientActionButton extends StatelessWidget {
  const GradientActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : .5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [SonoraColors.primary, SonoraColors.accent],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: SonoraColors.primary.withValues(alpha: .28),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: const Color(0xFF171024)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: const Color(0xFF171024),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol ikon dengan latar kaca tipis.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: SonoraColors.surface.withValues(alpha: .8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: SonoraColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 54,
            height: 54,
            child: Icon(icon, size: 22, color: SonoraColors.text),
          ),
        ),
      ),
    );
  }
}

/// Panel dengan bingkai gradasi tipis, dipakai untuk empty state dan kartu.
class GradientBorderPanel extends StatelessWidget {
  const GradientBorderPanel({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(1.4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            SonoraColors.primary.withValues(alpha: .85),
            SonoraColors.accent.withValues(alpha: .45),
            SonoraColors.border,
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: SonoraColors.surface,
          borderRadius: BorderRadius.circular(radius - 1),
        ),
        child: child,
      ),
    );
  }
}
