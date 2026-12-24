// PUMPLEX™ design kit: the look of the "Hydration, But Worse" page,
// rebuilt in Flutter. Thick ink borders, hard offset shadows, rainbow
// type, things that spin for no reason.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'sheet_drag.dart';


const kDisplay = 'Anton';
const kMono = 'Space Mono';

/// Deep ink used behind terminal text and the ticker.
const kNight = Color(0xFF1A0B3B);

TextStyle display(double size, [Color? color]) => TextStyle(
      fontFamily: kDisplay,
      fontWeight: FontWeight.w400, // Anton has one weight
      fontSize: size,
      height: 1.0,
      letterSpacing: 0.4,
      color: color,
    );

TextStyle mono(double size, Color color) => TextStyle(
      fontFamily: kMono,
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: 1.35,
      color: color,
    );

@immutable
class Pal extends ThemeExtension<Pal> {
  const Pal({
    required this.bg,
    required this.ink,
    required this.pink,
    required this.lime,
    required this.orange,
    required this.violet,
    required this.sky,
    required this.panel,
    required this.panel2,
    required this.dot,
  });

  final Color bg, ink, pink, lime, orange, violet, sky, panel, panel2, dot;

  /// Text on the bright colours,.
  Color get on => kNight;

  /// Chalk white, for words on the dark floor (kNight),.
  static const chalkWhite = Color(0xFFF4F1FF);
  Color get chalk => chalkWhite;

  /// Text on a kNight panel,.
  Color get onNight => const Color(0xFFFFFFFF);

  /// The muted first step of the rarity ladder (difficulty 1).
  Color get muted => const Color(0xFFC9B8E8);

  /// Ink for secondary text (an info line under a name).
  Color get inkSoft => ink.withValues(alpha: 0.7);

  /// Ink for a hint line under a title (a little stronger than [inkSoft]).
  Color get inkHint => ink.withValues(alpha: 0.75);

  /// Ink for a quiet note ("+ 2 MORE", "SWIPE...").
  Color get inkQuiet => ink.withValues(alpha: 0.6);

  /// [on] for secondary text on a bright fill.
  Color get onSoft => on.withValues(alpha: 0.7);

  /// Ink for thin, quiet lines and the mark of an unlogged check (3:1 on [panel]).
  Color get inkFaint => ink.withValues(alpha: 0.4);

  /// [chalk] for a placeholder on the dark floor (4.5:1, readable).
  Color get chalkFaint => chalk.withValues(alpha: 0.55);

  /// [accent] (lime, sky, orange, violet, pink, [muted], a class or area
  /// colour) as a TEXT colour on the panel or the page: the accent itself
  /// (the app has one dark theme, D526).
  /// Not for fills, borders, shadows or text on a bright fill (that is [on]).
  Color accentText(Color accent) => accent;

  List<Color> get rainbow => [pink, orange, lime, sky, violet, pink];
  List<Color> get accents => [pink, sky, orange, lime, violet];

  static const dark = Pal(
    bg: Color(0xFF12061F),
    ink: Color(0xFFF6EEFF),
    pink: Color(0xFFFF5FB0),
    lime: Color(0xFFC6FF3D),
    orange: Color(0xFFFFA033),
    violet: Color(0xFFA77BFF),
    sky: Color(0xFF3FD2FF),
    panel: Color(0xFF1F0D36),
    panel2: Color(0xFF2A1148),
    dot: Color(0x38FF5FB0),
  );

  static Pal of(BuildContext context) => Theme.of(context).extension<Pal>()!;

  @override
  Pal copyWith() => this;

  @override
  Pal lerp(ThemeExtension<Pal>? other, double t) =>
      other is Pal && t >= 0.5 ? other : this;
}

