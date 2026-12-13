import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'pic.dart';
import 'sound.dart';
import 'theme.dart';

/// Renkli, kabarcıklı arka plan.
class Bg extends StatelessWidget {
  const Bg({super.key, required this.child, this.colors = const [Color(0xFFFFE8C2), Color(0xFFEBDDFF)]});
  final Widget child;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors)),
      child: Stack(children: [
        const Positioned.fill(child: _Bubbles()),
        Positioned.fill(child: child),
      ]),
    );
  }
}

class _Bubbles extends StatefulWidget {
  const _Bubbles();
  @override
  State<_Bubbles> createState() => _BubblesState();
}

class _BubblesState extends State<_Bubbles> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(animation: c, builder: (_, _) => CustomPaint(painter: _BubblePainter(c.value))),
        ),
      );
}

class _BubblePainter extends CustomPainter {
  _BubblePainter(this.t);
  final double t;
  static final _r = Random(3);
  static final _b = List.generate(14, (_) => [_r.nextDouble(), _r.nextDouble(), 14 + _r.nextDouble() * 40, _r.nextInt(C.tiles.length).toDouble(), 0.5 + _r.nextDouble()]);

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in _b) {
      final y = ((b[1] - t * b[4]) % 1.0) * (size.height + 100) - 50;
      final x = b[0] * size.width + sin((t * 2 * pi * b[4]) + b[0] * 6) * 18;
      final p = Paint()..color = C.tiles[b[3].toInt()].withValues(alpha: 0.10);
      canvas.drawCircle(Offset(x, y), b[2], p);
    }
  }

  @override
  bool shouldRepaint(covariant _BubblePainter old) => old.t != t;
}

/// Basılınca aşağı inen 3B düğme.
class Btn3D extends StatefulWidget {
  const Btn3D({
    super.key,
    required this.onTap,
    required this.child,
    this.color = C.purple,
    this.radius = 22,
    this.depth = 6,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
    this.sound = true,
    this.expand = false,
  });
  final VoidCallback? onTap;
  final Widget child;
  final Color color;
  final double radius;
  final double depth;
  final EdgeInsets padding;
  final bool sound;
  final bool expand;

  @override
  State<Btn3D> createState() => _Btn3DState();
}

class _Btn3DState extends State<Btn3D> {
  bool down = false;

  Color _darker(Color c) {
    final h = HSLColor.fromColor(c);
    return h.withLightness((h.lightness * 0.72).clamp(0.0, 1.0)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final col = enabled ? widget.color : const Color(0xFFBDB8D6);
    final d = down ? 1.0 : widget.depth;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => down = true) : null,
      onTapCancel: () => setState(() => down = false),
      onTapUp: enabled
          ? (_) {
              setState(() => down = false);
              if (widget.sound) Sound.I.sfx(Sfx.tap);
              widget.onTap!();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 70),
        margin: EdgeInsets.only(top: widget.depth - d),
        decoration: BoxDecoration(
          color: _darker(col),
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: [BoxShadow(color: col.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 8))],
        ),
        padding: EdgeInsets.only(bottom: d),
        child: Container(
          width: widget.expand ? double.infinity : null,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(col, Colors.white, 0.18)!, col],
            ),
          ),
          padding: widget.padding,
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white, fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: 20),
            child: IconTheme.merge(data: const IconThemeData(color: Colors.white), child: Center(widthFactor: widget.expand ? null : 1, child: widget.child)),
          ),
        ),
      ),
    );
  }
}

/// Büyük ana menü kutusu.
class MenuTile extends StatelessWidget {
  const MenuTile({super.key, required this.emoji, required this.label, required this.color, required this.onTap, this.badge});
  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Btn3D(
      onTap: onTap,
      color: color,
      radius: 28,
      depth: 7,
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
      child: Stack(clipBehavior: Clip.none, children: [
        Column(mainAxisSize: MainAxisSize.min, children: [
          Pic(emoji, size: 64),
          const SizedBox(height: 6),
          Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 17, height: 1.1)),
        ]),
        if (badge != null)
          Positioned(
            right: -6,
            top: -8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: C.pink, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white, width: 2)),
              child: Text(badge!, style: const TextStyle(fontSize: 13, color: Colors.white, fontFamily: 'Nunito', fontWeight: FontWeight.w800)),
            ),
          ),
      ]),
    );
  }
}

