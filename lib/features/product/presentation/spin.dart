import 'dart:math' as m;
import '../../../core/presentation/ui.dart';

typedef Point3 = ({double x, double y, double z});
typedef Face = ({double depth, Path path, Color color});

class Turntable extends StatefulWidget {
  final Sneaker shoe;
  final Colorway variant;
  const Turntable(this.shoe, this.variant, {super.key});
  @override
  State<Turntable> createState() => _TurntableState();
}

class _TurntableState extends State<Turntable> {
  double offset = 3;
  @override
  Widget build(BuildContext c) {
    final frame = offset.round() % 72;
    return GestureDetector(
      onHorizontalDragUpdate: (d) => setState(() => offset += d.delta.dx / 5),
      child: Glass(
        child: Column(
          children: [
            Expanded(
              child: CustomPaint(
                size: Size.infinite,
                painter: _Mesh(frame, widget.shoe, widget.variant),
              ),
            ),
            Text(
              '${frame * 5}°   ↔   ${c.tr("3D-схема · условный силуэт", "3D сызба · шартты пішін", "3D illustration · approximate shape")}',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _Mesh extends CustomPainter {
  final int frame;
  final Sneaker shoe;
  final Colorway variant;
  _Mesh(this.frame, this.shoe, this.variant);
  @override
  void paint(Canvas canvas, Size size) {
    final angle = m.pi * frame / 36, cs = m.cos(angle), sn = m.sin(angle);
    final scale = m.min(size.width / 3.6, size.height / 2.3);
    final faces = <Face>[];
    final base = Color(variant.tone.argb);
    final high =
        shoe.category == Category.basketball || shoe.model.contains('Hi');
    final thick = shoe.category == Category.running ? 0.25 : 0.17;
    final variation = int.parse(shoe.id.substring(2)) % 9 * .009;
    final levels = [0.0, .1, .24, .3, .47, .65, .82, .94, 1.0];
    Point3 vertex(double u, double a, int j) {
      final f = levels[j];
      final edge = m.pow(m.max(0.0, 1 - m.pow(2 * u - 1, 6)), .48).toDouble();
      final foot = .40 + .084 * m.sin(u * 6.28) - .058 * m.sin(u * 9);
      final h =
          (.26 +
              variation +
              .49 / (1 + m.exp(-(u - .49) * 15)) +
              (high ? 0.27 : 0) * u) *
          edge;
      final y =
          .14 * m.exp(-14 * u) +
          .04 * m.pow(2 * u - 1, 4) +
          thick * m.min(1, f / .24) +
          h * m.max(0, (f - .24) / .76);
      final z = foot * edge * m.sin(a) * (1 - .66 * m.pow(f, 4));
      return (x: 3 * (u - .5), y: y.toDouble(), z: z);
    }

    void panel(List<Point3> pts, Color color) {
      double depth = 0;
      final path = Path();
      for (final (i, v) in pts.indexed) {
        final z = v.z * cs + v.x * sn;
        final x = (v.x * cs - v.z * sn) * scale + size.width / 2;
        final y = size.height * .72 + (.36 * z - v.y * .94) * scale;
        depth += z + v.y * .36;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      faces.add((depth: depth / pts.length, path: path, color: color));
    }

    const n = 42;
    for (var i = 0; i < n; i++) {
      for (final side in [-1.0, 1.0]) {
        for (var j = 0; j < levels.length - 1; j++) {
          final a = i / n, b = (i + 1) / n;
          final stripe =
              (i + j * 2 > 24 && i + j * 2 < 30 && j >= 3) ||
              (i < 10 && j == 3) ||
              i > 36 && j > 2;
          final raw = j == 0
              ? const Color(0xff222432)
              : j < 3
              ? const Color(0xffe6e4df)
              : stripe
              ? Color.lerp(base, Colors.black, .42)!
              : base;
          final glow = (.08 + .21 * levels[j] + side * cs * .09).clamp(
            0.0,
            .45,
          );
          panel([
            vertex(a, side * m.pi / 2, j),
            vertex(b, side * m.pi / 2, j),
            vertex(b, side * m.pi / 2, j + 1),
            vertex(a, side * m.pi / 2, j + 1),
          ], Color.lerp(raw, Colors.white, glow)!);
        }
      }
      final a = i / n, b = (i + 1) / n;
      panel(
        [
          vertex(a, -m.pi / 2, 8),
          vertex(b, -m.pi / 2, 8),
          vertex(b, m.pi / 2, 8),
          vertex(a, m.pi / 2, 8),
        ],
        i >= 29 && i < 39
            ? const Color(0xff252636)
            : i >= 13 && i < 28 && i.isOdd
            ? Colors.white
            : base,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * .8),
        width: scale * (1.1 + 1.9 * cs.abs()),
        height: scale * .29,
      ),
      Paint()
        ..color = Colors.black38
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    faces.sort((a, b) => a.depth.compareTo(b.depth));
    final brush = Paint();
    for (final face in faces) {
      brush.color = face.color;
      canvas.drawPath(face.path, brush..style = PaintingStyle.fill);
      canvas.drawPath(
        face.path,
        brush
          ..style = PaintingStyle.stroke
          ..strokeWidth = .75,
      );
    }
  }

  @override
  bool shouldRepaint(_Mesh old) => old.frame != frame || old.variant != variant;
}