/// The app's one theme: dark ([Pal.dark]), whatever the phone's light or
/// dark setting is (D526).
ThemeData pumplexTheme() {
  const p = Pal.dark;
  final scheme = ColorScheme.fromSeed(seedColor: p.pink, brightness: Brightness.dark)
      .copyWith(
    primary: p.pink,
    onPrimary: p.on,
    secondary: p.lime,
    onSecondary: p.on,
    surface: p.panel,
    onSurface: p.ink,
  );
  final hard = RoundedRectangleBorder(
    borderRadius: BorderRadius.zero,
    side: BorderSide(color: p.ink, width: 4),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    extensions: [p],
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.pink,
      selectionColor: p.lime.withValues(alpha: 0.5),
      selectionHandleColor: p.pink,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.lime,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: display(16, p.on),
      shape: const RoundedRectangleBorder(side: BorderSide(color: kNight, width: 3)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.panel,
      shape: hard,
      titleTextStyle: display(26, p.ink),
      contentTextStyle: mono(14, p.ink),
    ),
  );
}

/// Pink polka dots behind everything.
class DotBackground extends StatelessWidget {
  const DotBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _Dots(Pal.of(context).dot),
        child: child,
      );
}

class _Dots extends CustomPainter {
  _Dots(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 12.0; y < size.height; y += 24) {
      for (var x = 12.0; x < size.width; x += 24) {
        canvas.drawCircle(Offset(x, y), 2.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dots old) => old.color != color;
}

/// White panel, ink border, hard coloured shadow, optionally tilted.
class Brutal extends StatelessWidget {
  const Brutal({
    super.key,
    required this.child,
    this.color,
    this.shadow,
    this.offset = 8,
    this.border = 4,
    this.angle = 0,
    this.margin,
    this.padding,
    this.borderColor,
    this.duration = const Duration(milliseconds: 250),
  });

  final Widget child;
  final Color? color;
  final Color? shadow;
  final double offset;
  final double border;

  /// Degrees.
  final double angle;
  final EdgeInsetsGeometry? margin, padding;

  /// The border; ink by default.
  final Color? borderColor;

  /// How long a colour change takes (zero: at once).
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Transform.rotate(
      angle: angle * pi / 180,
      child: AnimatedContainer(
        duration: duration,
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? p.panel,
          border: Border.all(color: borderColor ?? p.ink, width: border),
          boxShadow: [BoxShadow(color: shadow ?? p.pink, offset: Offset(offset, offset))],
        ),
        child: child,
      ),
    );
  }
}

/// The WCAG contrast ratio of two colours (1 to 21; alpha is ignored).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

/// The label colour on a button filled with [fill]: [Pal.on] (night ink) on
/// the bright colours and the light panels, [Pal.ink] on a dark fill (the
/// dark theme's panels), so a label never sits dark on dark.
Color buttonText(Pal p, Color fill) => fill.computeLuminance() < 0.1 ? p.ink : p.on;

