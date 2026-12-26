import 'package:flutter/material.dart';

import '../art/timers/teeth.dart';
import '../theme.dart';

/// Beschriftung zum Zähneputz-Mund: aktueller Schritt (n von 9), Bereich und Putzbewegung.
/// Wird vom Screenreader bei jedem neuen Schritt vorgelesen.
class TeethGuide extends StatelessWidget {
  const TeethGuide({
    super.key,
    required this.fraction,
    required this.started,
    required this.finished,
    required this.side,
  });

  /// Restanteil der Zeit (1 → 0).
  final double fraction;
  final bool started, finished;

  /// Seitenlänge der Bühne (bestimmt die Schriftgröße).
  final double side;

  @override
  Widget build(BuildContext context) {
    final de = context.isDe;
    final String title, hint;
    if (finished) {
      title = context.tr('Alle Zähne sauber!', 'All teeth clean!');
      hint = context.tr('Super geputzt!', 'Great brushing!');
    } else if (!started) {
      title = context.tr('Zähne putzen', 'Brush teeth');
      hint = context.tr('9 Schritte – tippe auf Start', '9 steps – tap Start');
    } else {
      final (i, _) = TeethPlan.phaseAt(1 - fraction);
      final s = TeethPlan.steps[i];
      title = '${i + 1}/${TeethPlan.count}  ${de ? s.titleDe : s.titleEn}';
      hint = de ? s.hintDe : s.hintEn;
    }
    return Semantics(
      liveRegion: true,
      label: '$title. $hint',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: side * 0.035,
          vertical: side * 0.018,
        ),
        decoration: BoxDecoration(
          color: const Color(0xEBFFFFFF),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                maxLines: 1,
                style: TextStyle(
                  fontSize: (side * 0.058).clamp(15.0, 26.0),
                  fontWeight: FontWeight.w900,
                  color: Brand.ink,
                  height: 1.1,
                ),
              ),
            ),
            Text(
              hint,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: (side * 0.043).clamp(12.0, 20.0),
                fontWeight: FontWeight.w700,
                color: const Color(0xFF3B2F7F),
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
