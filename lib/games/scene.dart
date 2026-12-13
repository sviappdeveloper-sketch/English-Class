import 'package:material_ui/material_ui.dart';

import '../content/models.dart';
import '../ui/pic.dart';

/// Yer edatı sahnesi: nesne ve şeyi edata göre konumlandırır.
class PrepSceneView extends StatelessWidget {
  const PrepSceneView({super.key, required this.scene, this.size = 220});
  final Scene scene;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = size;
    final o = s * 0.55; // nesne boyutu
    final t = s * 0.32; // şey boyutu
    final cx = s / 2 - o / 2;
    final cy = s * 0.42;
    Widget obj([double? x]) => Positioned(left: x ?? cx, top: cy, child: Pic(scene.object, size: o));
    Widget thing(double x, double y, {double? sz, double op = 1}) =>
        Positioned(left: x, top: y, child: Opacity(opacity: op, child: Pic(scene.thing, size: sz ?? t)));
    final floor = Positioned(
      left: s * 0.08,
      right: s * 0.08,
      top: cy + o * 0.92,
      child: Container(height: 10, decoration: BoxDecoration(color: const Color(0x22000000), borderRadius: BorderRadius.circular(10))),
    );

    List<Widget> kids;
    switch (scene.prep) {
      case 'on':
        kids = [floor, obj(), thing(s / 2 - t / 2, cy - t * 0.82)];
      case 'under':
        kids = [floor, Positioned(left: cx, top: cy - o * 0.35, child: Pic(scene.object, size: o)), thing(s / 2 - t / 2, cy + o * 0.6)];
      case 'above':
        kids = [floor, obj(), thing(s / 2 - t / 2, cy - t * 1.55)];
      case 'behind':
        kids = [floor, thing(s / 2 - t * 0.1, cy - t * 0.35, sz: t * 0.9, op: 0.85), obj()];
      case 'in front of':
        kids = [floor, obj(cx - o * 0.12), thing(s / 2 - t * 0.2, cy + o * 0.45, sz: t * 1.15)];
      case 'next to':
        kids = [floor, obj(cx - o * 0.32), thing(cx + o * 0.72, cy + o - t)];
      case 'near':
        kids = [floor, obj(cx - o * 0.36), thing(cx + o * 0.98, cy + o - t)];
      case 'between':
        final o2 = o * 0.72;
        kids = [
          floor,
          Positioned(left: s * 0.0, top: cy + o - o2, child: Pic(scene.object, size: o2)),
          Positioned(left: s - o2, top: cy + o - o2, child: Pic(scene.object2 ?? scene.object, size: o2)),
          thing(s / 2 - t / 2, cy + o - t),
        ];
      case 'in':
      default:
        kids = [
          floor,
          obj(),
          thing(s / 2 - t * 0.4, cy + o * 0.2, sz: t * 0.8),
          // nesnenin alt kısmı önde: içinde görünür
          Positioned(
            left: cx,
            top: cy + o * 0.5,
            child: ClipRect(
              child: Align(alignment: Alignment.bottomCenter, heightFactor: 0.5, child: Pic(scene.object, size: o)),
            ),
          ),
        ];
    }
    return SizedBox(width: s, height: s * 1.12, child: Stack(clipBehavior: Clip.none, children: kids));
  }
}