/// Chunky button that physically squashes into its shadow when pressed.
/// The main button is lime or pink; the secondary one (BACK, KEEP, LATER)
/// is sky. The label colour follows the fill ([buttonText]).
class BrutalButton extends StatefulWidget {
  const BrutalButton({
    super.key,
    required this.child,
    required this.onTap,
    this.color,
    this.small = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final bool small;

  @override
  State<BrutalButton> createState() => _BrutalButtonState();
}

class _BrutalButtonState extends State<BrutalButton> with SingleTickerProviderStateMixin {
  bool _down = false;

  /// The press pulse (D670): 1.05 and back after a tap.
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 140));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.05).chain(CurveTween(curve: Curves.easeOut)), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.05, end: 1.0).chain(CurveTween(curve: Curves.easeIn)), weight: 1),
  ]).animate(_pulse);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final enabled = widget.onTap != null;
    final shadow = widget.small ? 4.0 : 6.0;
    final fill = widget.color ?? p.lime;
    // The tap area is outside the Semantics box, whose hit test stops at its edge.
    return TapPad(
      child: Semantics(
        button: true,
        enabled: enabled,
        child: GestureDetector(
          onTapDown: enabled ? (_) => setState(() => _down = true) : null,
          onTapUp: enabled ? (_) => setState(() => _down = false) : null,
          onTapCancel: enabled ? () => setState(() => _down = false) : null,
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  if (!MediaQuery.disableAnimationsOf(context)) _pulse.forward(from: 0);
                  widget.onTap!();
                }
              : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: ScaleTransition(
              scale: _scale,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 90),
                transform: Matrix4.translationValues(
                    _down ? shadow - 1 : 0, _down ? shadow - 1 : 0, 0),
                padding: EdgeInsets.symmetric(
                  horizontal: widget.small ? 10 : 16,
                  vertical: widget.small ? 6 : 10,
                ),
                decoration: BoxDecoration(
                  color: fill,
                  border: Border.all(color: p.ink, width: widget.small ? 3 : 4),
                  boxShadow: [
                    BoxShadow(color: p.ink, offset: Offset(_down ? 1 : shadow, _down ? 1 : shadow)),
                  ],
                ),
                child: DefaultTextStyle(
                  style: display(widget.small ? 15 : 18, buttonText(p, fill)).copyWith(letterSpacing: 1),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A tap area of at least [min] dp a side around [child], with no change to
/// the layout or the look: a touch in the margin goes to the nearest point of
/// the child. The margin only works where the parents have room for it (a
/// gap between buttons, the padding of a dialog).
class TapPad extends SingleChildRenderObjectWidget {
  const TapPad({super.key, this.min = 48, super.child});

  final double min;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderTapPad(min);

  @override
  void updateRenderObject(BuildContext context, RenderTapPad renderObject) => renderObject.min = min;
}

/// The render box of [TapPad].
class RenderTapPad extends RenderProxyBox {
  RenderTapPad(this.min);

  double min;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final dx = max(0.0, (min - size.width) / 2), dy = max(0.0, (min - size.height) / 2);
    if (!Rect.fromLTRB(-dx, -dy, size.width + dx, size.height + dy).contains(position)) return false;
    final inside = Offset(position.dx.clamp(0.0, max(0.0, size.width - 0.01)), position.dy.clamp(0.0, max(0.0, size.height - 0.01)));
    if (hitTestChildren(result, position: inside)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }
}

/// The press animation of [BrutalButton] for any other tap target: the child
/// moves [shift] dp down-right (into its hard shadow) while a finger is on it.
/// Use it in place of a bare GestureDetector on every button-like control.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.shift = 3,
    this.haptic = true,
    this.behavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double shift;
  final bool haptic;
  final HitTestBehavior behavior;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    final still = MediaQuery.disableAnimationsOf(context);
    final d = _down ? widget.shift : 0.0;
    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress,
      child: AnimatedContainer(
        duration: still ? Duration.zero : const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(d, d, 0),
        child: widget.child,
      ),
    );
  }
}

class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.t);

  final double t;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(-bounds.width * 3 * t, 0, 0);
}

/// Runs [c] round and round; it stands still when the phone removes animations.
void _loop(BuildContext context, AnimationController c) {
  if (MediaQuery.disableAnimationsOf(context)) {
    c.stop();
  } else if (!c.isAnimating) {
    c.repeat();
  }
}

/// Huge rainbow text that slides all the time (not with animations removed),
/// ink outline, hard shadow.
class MegaText extends StatefulWidget {
  const MegaText(this.text, {super.key, this.size = 56});

  final String text;
  final double size;

  @override
  State<MegaText> createState() => _MegaTextState();
}

