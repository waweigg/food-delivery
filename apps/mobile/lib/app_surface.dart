import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum GlowAccent {
  burgundy('Burgundy', Color(0xFF8B1E48), Color(0xFF3D45D6)),
  blue('Blue', Color(0xFF3459FF), Color(0xFF761C56)),
  red('Red', Color(0xFFE12E4B), Color(0xFF7B1B43)),
  yellow('Yellow', Color(0xFFE6B633), Color(0xFF8D4A00));

  const GlowAccent(this.label, this.top, this.bottom);
  final String label;
  final Color top, bottom;
}

class GlowSettings extends InheritedWidget {
  const GlowSettings({
    super.key,
    required this.accent,
    required this.onChanged,
    required super.child,
  });
  final GlowAccent accent;
  final ValueChanged<GlowAccent> onChanged;
  static GlowSettings? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlowSettings>();
  @override
  bool updateShouldNotify(GlowSettings oldWidget) => oldWidget.accent != accent;
}

/// The decoration is behind the Scaffold, so opaque cards and buttons retain
/// their exact monochrome colors. It never intercepts taps or adds semantics.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.extendBody = false,
    this.resizeToAvoidBottomInset,
  });
  final PreferredSizeWidget? appBar;
  final Widget? body, bottomNavigationBar, floatingActionButton;
  final bool extendBody;
  final bool? resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = GlowSettings.of(context)?.accent ?? GlowAccent.burgundy;
    final background = dark ? Colors.black : Colors.white;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: background,
          ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: background),
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _EdgeGlowPainter(accent, dark)),
                ),
              ),
            ),
          ),
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: appBar,
            body: body,
            bottomNavigationBar: bottomNavigationBar,
            floatingActionButton: floatingActionButton,
            extendBody: extendBody,
            resizeToAvoidBottomInset: resizeToAvoidBottomInset,
          ),
        ],
      ),
    );
  }
}

class _EdgeGlowPainter extends CustomPainter {
  const _EdgeGlowPainter(this.accent, this.dark);
  final GlowAccent accent;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final radius = math.min(size.width * 1.05, 520.0);
    void glow(Offset center, Color color, double opacity) {
      final bounds = Rect.fromCircle(center: center, radius: radius);
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * .35),
              color.withValues(alpha: 0),
            ],
            stops: const [0, .45, 1],
          ).createShader(bounds),
      );
    }

    glow(Offset(size.width * .55, -65), accent.top, dark ? .34 : .16);
    glow(
      Offset(size.width * .9, size.height + 110),
      accent.bottom,
      dark ? .22 : .10,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EdgeGlowPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.dark != dark;
}