/// Beyaz yuvarlak kart.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color = Colors.white, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x1A5B2DB8), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return GestureDetector(onTap: onTap, child: box);
  }
}

/// Üst başlık çubuğu.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, this.actions = const [], this.onBack, this.emoji});
  final String title;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Row(children: [
        if (canPop || onBack != null)
          RoundIcon(icon: Icons.arrow_back_rounded, onTap: onBack ?? () => Navigator.of(context).maybePop()),
        if (emoji != null) ...[const SizedBox(width: 8), Pic(emoji!, size: 36)],
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: Theme.of(context).textTheme.headlineMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ...actions,
      ]),
    );
  }
}

class RoundIcon extends StatelessWidget {
  const RoundIcon({super.key, required this.icon, required this.onTap, this.color = Colors.white, this.iconColor = C.purple, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final Color iconColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final w = Material(
      color: color,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: const Color(0x335B2DB8),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          Sound.I.sfx(Sfx.tap);
          onTap();
        },
        child: Padding(padding: const EdgeInsets.all(10), child: Icon(icon, color: iconColor, size: 26)),
      ),
    );
    return tooltip == null ? w : Tooltip(message: tooltip!, child: w);
  }
}

/// Maskot konuşma balonu.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({super.key, required this.text, this.emoji = '🦉', this.size = 80});
  final String text;
  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Mascot(size: size, emoji: emoji),
      const SizedBox(width: 6),
      Flexible(
        child: Container(
          margin: EdgeInsets.only(bottom: size * 0.45),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(22), topRight: Radius.circular(22), bottomRight: Radius.circular(22), bottomLeft: Radius.circular(4)),
            boxShadow: [BoxShadow(color: Color(0x1A5B2DB8), blurRadius: 12, offset: Offset(0, 6))],
          ),
          child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ),
      ),
    ]);
  }
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 28, this.max = 3});
  final int stars;
  final double size;
  final int max;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < max; i++)
            Opacity(opacity: i < stars ? 1 : 0.25, child: Pic('⭐', size: size)),
        ],
      );
}

/// Konfeti / yıldız yağmuru.
class Confetti extends StatefulWidget {
  const Confetti({super.key, this.stars = false, this.duration = const Duration(milliseconds: 2600)});
  final bool stars;
  final Duration duration;
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: widget.duration)..forward();
  final rnd = Random();
  late final parts = List.generate(widget.stars ? 26 : 70, (_) => [rnd.nextDouble(), -rnd.nextDouble() * 0.6, 0.6 + rnd.nextDouble() * 0.9, rnd.nextDouble() * 2 * pi, rnd.nextInt(C.tiles.length).toDouble(), (rnd.nextDouble() - 0.5) * 0.4]);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          if (c.isCompleted) return const SizedBox.shrink();
          return LayoutBuilder(builder: (context, bc) {
            final t = c.value;
            return Stack(children: [
              for (final p in parts)
                () {
                  final y = (p[1] + t * p[2] * 1.6) * bc.maxHeight;
                  final x = (p[0] + p[5] * t) * bc.maxWidth + sin(t * 8 + p[3]) * 14;
                  final double op = (1 - max(0.0, (t - 0.75) / 0.25)).clamp(0.0, 1.0).toDouble();
                  return Positioned(
                    left: x,
                    top: y,
                    child: Opacity(
                      opacity: op,
                      child: Transform.rotate(
                        angle: p[3] + t * 10 * p[2],
                        child: widget.stars
                            ? const Pic('⭐', size: 34)
                            : Container(width: 10, height: 16, decoration: BoxDecoration(color: C.tiles[p[4].toInt()], borderRadius: BorderRadius.circular(3))),
                      ),
                    ),
                  );
                }(),
            ]);
          });
        },
      ),
    );
  }
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w700))));
}

Future<bool> confirm(BuildContext context, String title, String body, {String yes = 'Evet', String no = 'Vazgeç', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: Theme.of(c).textTheme.titleLarge),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(no)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: danger ? C.pink : C.purple),
          onPressed: () => Navigator.pop(c, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Ekran genişliğine göre ortalanmış içerik.
class Narrow extends StatelessWidget {
  const Narrow({super.key, required this.child, this.max = 720});
  final Widget child;
  final double max;
  @override
  Widget build(BuildContext context) => Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: max), child: child));
}
