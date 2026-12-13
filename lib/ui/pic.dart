import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// 3B resim deposu: emojinin 3 boyutlu çizimi varsa onu, yoksa emojiyi gösterir.
class Pics {
  static final Set<String> _have = {};
  static bool _ready = false;

  static Future<void> load() async {
    if (_ready) return;
    try {
      final m = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final a in m.listAssets()) {
        if (a.startsWith('assets/emoji/')) _have.add(a);
      }
    } catch (_) {}
    _ready = true;
  }

  static String key(String e) =>
      e.runes.where((r) => r != 0xfe0f).map((r) => r.toRadixString(16)).join('-');

  static String? path(String e) {
    if (e.isEmpty) return null;
    final p = 'assets/emoji/${key(e)}.webp';
    return _have.contains(p) ? p : null;
  }
}

class Pic extends StatelessWidget {
  const Pic(this.emoji, {super.key, this.size = 64});
  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = Pics.path(emoji);
    if (p != null) {
      return Image.asset(p, width: size, height: size, filterQuality: FilterQuality.medium, gaplessPlayback: true);
    }
    return SizedBox(
      width: size,
      height: size,
      child: Center(child: Text(emoji, style: TextStyle(fontSize: size * 0.78, height: 1))),
    );
  }
}

/// Hafifçe süzülen ve dönen 3B resim (canlı görünüm için).
class FloatingPic extends StatefulWidget {
  const FloatingPic(this.emoji, {super.key, this.size = 120, this.amplitude = 8});
  final String emoji;
  final double size;
  final double amplitude;

  @override
  State<FloatingPic> createState() => _FloatingPicState();
}

class _FloatingPicState extends State<FloatingPic> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: c,
      builder: (_, child) {
        final t = c.value * 2 * pi;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..translateByDouble(0.0, sin(t) * widget.amplitude, 0.0, 1.0)
            ..rotateY(sin(t) * 0.25)
            ..rotateX(cos(t) * 0.08),
          child: child,
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Pic(widget.emoji, size: widget.size),
          _Shadow(width: widget.size * 0.6),
        ],
      ),
    );
  }
}

class _Shadow extends StatelessWidget {
  const _Shadow({required this.width});
  final double width;
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: width * 0.12,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.all(Radius.elliptical(width, width * 0.12)),
          color: const Color(0x22000000),
        ),
      );
}

/// Baykuş maskot: süzülür, göz kırpar gibi zıplar.
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.size = 110, this.emoji = '🦉'});
  final double size;
  final String emoji;
  @override
  Widget build(BuildContext context) => FloatingPic(emoji, size: size, amplitude: 6);
}
