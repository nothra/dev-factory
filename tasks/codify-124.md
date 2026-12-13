## Codify-Report: Task 124

### Neue Regeln hinzugefügt
Keine.

### Keine Änderungen nötig
- Review (APPROVED, 0 kritisch/wichtig, 3 Nitpicks) und Security-Review (PASSED, 2 Hinweise) fanden kein
  wiederkehrendes Fehlermuster.
- Die Kernlehren sind schon als Regeln abgelegt: Das Entfernen eines Werts/Features per `git grep` über den ganzen Baum
  (Lesson „ADR, das ein Feature entfernt …“), der Patch-Workflow für `.claude/**` samt untracked Patch-Datei
  (Lesson aus Task #109) und der CHANGELOG-Eintrag im selben PR (Lesson aus Task #70). Rest-Treffer von
  `factory-pipeline` stehen nur noch als Herkunft in Lessons, ADRs, CHANGELOG und Tests – bewusst.
- Der Hinweis „Zeilenumbruch im Token umgeht `grep -qxF`“ liegt bereits als Kleinfund in
  `docs/factory/kleinfunde.md` (unter zehn Zeilen, wird mitgenommen, wenn `start-work.sh` angefasst wird).
- Der Hinweis `echo -e` → `printf '%s'` ist ohne Sicherheitsrelevanz und kein eigener Eintrag; er geht mit dem
  Kleinfund mit, sobald die Zeile ohnehin angefasst wird.
- Die Review-Nitpicks (Quotierung der Labels, „(keine)“ bei leerer Menge, verworfene yq-Meldung) sind Randfälle ohne
  Fehlverhalten und blieben offen.

### Empfehlung für nächste Features
- Beim Härten einer Prüfung die Eingabe-Zerlegung aus dem Seam übernehmen und das Verhalten für Steuerzeichen vor dem
  Schreiben des Tests mitentscheiden (der Kleinfund oben).
- Ein Guard, der eine alte Entscheidung bewacht, wird bei einer Entscheidungsänderung eingeengt statt gelöscht
  (hier `#431 AK-I3`: bewacht jetzt nur den Seam).