class _MegaTextState extends State<MegaText> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 5));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loop(context, _c);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final text = widget.text.toUpperCase();
    final base = display(widget.size).copyWith(height: 0.92, letterSpacing: 0.8);
    final shift = widget.size * 0.08;
    // Three layers of one text: a screen reader reads it once.
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: Stack(
        children: [
          Transform.translate(
            offset: Offset(shift, shift),
            child: Text(text, style: base.copyWith(color: p.ink)),
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (context, child) => ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => LinearGradient(
                colors: p.rainbow,
                begin: Alignment.centerLeft,
                end: const Alignment(5, 0), // gradient spans 3× the width
                tileMode: TileMode.repeated,
                transform: _SlideGradient(_c.value),
              ).createShader(Offset.zero & bounds.size),
              child: child,
            ),
            child: Text(text, style: base.copyWith(color: Colors.white)),
          ),
          Text(
            text,
            style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = max(1.5, widget.size * 0.045)
                ..strokeJoin = StrokeJoin.round
                ..color = p.ink,
            ),
          ),
        ],
        ),
    );
  }
}

/// Little tilted label, ink background, lime text.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.bg, this.fg, this.angle = -2, this.size = 17});

  final String text;
  final Color? bg;
  final Color? fg;
  final double angle;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Transform.rotate(
      angle: angle * pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        color: bg ?? kNight,
        child: Text(
          text.toUpperCase(),
          style: display(size, fg ?? p.lime).copyWith(letterSpacing: 1),
        ),
      ),
    );
  }
}

/// Small uppercase label.
class Shout extends StatelessWidget {
  const Shout(this.text, {super.key, this.color, this.size = 13});

  final String text;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: display(size, color ?? Pal.of(context).ink).copyWith(letterSpacing: 1.6),
      );
}

/// "> TERMINAL READOUT" box.
class Terminal extends StatelessWidget {
  const Terminal(this.lines, {super.key});

  final List<String> lines;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: kNight,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(
          lines.map((l) => '> $l').join('\n'),
          style: mono(13.5, Pal.of(context).lime),
        ),
      );
}

/// Spinning 12-point starburst with an upright label on top.
class Starburst extends StatefulWidget {
  const Starburst({super.key, required this.child, this.size = 72, this.color, this.seconds = 9});

  final Widget child;
  final double size;
  final Color? color;
  final int seconds;

  @override
  State<Starburst> createState() => _StarburstState();
}

class _StarburstState extends State<Starburst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Duration(seconds: widget.seconds));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loop(context, _c);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RotationTransition(
            turns: _c,
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: _StarPainter(widget.color ?? p.orange, p.ink),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.fill, this.ink);

  final Color fill;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2 - 2;
    final inner = outer * 0.8;
    final path = Path();
    for (var i = 0; i < 24; i++) {
      final r = i.isEven ? outer : inner;
      final a = -pi / 2 + i * pi / 12;
      final pt = c + Offset(cos(a), sin(a)) * r;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.fill != fill || old.ink != ink;
}

/// Burst ids already shown this run, so each one explodes only once.
final _celebrated = <String>{};

/// Full-screen burst with confetti and a heavy buzz (the welcome).
/// [exercise] is the tag line, [big] the headline ("LVL 3"), [sub] the
/// brag line.
VoidCallback celebratePr(
  BuildContext context, {
  required String id,
  String exercise = '',
  String big = '',
  String sub = '',
  String title = 'NEW\nPR!!!',
}) {
  if (!_celebrated.add(id)) return () {};
  HapticFeedback.heavyImpact();
  late final OverlayEntry entry;
  var gone = false;
  void off() {
    if (gone) return;
    gone = true;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) => _PrBurst(
      title: title,
      exercise: exercise,
      big: big,
      sub: sub,
      onDone: off,
    ),
  );
  Overlay.of(context).insert(entry);
  return off;
}

class _PrBurst extends StatefulWidget {
  const _PrBurst({
    required this.title,
    required this.exercise,
    required this.big,
    required this.sub,
    required this.onDone,
  });

  final String title;
  final String exercise;
  final String big;
  final String sub;
  final VoidCallback onDone;

