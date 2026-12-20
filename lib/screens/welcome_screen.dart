import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ambientCtrl;
  late final AnimationController _shimmerCtrl;
  late final AnimationController _enterCtrl;

  late final Animation<double> _navFade;
  late final Animation<double> _line1Fade;
  late final Animation<Offset> _line1Slide;
  late final Animation<double> _line2Fade;
  late final Animation<Offset> _line2Slide;
  late final Animation<double> _subFade;
  late final Animation<Offset> _subSlide;
  late final Animation<double> _ctaScale;
  late final Animation<double> _ctaFade;
  late final Animation<double> _stripFade;

  bool _ctaHovered = false;
  Offset _pointerNorm = const Offset(0.5, 0.45);
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(42);
    _particles = List.generate(
      26,
      (_) => _Particle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 1.2 + rng.nextDouble() * 2.4,
        speed: 0.04 + rng.nextDouble() * 0.08,
        drift: (rng.nextDouble() - 0.5) * 0.05,
        opacity: 0.14 + rng.nextDouble() * 0.30,
      ),
    );

    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();

    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..forward();

    _navFade = _interval(0.0, 0.30);
    _line1Fade = _interval(0.10, 0.45);
    _line1Slide = _slideFrom(const Offset(0, 0.35), 0.10, 0.48);
    _line2Fade = _interval(0.22, 0.58);
    _line2Slide = _slideFrom(const Offset(0, 0.35), 0.22, 0.62);
    _subFade = _interval(0.38, 0.72);
    _subSlide = _slideFrom(const Offset(0, 0.25), 0.38, 0.72);
    _ctaFade = _interval(0.48, 0.80);
    _ctaScale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _enterCtrl,
        curve: const Interval(0.48, 0.88, curve: Curves.easeOutBack),
      ),
    );
    _stripFade = _interval(0.60, 1.0);
  }

  Animation<double> _interval(double begin, double end) => CurvedAnimation(
        parent: _enterCtrl,
        curve: Interval(begin, end, curve: Curves.easeOutCubic),
      );

  Animation<Offset> _slideFrom(Offset offset, double begin, double end) =>
      Tween<Offset>(begin: offset, end: Offset.zero).animate(
        CurvedAnimation(
          parent: _enterCtrl,
          curve: Interval(begin, end, curve: Curves.easeOutCubic),
        ),
      );

  @override
  void dispose() {
    _ambientCtrl.dispose();
    _shimmerCtrl.dispose();
    _enterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: c.bg,
      body: MouseRegion(
        onHover: (event) {
          final size = MediaQuery.sizeOf(context);
          if (size.width > 0 && size.height > 0) {
            setState(() {
              _pointerNorm = Offset(
                (event.position.dx / size.width).clamp(0.0, 1.0),
                (event.position.dy / size.height).clamp(0.0, 1.0),
              );
            });
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Flowing dual-wave aurora + drifting luminous particles + cursor spotlight
            AnimatedBuilder(
              animation: _ambientCtrl,
              builder: (_, _) => CustomPaint(
                painter: _AnimatedAuroraPainter(
                  progress: _ambientCtrl.value,
                  primary: c.primary,
                  secondary: c.primaryStart,
                  isDark: c.isDark,
                  particles: _particles,
                  pointerNorm: _pointerNorm,
                ),
              ),
            ),
          // Single-viewport editorial layout (zero scroll)
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 760;
                final hPad = wide ? 52.0 : 24.0;
                final headlineSize = wide
                    ? (constraints.maxHeight < 680 ? 64.0 : 86.0)
                    : (constraints.maxWidth < 400 ? 46.0 : 56.0);

                return Column(
                  children: [
                    // Minimal hairline top bar
                    FadeTransition(
                      opacity: _navFade,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: hPad,
                          vertical: 20,
                        ),
                        child: Row(
                          children: [
                            // Subtle pulsing live indicator beside wordmark
                            AnimatedBuilder(
                              animation: _shimmerCtrl,
                              builder: (_, _) {
                                final pulse = 0.55 +
                                    0.45 *
                                        math.sin(
                                          _shimmerCtrl.value * 2 * math.pi,
                                        );
                                return Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: c.primary.withValues(alpha: pulse),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: c.primary
                                            .withValues(alpha: pulse * 0.65),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'DOCUMIND AI',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.6,
                                color: c.text,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: c.isDark
                                  ? 'Switch to Light Mode'
                                  : 'Switch to Dark Mode',
                              onPressed: () {
                                ref.read(themeModeProvider.notifier).setMode(
                                      c.isDark
                                          ? ThemeMode.light
                                          : ThemeMode.dark,
                                    );
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: c.card,
                                side: BorderSide(color: c.border),
                              ),
                              icon: Icon(
                                c.isDark
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_rounded,
                                size: 19,
                                color: c.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => context.go('/auth?mode=login'),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                child: Text(
                                  'Sign in',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: c.text,
                                    decoration: TextDecoration.underline,
                                    decorationColor: c.muted,
                                    decorationThickness: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Divider(height: 1, color: c.border.withValues(alpha: 0.6)),
                    // Oversized centered animated typography hero
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: hPad),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 920),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FadeTransition(
                                  opacity: _line1Fade,
                                  child: SlideTransition(
                                    position: _line1Slide,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Read less.',
                                        style: t.displaySmall?.copyWith(
                                          fontSize: headlineSize,
                                          fontWeight: FontWeight.w800,
                                          height: 0.98,
                                          letterSpacing: -2.8,
                                          color: c.text,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Animated gradient shimmer sweeping across "Know more."
                                FadeTransition(
                                  opacity: _line2Fade,
                                  child: SlideTransition(
                                    position: _line2Slide,
                                    child: AnimatedBuilder(
                                      animation: _shimmerCtrl,
                                      builder: (_, child) {
                                        final p = _shimmerCtrl.value;
                                        return ShaderMask(
                                          blendMode: BlendMode.srcIn,
                                          shaderCallback: (bounds) {
                                            return LinearGradient(
                                              begin: Alignment(
                                                -1.6 + p * 3.2,
                                                -0.2,
                                              ),
                                              end: Alignment(
                                                -0.4 + p * 3.2,
                                                0.2,
                                              ),
                                              colors: [
                                                c.primary,
                                                c.primaryStart,
                                                c.isDark
                                                    ? Colors.white
                                                    : c.primaryEnd,
                                                c.primaryStart,
                                                c.primary,
                                              ],
                                            ).createShader(bounds);
                                          },
                                          child: child,
                                        );
                                      },
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          'Know more.',
                                          style: t.displaySmall?.copyWith(
                                            fontSize: headlineSize,
                                            fontWeight: FontWeight.w800,
                                            height: 1.03,
                                            letterSpacing: -2.8,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                FadeTransition(
                                  opacity: _subFade,
                                  child: SlideTransition(
                                    position: _subSlide,
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 510),
                                      child: Text(
                                        'Turn PDFs, docs, slides, and spreadsheets into sharp answers, cited insights, and instant study material.',
                                        style: t.bodyLarge?.copyWith(
                                          fontSize: wide ? 17 : 15,
                                          height: 1.52,
                                          color: c.muted,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 38),
                                // Magnetic animated CTA pill with hover scale & arrow glide
                                FadeTransition(
                                  opacity: _ctaFade,
                                  child: ScaleTransition(
                                    scale: _ctaScale,
                                    child: MouseRegion(
                                      onEnter: (_) =>
                                          setState(() => _ctaHovered = true),
                                      onExit: (_) =>
                                          setState(() => _ctaHovered = false),
                                      child: AnimatedScale(
                                        scale: _ctaHovered ? 1.045 : 1.0,
                                        duration:
                                            const Duration(milliseconds: 180),
                                        curve: Curves.easeOutCubic,
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 220),
                                          decoration: BoxDecoration(
                                            gradient: _ctaHovered
                                                ? c.primaryGradient
                                                : null,
                                            color: _ctaHovered ? null : c.text,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            boxShadow: [
                                              BoxShadow(
                                                color: c.primary.withValues(
                                                  alpha: _ctaHovered
                                                      ? 0.45
                                                      : 0.26,
                                                ),
                                                blurRadius:
                                                    _ctaHovered ? 42 : 28,
                                                offset: const Offset(0, 14),
                                              ),
                                            ],
                                          ),
                                          child: Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              onTap: () => context
                                                  .go('/auth?mode=register'),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 36,
                                                  vertical: 17,
                                                ),
                                                child: AnimatedBuilder(
                                                  animation: _shimmerCtrl,
                                                  builder: (_, _) {
                                                    final p =
                                                        _shimmerCtrl.value;
                                                    return Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        ShaderMask(
                                                          blendMode:
                                                              BlendMode.srcIn,
                                                          shaderCallback:
                                                              (bounds) {
                                                            final base =
                                                                _ctaHovered
                                                                    ? c.onOrange
                                                                    : c.bg;
                                                            return LinearGradient(
                                                              begin: Alignment(
                                                                -1.8 + p * 3.6,
                                                                0,
                                                              ),
                                                              end: Alignment(
                                                                -0.6 + p * 3.6,
                                                                0,
                                                              ),
                                                              colors: [
                                                                base,
                                                                c.primaryStart,
                                                                base,
                                                              ],
                                                            ).createShader(
                                                                bounds);
                                                          },
                                                          child: const Text(
                                                            'Get Started',
                                                            style: TextStyle(
                                                              fontSize: 16,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              letterSpacing:
                                                                  -0.2,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 10),
                                                        AnimatedSlide(
                                                          duration:
                                                              const Duration(
                                                            milliseconds: 180,
                                                          ),
                                                          offset: _ctaHovered
                                                              ? const Offset(
                                                                  0.18, -0.18)
                                                              : Offset.zero,
                                                          child: Icon(
                                                            Icons
                                                                .north_east_rounded,
                                                            size: 19,
                                                            color: _ctaHovered
                                                                ? c.onOrange
                                                                : c.bg,
                                                          ),
                                                        ),
                                                      ],
                                                    );
                                                  },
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
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Flush bottom 3-column interactive architectural strip
                    FadeTransition(
                      opacity: _stripFade,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Divider(
                            height: 1,
                            color: c.border.withValues(alpha: 0.6),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: hPad,
                              vertical: wide ? 22 : 16,
                            ),
                            child: wide
                                ? IntrinsicHeight(
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _StripItem(
                                            index: '01',
                                            title: 'Instant Answers',
                                            sub:
                                                'Ask anything across every file.',
                                            c: c,
                                          ),
                                        ),
                                        VerticalDivider(
                                          width: 40,
                                          color:
                                              c.border.withValues(alpha: 0.6),
                                        ),
                                        Expanded(
                                          child: _StripItem(
                                            index: '02',
                                            title: 'Verified Citations',
                                            sub:
                                                'Jump straight to the source page.',
                                            c: c,
                                          ),
                                        ),
                                        VerticalDivider(
                                          width: 40,
                                          color:
                                              c.border.withValues(alpha: 0.6),
                                        ),
                                        Expanded(
                                          child: _StripItem(
                                            index: '03',
                                            title: 'Study Mode',
                                            sub:
                                                'Summaries, quizzes & flashcards.',
                                            c: c,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _CompactStripItem(
                                          index: '01', title: 'Answers', c: c),
                                      _CompactStripItem(
                                          index: '02',
                                          title: 'Citations',
                                          c: c),
                                      _CompactStripItem(
                                          index: '03',
                                          title: 'Study Mode',
                                          c: c),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          ],
        ),
      ),
    );
  }
}

class _StripItem extends StatefulWidget {
  final String index;
  final String title;
  final String sub;
  final AppColors c;

  const _StripItem({
    required this.index,
    required this.title,
    required this.sub,
    required this.c,
  });

  @override
  State<_StripItem> createState() => _StripItemState();
}

class _StripItemState extends State<_StripItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.index,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: c.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _hovered ? c.primary : c.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.sub,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: c.muted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactStripItem extends StatelessWidget {
  final String index;
  final String title;
  final AppColors c;

  const _CompactStripItem({
    required this.index,
    required this.title,
    required this.c,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          index,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: c.primary,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: c.text,
          ),
        ),
      ],
    );
  }
}

class _Particle {
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double drift;
  final double opacity;

  const _Particle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.drift,
    required this.opacity,
  });
}

class _AnimatedAuroraPainter extends CustomPainter {
  final double progress;
  final Color primary;
  final Color secondary;
  final bool isDark;
  final List<_Particle> particles;
  final Offset pointerNorm;

  _AnimatedAuroraPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.isDark,
    required this.particles,
    required this.pointerNorm,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final angle = progress * 2 * math.pi;
    final shift1 = math.sin(angle) * size.width * 0.09;
    final shift2 = math.cos(angle) * size.width * 0.07;

    // Wave 1 (primary aurora ribbon)
    final path1 = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.30 + shift1,
        size.height * 0.50,
        size.width * 0.68,
        size.height * 0.66,
      )
      ..quadraticBezierTo(
        size.width * 0.88 - shift1 * 0.5,
        size.height * 0.76,
        size.width,
        size.height * 0.56,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final paint1 = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          primary.withValues(alpha: isDark ? 0.28 : 0.18),
          secondary.withValues(alpha: isDark ? 0.16 : 0.12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 58);

    canvas.drawPath(path1, paint1);

    // Wave 2 (counter-flowing secondary aurora ribbon)
    final path2 = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.42 - shift2,
        size.height * 0.80,
        size.width * 0.78,
        size.height * 0.58,
      )
      ..quadraticBezierTo(
        size.width * 0.92 + shift2 * 0.4,
        size.height * 0.48,
        size.width,
        size.height * 0.64,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final paint2 = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          secondary.withValues(alpha: isDark ? 0.22 : 0.14),
          primary.withValues(alpha: isDark ? 0.12 : 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 66);

    canvas.drawPath(path2, paint2);

    // Breathing upper ambient bloom
    final bloomCenter = Offset(
      size.width * 0.78 - shift1 * 0.8,
      size.height * 0.18 + math.sin(angle) * 18,
    );
    final bloomRadius = size.width * (0.34 + 0.03 * math.cos(angle));
    final bloomPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          secondary.withValues(alpha: isDark ? 0.20 : 0.13),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: bloomCenter, radius: bloomRadius),
      );
    canvas.drawCircle(bloomCenter, bloomRadius, bloomPaint);

    // Rotating orbital light arcs behind hero
    final center = Offset(size.width * 0.5, size.height * 0.46);
    final orbitRadius1 = math.min(size.width, size.height) * 0.34;
    final orbitRadius2 = math.min(size.width, size.height) * 0.44;
    final arcPaint1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = SweepGradient(
        transform: GradientRotation(angle),
        colors: [
          Colors.transparent,
          primary.withValues(alpha: isDark ? 0.32 : 0.20),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: orbitRadius1));
    canvas.drawCircle(center, orbitRadius1, arcPaint1);

    final arcPaint2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = SweepGradient(
        transform: GradientRotation(-angle * 0.7),
        colors: [
          Colors.transparent,
          secondary.withValues(alpha: isDark ? 0.24 : 0.16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: orbitRadius2));
    canvas.drawCircle(center, orbitRadius2, arcPaint2);

    // Drifting luminous particles + twinkling star flares
    for (var i = 0; i < particles.length; i++) {
      final p = particles[i];
      final py = (p.y - progress * p.speed * 10) % 1.0;
      final px = (p.x + math.sin(angle + p.y * 8) * p.drift).clamp(0.0, 1.0);
      final twinkle = 0.55 + 0.45 * math.sin(angle * 2 + i * 1.3);
      final fadeEdge = math.sin(py * math.pi).clamp(0.0, 1.0);
      final pos = Offset(px * size.width, py * size.height);
      final dotColor = (p.radius > 2.2 ? secondary : primary).withValues(
        alpha: p.opacity * fadeEdge * twinkle * (isDark ? 1.0 : 0.75),
      );
      canvas.drawCircle(pos, p.radius, Paint()..color = dotColor);

      // Draw subtle 4-point star flare on larger particles
      if (p.radius > 2.6) {
        final flarePaint = Paint()
          ..color = dotColor
          ..strokeWidth = 1.0;
        final arm = p.radius * 2.5 * twinkle;
        canvas.drawLine(
            Offset(pos.dx - arm, pos.dy), Offset(pos.dx + arm, pos.dy), flarePaint);
        canvas.drawLine(
            Offset(pos.dx, pos.dy - arm), Offset(pos.dx, pos.dy + arm), flarePaint);
      }
    }

    // Smooth cursor-reactive spotlight glow
    final pointerOffset = Offset(
      pointerNorm.dx * size.width,
      pointerNorm.dy * size.height,
    );
    final spotRadius = size.width * 0.28;
    final spotPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          primary.withValues(alpha: isDark ? 0.16 : 0.10),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: pointerOffset, radius: spotRadius),
      );
    canvas.drawCircle(pointerOffset, spotRadius, spotPaint);
  }

  @override
  bool shouldRepaint(covariant _AnimatedAuroraPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.isDark != isDark ||
      oldDelegate.pointerNorm != pointerNorm;
}
