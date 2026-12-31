import 'dart:math' as math;

import '../../shared/ui.dart';
import '../../app/app.dart' show validPath;

class Welcome extends ConsumerWidget {
  const Welcome({super.key, this.next});
  final String? next;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final demo = ref.watch(preferences.select((p) => p.demo));
    final small = c.width < 880;
    final tight = c.width < 380;
    final height = MediaQuery.sizeOf(c).height;
    final tiny = small && height < 660;
    final margin = small ? (tight ? 18.0 : 24.0) : c.width * .055;
    final heading = small
        ? (tiny ? 27.0 : 33.0)
        : math.min(54, c.width * .041).toDouble();
    final style = c.type.displayLarge!.copyWith(
      fontSize: heading,
      height: 1.22,
      letterSpacing: -heading * .048,
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: small
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          c.t.heroTop,
          textAlign: small ? TextAlign.center : null,
          style: style,
        ),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) =>
              (c.dark
                      ? InkTone.accent
                      : const LinearGradient(
                          colors: [InkTone.deep, InkTone.hot],
                        ))
                  .createShader(rect),
          child: Text(
            c.t.heroBottom,
            textAlign: small ? TextAlign.center : null,
            style: style,
          ),
        ),
        gap(small ? 12 : 21),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 446),
          child: Text(
            c.t.intro,
            textAlign: small ? TextAlign.center : null,
            style: c.type.bodyLarge!.copyWith(
              fontSize: small ? 14 : 17,
              height: 1.65,
              color: c.c.onSurfaceVariant,
            ),
          ),
        ),
        gap(small ? (tiny ? 14 : 25) : 34),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 402),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (demo) ...[
                MomentButton(c.t.tryDemo, () {
                  ref.read(preferences).session(true);
                  c.go(validPath(next ?? '') ? next! : '/camera');
                }, icon: LucideIcons.play),
                gap(12),
              ],
              Row(
                children: [
                  Expanded(
                    child: MomentButton(
                      c.t.login,
                      () => c.go('/login'),
                      secondary: demo,
                    ),
                  ),
                  gap(12),
                  Expanded(
                    child: MomentButton(
                      c.t.register,
                      () => c.go('/register'),
                      secondary: true,
                    ),
                  ),
                ],
              ),
              if (!tiny) ...[
                gap(small ? 20 : 26),
                Row(
                  mainAxisAlignment: small
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    Icon(
                      LucideIcons.lockKeyhole,
                      color: c.c.onSurfaceVariant,
                      size: 15,
                    ),
                    gap(7),
                    Flexible(
                      child: Text(
                        c.t.privateLine,
                        style: c.type.bodySmall!.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: small ? const Alignment(0, -.45) : const Alignment(.5, -.1),
            radius: .78,
            colors: [
              c.c.primary.withValues(alpha: c.dark ? 0.14 : 0.12),
              Theme.of(c).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (c, box) {
              return SingleChildScrollView(
                child: Center(
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      margin,
                      small ? 12 : 28,
                      margin,
                      small ? 20 : 30,
                    ),
                    constraints: BoxConstraints(
                      minHeight: box.maxHeight,
                      maxWidth: 1510,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: MomentLogo(
                                  size: small ? 30 : 42,
                                  word:
                                      MediaQuery.textScalerOf(c).scale(16) <
                                          22 ||
                                      !tight,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                const MomentLanguageSelector(),
                                gap(6),
                                const MomentThemeSwitcher(),
                              ],
                            ),
                          ],
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: math.max(
                              0,
                              box.maxHeight - (small ? 76 : 140),
                            ),
                          ),
                          child: small
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: math.min(445, c.width * .92),
                                      height: math.min(
                                        tiny ? 160 : 330,
                                        math.min(c.width * .79, height * .385),
                                      ),
                                      child: const Artwork(),
                                    ),
                                    gap(tiny ? 5 : 10),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 450,
                                      ),
                                      child: text,
                                    ),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      flex: 48,
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          left: c.width > 1150 ? 26 : 0,
                                        ),
                                        child: text,
                                      ),
                                    ),
                                    const Expanded(flex: 52, child: Artwork()),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class Artwork extends StatelessWidget {
  const Artwork({super.key});
  @override
  Widget build(BuildContext c) {
    Widget print(int id, double width, double x, double y, double angle) =>
        Positioned(
          left: x,
          top: y,
          child: Transform.rotate(
            angle: angle,
            child: Container(
              width: width,
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 30),
              decoration: BoxDecoration(
                color: InkTone.white,
                borderRadius: BorderRadius.circular(21),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 30,
                    offset: const Offset(0, 16),
                    color: Colors.black.withValues(alpha: c.dark ? 0.45 : 0.2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: AspectRatio(
                  aspectRatio: .92,
                  child: MomentImage(
                    asset: 'assets/photos/$id.webp',
                    pixels: 700,
                  ),
                ),
              ),
            ),
          ),
        );
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 610,
          height: 548,
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _Orbit(c.c.primary))),
              print(1, 254, 46, 80, -.24),
              print(2, 252, 327, 72, .23),
              print(0, 320, 148, 133, -.072),
              Positioned(
                left: 113,
                top: 324,
                child: Transform.rotate(
                  angle: -.22,
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.c.surface,
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 22,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: InkTone.pink,
                      size: 48,
                    ),
                  ),
                ),
              ),
              const Positioned(
                right: 88,
                top: 392,
                child: Icon(
                  LucideIcons.sparkles,
                  size: 54,
                  color: InkTone.violet,
                ),
              ),
              const Positioned(
                left: 233,
                top: 18,
                child: Icon(LucideIcons.sparkle, size: 46, color: InkTone.pink),
              ),
              const Positioned(top: 464, left: 300, child: TransformHeart()),
            ],
          ),
        ),
      ),
    );
  }
}

class TransformHeart extends StatelessWidget {
  const TransformHeart({super.key});
  @override
  Widget build(BuildContext c) => Transform.rotate(
    angle: -.07,
    child: const Icon(LucideIcons.heart, size: 22, color: InkTone.hot),
  );
}

class _Orbit extends CustomPainter {
  _Orbit(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(305, 274);
    canvas.rotate(-.48);
    final line = Paint()
      ..color = color.withValues(alpha: .52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (double a = 0; a < math.pi * 2; a += .064) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset.zero, width: 636, height: 354),
        a,
        .029,
        false,
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_Orbit old) => old.color != color;
}
