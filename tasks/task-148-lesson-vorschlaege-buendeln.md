# Task 148: lesson-vorschlaege-buendeln

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Die sechs offenen Lesson-Vorschläge #148, #150, #151, #152, #163 und #168 in einem PR als Factory-Lessons einpflegen.

## Akzeptanzkriterien
- [x] GIVEN die sechs Vorschläge WHEN der PR vorliegt THEN steht jeder als Lesson in der passenden Datei unter `docs/factory/lessons/` samt Zeile in `INDEX.md` (#163 und #168 gemeinsam in einem Eintrag).
- [x] GIVEN das Factory-Ignore-Fragment WHEN eine Probe `*.tmp.test.ts` entsteht THEN ist sie ignoriert, ein regulärer `*.test.ts` nicht (#150).

## Technische Notizen
`*.tmp.test.tsx` aus #150 steht bewusst nicht im Fragment: Task 45 (AK6) hat stack-spezifische `.tsx`-Muster entfernt. Die Lesson verweist dafür auf `.gitignore.project`.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `docs/148-lesson-vorschlaege-buendeln`
Erstellt: 2026-12-29 23:42
