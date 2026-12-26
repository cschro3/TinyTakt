import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart' show CustomPainter;

/// Zähneputzen lernen: ein Mund zeigt Schritt für Schritt, WO geputzt wird.
///
/// Die Zeit wird gleichmäßig auf [TeethPlan.steps] verteilt (bei 2 Minuten je ~13 s):
/// erst die Außenflächen (vier Viertel), dann die Kauflächen, dann die Innenflächen, zuletzt die Zunge
/// („KAI“-Methode). Kleine Bazillen sitzen auf ungeputzten Zähnen und verschwinden, sobald der Bereich dran war.
enum TeethMotion { circles, scrub, sweep, tongue }

enum TeethView { front, arches }

class TeethStep {
  const TeethStep(
    this.titleDe,
    this.titleEn,
    this.hintDe,
    this.hintEn,
    this.view,
    this.motion,
    this.zone,
  );
  final String titleDe, titleEn, hintDe, hintEn;
  final TeethView view;
  final TeethMotion motion;

  /// 0–3 Außen (oben links, oben rechts, unten links, unten rechts), 4/5 Kauflächen oben/unten,
  /// 6/7 Innenflächen oben/unten, 8 Zunge.
  final int zone;
}

class TeethPlan {
  TeethPlan._();

  static const steps = <TeethStep>[
    TeethStep(
      'Außen oben links',
      'Outside, top left',
      'Kleine Kreise',
      'Little circles',
      TeethView.front,
      TeethMotion.circles,
      0,
    ),
    TeethStep(
      'Außen oben rechts',
      'Outside, top right',
      'Kleine Kreise',
      'Little circles',
      TeethView.front,
      TeethMotion.circles,
      1,
    ),
    TeethStep(
      'Außen unten links',
      'Outside, bottom left',
      'Kleine Kreise',
      'Little circles',
      TeethView.front,
      TeethMotion.circles,
      2,
    ),
    TeethStep(
      'Außen unten rechts',
      'Outside, bottom right',
      'Kleine Kreise',
      'Little circles',
      TeethView.front,
      TeethMotion.circles,
      3,
    ),
    TeethStep(
      'Kauflächen oben',
      'Chewing surfaces, top',
      'Hin und her schrubbeln',
      'Scrub back and forth',
      TeethView.arches,
      TeethMotion.scrub,
      4,
    ),
    TeethStep(
      'Kauflächen unten',
      'Chewing surfaces, bottom',
      'Hin und her schrubbeln',
      'Scrub back and forth',
      TeethView.arches,
      TeethMotion.scrub,
      5,
    ),
    TeethStep(
      'Innen oben',
      'Inside, top',
      'Vom Zahnfleisch zum Zahn wischen',
      'Sweep from gum to tooth',
      TeethView.arches,
      TeethMotion.sweep,
      6,
    ),
    TeethStep(
      'Innen unten',
      'Inside, bottom',
      'Vom Zahnfleisch zum Zahn wischen',
      'Sweep from gum to tooth',
      TeethView.arches,
      TeethMotion.sweep,
      7,
    ),
    TeethStep(
      'Zunge',
      'Tongue',
      'Sanft von hinten nach vorn',
      'Gently from back to front',
      TeethView.front,
      TeethMotion.tongue,
      8,
    ),
  ];

  static int get count => steps.length;

  /// Schritt und Anteil darin (0…1) bei Fortschritt [progress] (0 = Start, 1 = fertig).
  static (int, double) phaseAt(double progress) {
    final p = progress.clamp(0.0, 1.0);
    if (p >= 1) return (count - 1, 1.0);
    final x = p * count;
    final i = x.floor();
    return (i, x - i);
  }

  /// Sauberkeit einer Zone 0…1 (vor dem Schritt 0, währenddessen steigend, danach 1).
  static double clean(int zone, double progress) {
    final (i, local) = phaseAt(progress);
    if (progress >= 1) return 1;
    if (zone < i) return 1;
    if (zone == i) return local;
    return 0;
  }
}

class TeethPainter extends CustomPainter {
  TeethPainter({required this.fraction, required this.t, this.calm = false});

  /// Restanteil der Zeit (1 → 0).
  final double fraction;
  final double t;
  final bool calm;

  double get _progress => (1 - fraction).clamp(0.0, 1.0);

