import 'package:flutter/material.dart';
import 'icon_data.dart';

class IconPaths {
  final Path stroke = Path();
  final Path fill = Path();
}

final _cache = <String, IconPaths>{};
final _letter = RegExp(r'^[A-Za-z]$');
final _tok = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)');

IconPaths buildIcon(String d) {
  final c = _cache[d];
  if (c != null) return c;
  final ip = IconPaths();
  final p = ip.stroke;
  final t = _tok.allMatches(d).map((m) => m[0]!).toList();
  int i = 0;
  String cmd = 'M';
  double x = 0, y = 0, sx = 0, sy = 0;
  double n() => double.parse(t[i++]);
  while (i < t.length) {
    if (_letter.hasMatch(t[i])) cmd = t[i++];
    final up = cmd.toUpperCase();
    final rel = cmd != up;
    switch (up) {
      case 'M':
        var a = n(), b = n();
        if (rel) { a += x; b += y; }
        p.moveTo(a, b); x = a; y = b; sx = a; sy = b;
        cmd = rel ? 'l' : 'L';
        break;
      case 'L':
        var a = n(), b = n();
        if (rel) { a += x; b += y; }
        p.lineTo(a, b); x = a; y = b;
        break;
      case 'H':
        var a = n();
        if (rel) a += x;
        p.lineTo(a, y); x = a;
        break;
      case 'V':
        var b = n();
        if (rel) b += y;
        p.lineTo(x, b); y = b;
        break;
      case 'C':
        var x1 = n(), y1 = n(), x2 = n(), y2 = n(), a = n(), b = n();
        if (rel) { x1 += x; y1 += y; x2 += x; y2 += y; a += x; b += y; }
        p.cubicTo(x1, y1, x2, y2, a, b); x = a; y = b;
        break;
      case 'Q':
        var x1 = n(), y1 = n(), a = n(), b = n();
        if (rel) { x1 += x; y1 += y; a += x; b += y; }
        p.quadraticBezierTo(x1, y1, a, b); x = a; y = b;
        break;
      case 'A':
        final rx = n(), ry = n(), rot = n(), la = n(), sw = n();
        var a = n(), b = n();
        if (rel) { a += x; b += y; }
        p.arcToPoint(Offset(a, b),
            radius: Radius.elliptical(rx, ry), rotation: rot, largeArc: la != 0, clockwise: sw != 0);
        x = a; y = b;
        break;
      case 'Z':
        p.close(); x = sx; y = sy;
        break;
      case 'O':
        final cx = n(), cy = n(), r = n();
        p.addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
        break;
      case 'D':
        final cx = n(), cy = n(), r = n();
        ip.fill.addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
        break;
      case 'R':
        final rx = n(), ry = n(), w = n(), h = n(), r = n();
        p.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rx, ry, w, h), Radius.circular(r)));
        break;
      default:
        i++;
    }
  }
  _cache[d] = ip;
  return ip;
}

class _Painter extends CustomPainter {
  final IconPaths ip;
  final Color color;
  final double weight;
  _Painter(this.ip, this.color, this.weight);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final s = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = weight
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(ip.stroke, s);
    canvas.drawPath(ip.fill, Paint()..color = color..isAntiAlias = true);
  }
  @override
  bool shouldRepaint(_Painter o) => o.color != color || o.weight != weight || o.ip != ip;
}

/// Usage: Ai('phone', size: 22, color: kBlue)
class Ai extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  final double weight;
  const Ai(this.name, {super.key, this.size = 22, this.color, this.weight = 1.8});
  @override
  Widget build(BuildContext context) {
    final d = kIcons[name] ?? kIcons['info']!;
    final col = color ?? IconTheme.of(context).color ?? const Color(0xFFE6EDF7);
    return SizedBox(
      width: size, height: size,
      child: CustomPaint(painter: _Painter(buildIcon(d), col, weight)),
    );
  }
}
