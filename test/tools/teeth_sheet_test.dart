import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinytakt/presentation/art/timers/teeth.dart';

import '../helpers.dart';
import 'screenshot_support.dart';

/// Kontaktbogen aller Putzschritte → build/teeth/sheet.png
void main() {
  testWidgets('Zähneputz-Schritte', (t) async {
    final n = TeethPlan.count;
    setScreen(t, const Size(5 * 300.0, 2 * 300.0), dpr: 1);
    final key = GlobalKey();
    final cells = <Widget>[];
    for (var i = 0; i < n; i++) {
      final prog = (i + 0.55) / n;
      cells.add(
        SizedBox(
          width: 300,
          height: 300,
          child: CustomPaint(painter: TeethPainter(fraction: 1 - prog, t: 0.9)),
        ),
      );
    }
    cells.add(
      SizedBox(
        width: 300,
        height: 300,
        child: CustomPaint(painter: TeethPainter(fraction: 0, t: 0.9)),
      ),
    );
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            color: const Color(0xFFCFEFFF),
            child: Wrap(children: cells),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
    await savePng(t, key, 'build/teeth/sheet.png', pixelRatio: 2);
  });
}