  Paint _f(Color c) => Paint()..color = c;
  Paint _s(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // ---- Mundgeometrie (100×100-Einheiten) ----
  static const _x0 = 14.0, _x1 = 86.0, _y0 = 26.0;
  static double _ytop(double x) => _y0 + 16 * _tt(x);
  static double _ybite(double x) => _y0 + 96 * _tt(x);
  static double _ylow(double x) => _y0 + 168 * _tt(x);
  static double _tt(double x) {
    final u = ((x - _x0) / (_x1 - _x0)).clamp(0.0, 1.0);
    return u * (1 - u);
  }

  Path _cavity() => Path()
    ..moveTo(_x0, _y0)
    ..quadraticBezierTo(50, 34, _x1, _y0)
    ..quadraticBezierTo(50, 110, _x0, _y0)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    canvas.scale(s / 100);
    final prog = _progress;
    final (idx, local) = TeethPlan.phaseAt(prog);
    final step = TeethPlan.steps[idx];
    final done = prog >= 0.999;
    // Tafel
    final panel = RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, 2, 96, 72),
      const Radius.circular(10),
    );
    canvas.drawRRect(
      panel.shift(const Offset(0, 1.5)),
      _f(const Color(0x22000000)),
    );
    canvas.drawRRect(
      panel,
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, 2),
          const Offset(0, 74),
          const [Color(0xF2FFFFFF), Color(0xF2E8F6FF)],
        ),
    );
    canvas.drawRRect(panel, _s(const Color(0xFFBFE3FF), 1.2));
    canvas.save();
    canvas.clipRRect(panel);
    if (step.view == TeethView.front) {
      _front(canvas, prog, idx, local, step, done);
    } else {
      _arches(canvas, prog, idx, local, step, done);
    }
    canvas.restore();
    canvas.restore();
  }

  // ======================= Frontansicht =======================
  void _front(
    Canvas c,
    double prog,
    int idx,
    double local,
    TeethStep step,
    bool done,
  ) {
    final cav = _cavity();
    c.drawPath(
      cav,
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, 30),
          const Offset(0, 72),
          const [Color(0xFF9A2E48), Color(0xFF5A1630)],
        ),
    );
    c.save();
    c.clipPath(cav);
    // Zunge (unten im Mund); wird bei „Zunge“ sichtbar, weil die unteren Zähne dann durchscheinen
    final tongueActive = !done && step.zone == 8;
    c.drawOval(
      const Rect.fromLTWH(28, 50, 44, 26),
      Paint()
        ..shader = Gradient.radial(const Offset(46, 60), 26, const [
          Color(0xFFFF9AAE),
          Color(0xFFE0627E),
        ]),
    );
    c.drawLine(
      const Offset(50, 58),
      const Offset(50, 68),
      _s(const Color(0x66A02848), 0.9),
    );
    if (tongueActive) {
      c.drawOval(
        const Rect.fromLTWH(28, 50, 44, 26),
        _s(const Color(0xFFFFE27A), 1.6),
      );
    }
    // Zähne (8 oben, 8 unten)
    final teethAlpha = tongueActive ? 0.32 : 1.0;
    for (var row = 0; row < 2; row++) {
      for (var i = 0; i < 8; i++) {
        final zone = (row == 0 ? 0 : 2) + (i < 4 ? 0 : 1);
        final clean = TeethPlan.clean(zone, prog);
        final active = !done && step.zone == zone;
        _tooth(c, row, i, clean, active, teethAlpha);
      }
    }
    // Bazillen auf ungeputzten Zähnen
    for (var row = 0; row < 2; row++) {
      for (var i = 0; i < 8; i++) {
        final zone = (row == 0 ? 0 : 2) + (i < 4 ? 0 : 1);
        final clean = TeethPlan.clean(zone, prog);
        if (clean >= 0.98 || tongueActive) continue;
        final (cx, cy) = _toothCenter(row, i);
        _germ(
          c,
          Offset(cx, cy),
          2.4 * (1 - clean * 0.6),
          1 - clean,
          i + row * 8,
        );
      }
    }
    c.restore();
    // Lippen
    c.drawPath(cav, _s(const Color(0xFFFF7F9C), 6.5));
    c.drawPath(cav, _s(const Color(0x55FFFFFF), 1.4));
    // Brush + Glanz
    if (!done) {
      final ctr = _frontCenter(step.zone);
      _brush(c, ctr, step.motion, local);
    } else {
      _sparkles(c);
    }
  }

  (double, double) _toothCenter(int row, int i) {
    final x = _x0 + (_x1 - _x0) * (i + 0.5) / 8;
    final y = row == 0
        ? (_ytop(x) + _ybite(x)) / 2
        : (_ybite(x) + _ylow(x)) / 2;
    return (x, y);
  }

  Offset _frontCenter(int zone) {
    switch (zone) {
      case 0:
        return Offset(_toothCenter(0, 1).$1, _toothCenter(0, 1).$2);
      case 1:
        return Offset(_toothCenter(0, 6).$1, _toothCenter(0, 6).$2);
      case 2:
        return Offset(_toothCenter(1, 1).$1, _toothCenter(1, 1).$2);
      case 3:
        return Offset(_toothCenter(1, 6).$1, _toothCenter(1, 6).$2);
      default:
        return const Offset(50, 62);
    }
  }

  void _tooth(
    Canvas c,
    int row,
    int i,
    double clean,
    bool active,
    double alpha,
  ) {
    final w = (_x1 - _x0) / 8;
    final xa = _x0 + w * i + 0.5, xb = _x0 + w * (i + 1) - 0.5;
    final ya = row == 0
        ? math.min(_ytop(xa), _ytop(xb)) - 1
        : math.min(_ybite(xa), _ybite(xb));
    final yb = row == 0
        ? math.max(_ybite(xa), _ybite(xb))
        : math.max(_ylow(xa), _ylow(xb)) + 1;
    final r = RRect.fromRectAndCorners(
      Rect.fromLTRB(xa, ya, xb, yb),
      topLeft: Radius.circular(row == 0 ? 1.2 : 3.4),
      topRight: Radius.circular(row == 0 ? 1.2 : 3.4),
      bottomLeft: Radius.circular(row == 0 ? 3.4 : 1.2),
      bottomRight: Radius.circular(row == 0 ? 3.4 : 1.2),
    );
    final base = Color.lerp(
      const Color(0xFFF1DE9E),
      const Color(0xFFFFFFFF),
      clean,
    )!;
    c.drawRRect(
      r,
      Paint()
        ..shader = Gradient.linear(
          r.outerRect.topCenter,
          r.outerRect.bottomCenter,
          [
            Color.lerp(
              base,
              const Color(0xFFFFFFFF),
              0.5,
            )!.withValues(alpha: alpha),
            base.withValues(alpha: alpha),
            Color.lerp(
              base,
              const Color(0xFFB8C8E0),
              0.35,
            )!.withValues(alpha: alpha),
          ],
          const [0, 0.55, 1],
        ),
    );
    c.drawRRect(r, _s(const Color(0x33405070), 0.5));
    if (clean > 0.95) {
      c.drawCircle(
        Offset(
          r.left + (r.right - r.left) * 0.3,
          r.top + (r.bottom - r.top) * 0.28,
        ),
        0.7,
        _f(const Color(0xCCFFFFFF)),
      );
    }
    if (active) {
      c.drawRRect(
        r.inflate(0.7),
        _s(
          Color.fromRGBO(
            255,
            214,
            64,
            calm ? 0.95 : 0.65 + 0.3 * math.sin(t * 5),
          ),
          1.5,
        ),
      );
    }
  }

  // ======================= Kiefer von oben =======================
  /// Position und Größe des Zahns [i] (0…15) im Bogen [arch] (0 oben, 1 unten).
  (Offset, double) _archTooth(int arch, int i) {
    final cy = arch == 0 ? 20.0 : 52.0;
    const cx = 50.0, rx = 30.5, ry = 11.5;
    // 16 Zähne: je 2 gerade hintere Zähne links/rechts + 12 im Halbbogen
    if (i < 2) {
      return (
        Offset(cx + rx + 0.0, cy - 5.5 + i * 5.2 * -1),
        5.8,
      ); // rechts hinten
    }
    if (i >= 14) {
      return (Offset(cx - rx, cy - 5.5 + (i - 14) * -5.2), 5.8); // links hinten
    }
    final k = i - 2; // 0…11
    final a = (k + 0.5) / 12 * math.pi;
    final ang = a; // von rechts (0) nach links (π) unten herum
    final size = (k < 3 || k > 8) ? 5.4 : 4.4;
    return (Offset(cx + rx * math.cos(ang), cy + ry * math.sin(ang)), size);
  }

  void _arches(
    Canvas c,
    double prog,
    int idx,
    double local,
    TeethStep step,
    bool done,
  ) {
    for (var arch = 0; arch < 2; arch++) {
      final chewZone = arch == 0 ? 4 : 5;
      final innerZone = arch == 0 ? 6 : 7;
      final chewClean = TeethPlan.clean(chewZone, prog);
      final innerClean = TeethPlan.clean(innerZone, prog);
      final chewActive = !done && step.zone == chewZone;
      final innerActive = !done && step.zone == innerZone;
      final cy = arch == 0 ? 20.0 : 52.0;
      // Zahnfleisch-Bogen
      final gum = Path();
      for (var i = 0; i <= 24; i++) {
        final a = i / 24 * math.pi;
        final p = Offset(50 + 36 * math.cos(a), cy + 16 * math.sin(a));
        i == 0 ? gum.moveTo(p.dx, p.dy) : gum.lineTo(p.dx, p.dy);
      }
      gum.lineTo(50 - 36, cy - 12);
      gum.lineTo(50 - 25, cy - 12);
      for (var i = 24; i >= 0; i--) {
        final a = i / 24 * math.pi;
        final p = Offset(50 + 25 * math.cos(a), cy + 7 * math.sin(a));
        gum.lineTo(p.dx, p.dy);
      }
      gum.lineTo(50 + 25, cy - 12);
      gum.lineTo(50 + 36, cy - 12);
      gum.close();
      c.drawPath(gum, _f(const Color(0xFFFFA3B5)));
      // Zähne
      for (var i = 0; i < 16; i++) {
        final (p, sz) = _archTooth(arch, i);
        final base = Color.lerp(
          const Color(0xFFF1DE9E),
          const Color(0xFFFFFFFF),
          chewClean,
        )!;
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: p, width: sz, height: sz * 1.05),
          Radius.circular(sz * 0.3),
        );
        c.drawRRect(
          r,
          Paint()
            ..shader = Gradient.radial(p.translate(-sz * 0.2, -sz * 0.2), sz, [
              Color.lerp(base, const Color(0xFFFFFFFF), 0.6)!,
              base,
            ]),
        );
        c.drawRRect(r, _s(const Color(0x33405070), 0.45));
        if (i < 4 || i >= 12 || (i >= 2 && i < 14 && (i % 3 == 0))) {
          // Kaufläche mit Rillen
          c.drawLine(
            p.translate(-sz * 0.22, 0),
            p.translate(sz * 0.22, 0),
            _s(const Color(0x338A7A60), 0.4),
          );
          c.drawLine(
            p.translate(0, -sz * 0.22),
            p.translate(0, sz * 0.22),
            _s(const Color(0x338A7A60), 0.4),
          );
        }
        if (chewActive) {
          c.drawRRect(
            r.inflate(0.5),
            _s(
              Color.fromRGBO(
                255,
                214,
                64,
                calm ? 0.95 : 0.65 + 0.3 * math.sin(t * 5 + i * 0.4),
              ),
              1.0,
            ),
          );
        }
        if (chewClean < 0.98 && i % 2 == 0) {
          _germ(
            c,
            p,
            1.9 * (1 - chewClean * 0.6),
            1 - chewClean,
            i + arch * 16,
          );
        }
      }
      // Innenkante (Zahninnenseite) als Linie: grau → blau-weiß, wenn geputzt
      final inner = Path();
      for (var i = 0; i <= 30; i++) {
        final a = i / 30 * math.pi;
        final p = Offset(50 + 24.5 * math.cos(a), cy + 8 * math.sin(a));
        i == 0 ? inner.moveTo(p.dx, p.dy) : inner.lineTo(p.dx, p.dy);
      }
      c.drawPath(
        inner,
        _s(
          Color.lerp(
            const Color(0xFFE0B860),
            const Color(0xFFBDF0FF),
            innerClean,
          )!,
          2.6,
        ),
      );
      if (innerActive) {
        c.drawPath(
          inner,
          _s(
            Color.fromRGBO(
              255,
              214,
              64,
              calm ? 0.95 : 0.6 + 0.35 * math.sin(t * 5),
            ),
            4.2,
          ),
        );
        // Wischrichtung: Pfeile vom Zahnfleisch (außen) zum Zahn (innen)
        for (var k = 0; k < 5; k++) {
          final a = (k + 0.5) / 5 * math.pi;
          final from = Offset(50 + 31 * math.cos(a), cy + 12 * math.sin(a));
          final to = Offset(50 + 24 * math.cos(a), cy + 8 * math.sin(a));
          final m = calm ? 0.5 : (t * 1.6 + k * 0.2) % 1;
          final q = Offset.lerp(from, to, m)!;
          c.drawCircle(q, 1.0, _f(const Color(0xFF2FC4A8)));
        }
      }
    }
    if (done) {
      _sparkles(c);
    } else {
      final ch = _archBrushCenter(step);
      _brush(c, ch, step.motion, local);
    }
  }

  Offset _archBrushCenter(TeethStep step) {
    final up = step.zone == 4 || step.zone == 6;
    return Offset(50, (up ? 20.0 : 52.0) + 13);
  }

  // ======================= Bürste, Bazillen, Glanz =======================
  void _brush(Canvas c, Offset ctr, TeethMotion m, double local) {
    final tt = calm ? 0.0 : t;
    Offset o;
    switch (m) {
      case TeethMotion.circles:
        o = Offset(math.cos(tt * 5) * 2.4, math.sin(tt * 5) * 1.8);
      case TeethMotion.scrub:
        o = Offset(math.sin(tt * 3.2) * 20, 0);
      case TeethMotion.sweep:
        o = Offset(math.sin(tt * 1.1) * 18, math.sin(tt * 4.4) * 2.6);
      case TeethMotion.tongue:
        o = Offset(0, math.sin(tt * 3.4) * 4);
    }
    final p = ctr + o;
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(-0.62);
    // Griff
    final handle = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3, -1.6, 22, 3.2),
      const Radius.circular(1.6),
    );
    c.drawRRect(
      handle.shift(const Offset(0.6, 0.9)),
      _f(const Color(0x33000000)),
    );
    c.drawRRect(
      handle,
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, -1.6),
          const Offset(0, 1.6),
          const [Color(0xFF5FD6C4), Color(0xFF1FA894)],
        ),
    );
    // Kopf + Borsten
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-8, -1.8, 12, 3.6),
        const Radius.circular(1.2),
      ),
      _f(const Color(0xFF1FA894)),
    );
    for (var i = 0; i < 7; i++) {
      c.drawLine(
        Offset(-7 + i * 1.6, -1.8),
        Offset(-7 + i * 1.6, -4.4),
        _s(i.isEven ? const Color(0xFFFFFFFF) : const Color(0xFF7BC8FF), 0.9),
      );
    }
    c.restore();
    // Schaumbläschen
    if (!calm) {
      for (var i = 0; i < 4; i++) {
        final k = (t * 0.9 + i / 4) % 1;
        final q = p + Offset(math.cos(i * 2.1) * 4, -3 - k * 6);
        c.drawCircle(
          q,
          0.7 + 0.8 * (1 - k),
          Paint()..color = Color.fromRGBO(255, 255, 255, 0.85 * (1 - k)),
        );
        c.drawCircle(
          q,
          0.7 + 0.8 * (1 - k),
          _s(Color.fromRGBO(150, 210, 255, 0.7 * (1 - k)), 0.3),
        );
      }
    }
  }

  void _germ(Canvas c, Offset p, double r, double alpha, int seed) {
    if (alpha <= 0.02) return;
    final wob = calm ? 0.0 : math.sin(t * 3 + seed) * 0.25;
    final q = p.translate(wob, 0);
    final col = Color.fromRGBO(110, 190, 70, alpha.clamp(0.0, 1.0));
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 + 0.4;
      c.drawLine(
        q + Offset(math.cos(a), math.sin(a)) * r * 0.9,
        q + Offset(math.cos(a), math.sin(a)) * r * 1.45,
        _s(col, r * 0.28),
      );
    }
    c.drawCircle(q, r, Paint()..color = col);
    c.drawCircle(
      q.translate(-r * 0.35, -r * 0.15),
      r * 0.24,
      Paint()..color = Color.fromRGBO(255, 255, 255, alpha),
    );
    c.drawCircle(
      q.translate(r * 0.35, -r * 0.15),
      r * 0.24,
      Paint()..color = Color.fromRGBO(255, 255, 255, alpha),
    );
    c.drawCircle(
      q.translate(-r * 0.35, -r * 0.12),
      r * 0.1,
      Paint()..color = Color.fromRGBO(30, 40, 20, alpha),
    );
    c.drawCircle(
      q.translate(r * 0.35, -r * 0.12),
      r * 0.1,
      Paint()..color = Color.fromRGBO(30, 40, 20, alpha),
    );
  }

  void _sparkles(Canvas c) {
    const pts = [
      Offset(22, 22),
      Offset(78, 20),
      Offset(50, 14),
      Offset(30, 62),
      Offset(72, 62),
      Offset(88, 40),
      Offset(12, 40),
    ];
    for (var i = 0; i < pts.length; i++) {
      final k = calm ? 0.8 : 0.5 + 0.5 * math.sin(t * 3 + i * 1.3);
      final r = 3.2 * (0.6 + 0.6 * k);
      final p = pts[i];
      final path = Path();
      for (var j = 0; j < 8; j++) {
        final rad = j.isEven ? r : r * 0.28;
        final a = j * math.pi / 4 - math.pi / 2;
        final q = p + Offset(math.cos(a) * rad, math.sin(a) * rad);
        j == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
      }
      c.drawPath(
        path..close(),
        _f(Color.fromRGBO(255, 244, 190, 0.5 + 0.5 * k)),
      );
    }
  }

  @override
  bool shouldRepaint(TeethPainter o) =>
      o.fraction != fraction || o.t != t || o.calm != calm;
}