  @override
  State<_PrBurst> createState() => _PrBurstState();
}

class _PrBurstState extends State<_PrBurst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final big = Text(
      widget.big,
      style: display(60, Colors.white).copyWith(shadows: [
        Shadow(offset: const Offset(6, 6), color: p.sky),
        Shadow(offset: const Offset(3, 3), color: p.pink),
      ]),
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Starburst(
          size: 170,
          color: p.pink,
          seconds: 3,
          child: Text(widget.title, textAlign: TextAlign.center, style: display(36, p.on)),
        ),
        // Empty texts are left out (the welcome shows only its title, D65).
        if (widget.exercise.isNotEmpty) ...[
          const SizedBox(height: 18),
          Tag(widget.exercise, bg: p.lime, fg: p.on, size: 24),
        ],
        if (widget.big.isNotEmpty) ...[const SizedBox(height: 16), big],
        if (widget.sub.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(widget.sub, textAlign: TextAlign.center, style: mono(15, p.lime)),
        ],
      ],
    );
    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _c,
          child: content,
          builder: (context, child) {
            final t = _c.value;
            final pop = Curves.elasticOut.transform((t / 0.45).clamp(0.0, 1.0));
            final fade = (t < 0.82 ? 1.0 : 1 - (t - 0.82) / 0.18).clamp(0.0, 1.0);
            return Opacity(
              opacity: fade,
              child: Container(
                color: kNight.withValues(alpha: 0.86),
                child: CustomPaint(
                  painter: _Confetti(t, p.accents),
                  child: Center(
                    child: Transform.rotate(
                      angle: -0.08,
                      child: Transform.scale(scale: 0.2 + 0.8 * pop, child: child),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Confetti extends CustomPainter {
  _Confetti(this.t, this.colors);

  final double t;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(11);
    final c = size.center(Offset.zero);
    final reach = size.longestSide * 0.8;
    final paint = Paint();
    for (var i = 0; i < 90; i++) {
      final a = rnd.nextDouble() * 2 * pi;
      final speed = 0.3 + rnd.nextDouble() * 0.7;
      final spin = rnd.nextDouble() * 12 - 6;
      final w = 6 + rnd.nextDouble() * 8;
      final delay = rnd.nextDouble() * 0.15;
      final q = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (q <= 0) continue;
      final pos = c +
          Offset(cos(a), sin(a)) * (Curves.easeOutCubic.transform(q) * reach * speed) +
          Offset(0, 260 * q * q);
      paint.color = colors[i % colors.length];
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(spin * q);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: w, height: w * 0.55), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => old.t != t;
}

/// A design pixel icon (assets/icons, docs/moodboard/icons). The PNGs are
/// white, so [color] tints them. Keep [size] a multiple of 24 for square
/// pixels where the layout allows.
class PxIcon extends StatelessWidget {
  const PxIcon(this.id, {super.key, this.size = 24, this.color});

  final String id;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/icons/$id.png',
        width: size,
        height: size,
        color: color ?? Pal.of(context).ink,
        filterQuality: FilterQuality.none,
        isAntiAlias: false,
        excludeFromSemantics: true,
      );
}

/// A pixel icon and a label in one row, in the current text style and
/// colour (for buttons: the design has no text glyphs such as ◀ or ✎).
class IconText extends StatelessWidget {
  const IconText(this.icon, this.text, {super.key, this.iconAfter = false});

  final String icon, text;
  final bool iconAfter;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style;
    final size = (style.fontSize ?? 16) * 0.9;
    final i = PxIcon(icon, size: size, color: style.color);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!iconAfter) ...[i, const SizedBox(width: 6)],
        Flexible(child: Text(text, maxLines: 1, softWrap: false, overflow: TextOverflow.fade)),
        if (iconAfter) ...[const SizedBox(width: 6), i],
      ],
    );
  }
}

/// A pick chip: its label in capitals, filled with [color] when [selected],
/// greyed when [off]. [dense] is the small FORGE size; the default is the
/// CHALK size. [selectedFg] and [selectedBorder] are the text and border
/// colours when picked. The [id] keys the tap area. Taps go through when
/// [off] too; a null [onTap] takes none. [line] (the border and the shadow)
/// and [opacity] override the defaults; [enabled] goes to screen readers.
class PickChip extends StatelessWidget {
  const PickChip({
    super.key,
    required this.id,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.color,
    this.selectedFg,
    this.selectedBorder,
    this.off = false,
    this.dense = false,
    this.line,
    this.opacity,
    this.enabled,
  });

  final String id, label;
  final bool selected, off, dense;
  final VoidCallback? onTap;
  final Color color;
  final Color? selectedFg, selectedBorder;
  final double? line, opacity;
  final bool? enabled;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final line = this.line ?? (dense ? 2.0 : 3.0);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Pressable(
        shift: 2,
        key: ValueKey(id),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: opacity ?? (off ? 0.35 : 1),
          child: Container(
            padding: dense
                ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
                : const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: selected ? color : p.panel,
              border: Border.all(color: selected ? selectedBorder ?? p.ink : p.ink, width: line),
              boxShadow: selected ? [BoxShadow(color: p.ink, offset: Offset(line, line))] : null,
            ),
            child: Text(label.toUpperCase(), style: display(dense ? 12 : 13, selected ? selectedFg ?? p.on : p.ink)),
          ),
        ),
      ),
    );
  }
}

