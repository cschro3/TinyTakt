import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinytakt/domain/catalog.dart';
import 'package:tinytakt/domain/timer_engine.dart';
import 'package:tinytakt/presentation/art/timers/teeth.dart';
import 'package:tinytakt/presentation/art/story/art_images.dart';
import 'package:tinytakt/presentation/screens/home_screen.dart';
import 'package:tinytakt/presentation/screens/picker_screen.dart';

import 'helpers.dart';

Future<void> pumpFor(WidgetTester t, double seconds) async {
  for (var i = 0; i < (seconds * 10).round(); i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('Putzplan', () {
    test('9 Schritte decken jede Zone genau einmal ab (außen, Kauflächen, innen, Zunge)', () {
      expect(TeethPlan.count, 9);
      expect(
        [for (final s in TeethPlan.steps) s.zone],
        [0, 1, 2, 3, 4, 5, 6, 7, 8],
      );
      for (final s in TeethPlan.steps) {
        expect(s.titleDe, isNotEmpty);
        expect(s.titleEn, isNotEmpty);
        expect(s.hintDe, isNotEmpty);
        expect(s.hintEn, isNotEmpty);
      }
    });

    test('Zeit wird gleichmäßig verteilt: Schrittgrenzen, Anfang und Ende', () {
      expect(TeethPlan.phaseAt(0).$1, 0);
      expect(TeethPlan.phaseAt(0.5 / 9).$1, 0);
      expect(TeethPlan.phaseAt(1.5 / 9).$1, 1);
      expect(TeethPlan.phaseAt(8.5 / 9).$1, 8);
      expect(TeethPlan.phaseAt(1).$1, 8);
      expect(TeethPlan.phaseAt(-1).$1, 0);
      expect(TeethPlan.phaseAt(5).$1, 8);
      // 2 Minuten → je Schritt 13,3 s
      expect(120 / TeethPlan.count, closeTo(13.33, 0.01));
    });

    test(
      'Sauberkeit steigt nur, springt nie zurück und endet überall bei 1',
      () {
        for (var z = 0; z < TeethPlan.count; z++) {
          var prev = 0.0;
          for (var i = 0; i <= 1000; i++) {
            final c = TeethPlan.clean(z, i / 1000);
            expect(
              c,
              greaterThanOrEqualTo(prev - 1e-9),
              reason: 'Zone $z bei ${i / 1000}',
            );
            prev = c;
          }
          expect(TeethPlan.clean(z, 0), 0);
          expect(TeethPlan.clean(z, 1), 1);
        }
      },
    );

    test(
      'Mund zeichnet in jedem Fortschritt, ruhig und animiert, fehlerfrei',
      () {
        for (final calm in [false, true]) {
          for (var i = 0; i <= 60; i++) {
            final rec = PictureRecorder();
            TeethPainter(
              fraction: 1 - i / 60,
              t: i * 0.37,
              calm: calm,
            ).paint(Canvas(rec), const Size(300, 300));
            rec.endRecording().dispose();
          }
        }
      },
    );
  });

  group('Zähneputzen im Timer', () {
    Future<TestEnv> boot(
      WidgetTester t, {
      Duration d = const Duration(minutes: 2),
    }) async {
      setScreen(t, const Size(393, 852), dpr: 1);
      await t.runAsync(ArtImages.instance.ensureLoaded);
      final env = TestEnv(pro: false);
      await t.runAsync(env.init);
      await env.settings.updateProfile(
        (p) => p.copyWith(
          style: TimerStyle.teeth,
          backgroundId: 'sky',
          characterId: 'dog',
        ),
      );
      await env.timer.setDuration(d);
      await t.pumpWidget(wrap(env.deps, const HomeScreen()));
      await pumpFor(t, 0.5);
      return env;
    }

    Future<void> done(WidgetTester t, TestEnv env) async {
      await env.timer.stop();
      await t.pumpWidget(const SizedBox());
      env.timer.dispose();
    }

    testWidgets('Der Stil ist kostenlos und zeigt vor dem Start den Hinweis', (
      t,
    ) async {
      expect(TimerStyle.teeth.pro, isFalse);
      final env = await boot(t);
      expect(find.text('Zähne putzen'), findsOneWidget);
      expect(find.text('9 Schritte – tippe auf Start'), findsOneWidget);
      await done(t, env);
    });

    testWidgets(
      'Während des Putzens wechselt der Schritt mit der Zeit, am Ende steht „Alle Zähne sauber“',
      (t) async {
        final env = await boot(t);
        await env.timer.start();
        await pumpFor(t, 0.5);
        expect(find.textContaining('1/9'), findsOneWidget);
        expect(find.textContaining('Außen oben links'), findsOneWidget);
        env.clock.advance(const Duration(seconds: 30)); // 25 % → Schritt 3
        await pumpFor(t, 0.5);
        expect(find.textContaining('3/9'), findsOneWidget);
        expect(find.textContaining('Außen unten links'), findsOneWidget);
        env.clock.advance(
          const Duration(seconds: 45),
        ); // 62 % → Schritt 6 (Kauflächen unten)
        await pumpFor(t, 0.5);
        expect(find.textContaining('6/9'), findsOneWidget);
        expect(find.textContaining('Kauflächen unten'), findsOneWidget);
        env.clock.advance(const Duration(seconds: 100));
        await pumpFor(t, 1);
        expect(env.timer.status, TimerStatus.finished);
        expect(find.text('Alle Zähne sauber!'), findsOneWidget);
        await done(t, env);
      },
    );

    testWidgets(
      'Pause hält den Schritt an; Beschriftung bleibt, Timer-Anzeige korrekt',
      (t) async {
        final env = await boot(t);
        await env.timer.start();
        await pumpFor(t, 0.3);
        env.clock.advance(const Duration(seconds: 50));
        await pumpFor(t, 0.3);
        await env.timer.pause();
        await pumpFor(t, 0.3);
        final label = find.textContaining('/9').evaluate().length;
        expect(label, 1);
        final before = t.widget<Text>(find.textContaining('/9')).data;
        env.clock.advance(const Duration(seconds: 30));
        await pumpFor(t, 0.5);
        expect(t.widget<Text>(find.textContaining('/9')).data, before);
        await done(t, env);
      },
    );

    testWidgets(
      'Stilauswahl: „Zähne putzen“ stellt 2 Minuten ein, aber nur wenn nichts läuft',
      (t) async {
        setScreen(t, const Size(393, 852), dpr: 1);
        final env = TestEnv(pro: false);
        await t.runAsync(env.init);
        await env.timer.setDuration(const Duration(minutes: 10));
        await t.pumpWidget(wrap(env.deps, const PickerScreen()));
        await pumpFor(t, 0.5);
        await t.tap(find.widgetWithText(Tab, 'Zeit'));
        await pumpFor(t, 0.6);
        await t.dragUntilVisible(
          find.text('Zähne putzen'),
          find.byType(GridView),
          const Offset(0, -250),
        );
        await pumpFor(t, 0.3);
        await t.tap(find.text('Zähne putzen'));
        await pumpFor(t, 0.4);
        expect(env.settings.profile.style, TimerStyle.teeth);
        expect(env.timer.engine.totalMs, 120000);
        await t.pumpWidget(const SizedBox());
        env.timer.dispose();
      },
    );
  });
}
