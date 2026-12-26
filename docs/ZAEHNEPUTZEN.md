# Zähneputzen lernen (Timer-Stil „Zähne putzen“)

Kostenloser Timer-Stil. Ein großer Mund zeigt Schritt für Schritt, **wo** geputzt wird; die Zeit wird gleichmäßig auf
9 Schritte verteilt (bei der empfohlenen Putzzeit von 2 Minuten je ≈ 13 s).

| Schritte | Bereich | Bewegung (Hinweistext) |
|---|---|---|
| 1–4 | Außenflächen: oben links, oben rechts, unten links, unten rechts (Frontansicht) | Kleine Kreise |
| 5–6 | Kauflächen oben, unten (Kiefer von oben) | Hin und her schrubbeln |
| 7–8 | Innenflächen oben, unten (Kiefer von oben, Pfeile Zahnfleisch → Zahn) | Vom Zahnfleisch zum Zahn wischen |
| 9 | Zunge (Zähne werden durchscheinend) | Sanft von hinten nach vorn |

- Ungeputzte Zähne sind leicht gelb und tragen kleine Bazillen; sobald ein Bereich dran ist, werden die Zähne weiß und die
  Bazillen verschwinden. Am Ende glitzern alle Zähne.
- Beschriftung (n/9, Bereich, Hinweis) als Text, zweisprachig, wird vom Screenreader bei jedem Schritt vorgelesen.
- Auswahl „Zähne putzen“ stellt die Zeit auf 2 Minuten, wenn gerade kein Timer läuft; die Zeit bleibt frei wählbar.
- Ruhiger Modus: keine Bürstenbewegung, kein Funkeln. Funktioniert mit jeder Figur und Welt.
- Code: `lib/presentation/art/timers/teeth.dart` (Plan + Painter), `lib/presentation/widgets/teeth_guide.dart` (Beschriftung).
- Tests: `test/teeth_test.dart`. Bilder: `docs/zaehneputzen/`.

Hinweis: Dies ist eine kindgerechte Lernhilfe, keine zahnärztliche Beratung. Die Reihenfolge folgt der verbreiteten
KAI-Methode (Kauflächen, Außen-, Innenflächen).