/// A titled group of chips: the title, a gap, then the chips in a [Wrap].
/// [small] titles are the small FORGE labels (mono); the default is a [Shout].
class ChipSection extends StatelessWidget {
  const ChipSection({
    super.key,
    required this.title,
    required this.children,
    this.small = false,
    this.titleSize = 13,
    this.gap = 6,
    this.spacing = 6,
    this.bottom = 0,
  });

  final String title;
  final List<Widget> children;
  final bool small;
  final double titleSize, gap, spacing, bottom;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (small)
            Text(title.toUpperCase(), style: mono(titleSize, p.ink))
          else
            Shout(title, size: titleSize, color: p.ink),
          SizedBox(height: gap),
          Wrap(spacing: spacing, runSpacing: spacing, children: children),
        ],
      ),
    );
  }
}

/// A display title with a hard 2,2 shadow in [shadowColor], on one line:
/// it shrinks (never wraps) when long.
class ShadowTitle extends StatelessWidget {
  const ShadowTitle(this.text, {super.key, required this.size, required this.shadowColor, this.textKey, this.maxLines});

  final String text;
  final double size;
  final Color shadowColor;

  /// The key of the [Text] (tests read it).
  final Key? textKey;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          key: textKey,
          maxLines: maxLines,
          style: display(size, Pal.of(context).ink).copyWith(shadows: [Shadow(offset: const Offset(2, 2), color: shadowColor)]),
        ),
      );
}

/// The bottom bar of a screen: an optional [back] button, then the [main]
/// button taking the rest of the row.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, this.back, required this.main, required this.padding, this.gap = 14});

  final Widget? back;
  final Widget main;
  final EdgeInsetsGeometry padding;
  final double gap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(
          children: [
            if (back != null) ...[back!, SizedBox(width: gap)],
            Expanded(child: main),
          ],
        ),
      );
}

/// The height of the big sheets (CHALK, FORGE, PLAN, PASTE MY LIST), a
/// fixed part of the screen (D81 follow-up).
const kChalkSheetFraction = 0.82;

/// A bottom sheet in the PUMPLEX look: the page colour (or [color]), a thick
/// ink line on top, as tall as it needs. Every sheet of the app opens here.
/// Flutter's default height cap (9/16 of the screen) is off: it cut the keypad
/// on short screens.
/// [shellFraction] (a heavy sheet of that screen fraction) builds its content
/// only after the slide in.
Future<T?> showBrutalSheet<T>(BuildContext context, WidgetBuilder builder, {Color? barrierColor, Color? color, double? shellFraction}) {
  final p = Pal.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: barrierColor,
    // Our own drag (D694): see sheet_drag.dart.
    enableDrag: false,
    // Slides up from the bottom (D524); at once with reduced motion.
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(duration: Duration(milliseconds: 280), reverseDuration: Duration(milliseconds: 200), curve: Curves.easeOutCubic),
    builder: (context) => SheetDrag(
      color: color ?? p.bg,
      ink: p.ink,
      child: shellFraction == null ? builder(context) : _ShellUntilOpen(fraction: shellFraction, builder: builder),
    ),
  );
}

/// A heavy sheet (CHALK) shows an empty shell of its height while the route
/// slides in, and builds its content when the slide is done. Else the first
/// heavy frame eats the slide and the sheet just appears.
class _ShellUntilOpen extends StatefulWidget {
  const _ShellUntilOpen({required this.fraction, required this.builder});

  final double fraction;
  final WidgetBuilder builder;

  @override
  State<_ShellUntilOpen> createState() => _ShellUntilOpenState();
}

class _ShellUntilOpenState extends State<_ShellUntilOpen> {
  Animation<double>? _anim;
  bool _open = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_anim != null) return;
    final a = ModalRoute.of(context)?.animation;
    if (a == null || a.status == AnimationStatus.completed) {
      _open = true;
    } else {
      _anim = a..addStatusListener(_status);
    }
  }

  void _status(AnimationStatus s) {
    if (s == AnimationStatus.completed && mounted) {
      _anim?.removeStatusListener(_status);
      setState(() => _open = true);
    }
  }

  @override
  void dispose() {
    _anim?.removeStatusListener(_status);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _open ? widget.builder(context) : SizedBox(key: const ValueKey('sheet-shell'), height: MediaQuery.sizeOf(context).height * widget.fraction);
}


/// The one dialog that asks before a delete: [title], an optional [detail]
/// line, KEEP ([keep]) on sky and the delete ([yes]) on pink. The keys are
/// '[keyPrefix]-dialog', '-cancel' and '-confirm'. [yesIcon] is a [PxIcon]
/// before [yes]. True: delete.
/// The shared question dialog: [title], [detail] and the [actions] under
/// them. Its key is `[keyPrefix]-dialog`. Null: dismissed.
Future<T?> askDialog<T>(BuildContext context,
        {required String title, String? detail, required String keyPrefix, required Widget Function(BuildContext context) actions}) =>
    showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black54,
      // Drops in from 16 dp above with a fade (D671); at once with reduced motion.
      transitionDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180),
      transitionBuilder: (context, animation, _, child) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (_, child) {
          // The way out is a quicker fade, done in the first 120 ms of the 180.
          final out = animation.status == AnimationStatus.reverse;
          final v = (out ? const Interval(1 / 3, 1, curve: Curves.easeIn) : Curves.easeOutCubic).transform(animation.value);
          return Opacity(opacity: v, child: Transform.translate(offset: Offset(0, out ? 0 : -16 * (1 - v)), child: child));
        },
      ),
      pageBuilder: (context, _, _) {
        final p = Pal.of(context);
        return Dialog(
          key: ValueKey('$keyPrefix-dialog'),
          backgroundColor: p.bg,
          shape: Border.all(color: p.ink, width: 3),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Shout(title, size: 18, color: p.ink),
                if (detail != null) ...[
                  const SizedBox(height: 4),
                  Text(detail, style: mono(12, p.ink)),
                ],
                const SizedBox(height: 14),
                actions(context),
              ],
            ),
          ),
        );
      },
    );

/// Room over a button's label for the accents of Ă and Î: the display font
/// draws them above its line, and big text takes the button's own padding.
/// [size]: the label's text size. No room at the normal text scale.
Widget accentRoom(Widget label, {double size = 15}) => Builder(
      builder: (context) => Padding(
        padding: EdgeInsets.only(top: max(0, MediaQuery.textScalerOf(context).scale(size) - size) * 0.5),
        child: label,
      ),
    );

/// A question button's label on one line, in the middle: a long word
/// shrinks, it never breaks.
Widget _oneLine(Widget label) => Center(heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: accentRoom(label)));

Future<bool> confirmRemove(BuildContext context,
    {required String title, String? detail, required String yes, String? yesIcon, required String keep, String keyPrefix = 'confirm'}) async {
  final ok = await askDialog<bool>(
    context,
    title: title,
    detail: detail,
    keyPrefix: keyPrefix,
    actions: (context) {
      final p = Pal.of(context);
      return Row(
        spacing: 10,
        children: [
          Expanded(
            child: BrutalButton(
              key: ValueKey('$keyPrefix-cancel'),
              small: true,
              color: p.sky, // the secondary button: night ink on sky
              onTap: () => Navigator.pop(context, false),
              child: _oneLine(Text(keep)),
            ),
          ),
          Expanded(
            child: BrutalButton(
              key: ValueKey('$keyPrefix-confirm'),
              small: true,
              color: p.pink,
              onTap: () => Navigator.pop(context, true),
              child: _oneLine(yesIcon == null
                  ? Text(yes)
                  : Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                      PxIcon(yesIcon, size: 18, color: p.on),
                      Text(yes),
                    ])),
            ),
          ),
        ],
      );
    },
  );
  return ok == true;
}
/// A square button with only an icon (or a glyph), [size] wide and high
/// (48 by default, a full tap target), with [label] for screen readers.
/// With [padding], it is the icon plus [padding], at least [size] wide and
/// high (0: no least size). [decoration] replaces the fill and the border.
class IconTapButton extends StatelessWidget {
  const IconTapButton({
    super.key,
    required this.icon,
    this.label,
    required this.onTap,
    this.size = 48,
    this.color,
    this.borderColor,
    this.border = 2,
    this.padding,
    this.decoration,
    this.selected,
  });

  final Widget icon;
  final String? label;
  final VoidCallback onTap;
  final double size, border;

  /// The fill (kNight by default) and the border (ink by default).
  final Color? color, borderColor;
  final EdgeInsetsGeometry? padding;
  final Decoration? decoration;

  /// For screen readers: a toggle that is on (a star).
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final fixed = padding == null;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Pressable(
        shift: 2,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: fixed ? size : null,
          height: fixed ? size : null,
          constraints: fixed || size == 0 ? null : BoxConstraints(minWidth: size, minHeight: size),
          alignment: fixed || size > 0 ? Alignment.center : null,
          padding: padding,
          decoration: decoration ??
              BoxDecoration(
                color: color ?? kNight,
                border: Border.all(color: borderColor ?? p.ink, width: border),
              ),
          child: icon,
        ),
      ),
    );
  }
}

/// A dashed border (the "+ TYPE" tiles, the planned set rows).
class DashedBorder extends CustomPainter {
  DashedBorder(this.color, {this.width = 2.5});

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const dash = 6.0, gap = 4.0;
    final w = width;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      final e = x + dash < size.width ? x + dash : size.width;
      canvas.drawRect(Rect.fromLTRB(x, 0, e, w), paint);
      canvas.drawRect(Rect.fromLTRB(x, size.height - w, e, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += dash + gap) {
      final e = y + dash < size.height ? y + dash : size.height;
      canvas.drawRect(Rect.fromLTRB(0, y, w, e), paint);
      canvas.drawRect(Rect.fromLTRB(size.width - w, y, size.width, e), paint);
    }
  }

  @override
  bool shouldRepaint(DashedBorder old) => old.color != color || old.width != width;
}
