# Spec: Sichtbarkeit von Herkunftsblock und Fund-Text im öffentlichen Factory-Repo

## Kontext

Ein Konsument legt Factory-Funde über `create_factory_issue` im Factory-Repo an (spec-91, Factory-ADR-063 E44/E45). Der
Issue-Body beginnt mit dem Herkunftsblock (Projekt-Slug, Task-ID, PR-URL), danach folgt der Fund-Text. `nothra/dev-factory`
ist öffentlich; ein angelegtes Issue lässt sich nicht verlässlich zurückholen. Bei einem privaten Konsumenten werden damit
sein Name, die Factory-Nutzung und der fachliche Inhalt des Funds öffentlich. Weder E45 noch spec-91 regeln das
(Security-Review zu #91, Hinweis H1).

**Ausgangslage am 2026-12-27:** Der bekannte Konsument `nothra/tch-gastro-services` ist selbst öffentlich, für ihn wird
nichts zusätzlich sichtbar. Der GitHub-Account, der das Issue anlegt, ist unabhängig vom Herkunftsblock sichtbar.

## Entscheidung

Getroffen vom Entwickler am 2026-12-27:

- **D1 · Akzeptieren und dokumentieren.** Der Herkunftsblock bleibt unverändert. Die Doku nennt ausdrücklich, was öffentlich
  wird. Einen Config-Schalter gibt es erst, wenn ein privater Konsument ihn braucht.
- **D2 · Fund-Text neutral formulieren.** Skills beschreiben im Fund das Factory-Verhalten, ohne Fachinhalte, Code oder Namen
  aus dem Projekt. Die Regel wird nicht maschinell geprüft.
- **D3 · Hinweis mit Zustimmungsklausel** (Nachtrag 2026-12-27, nach dem Security-Review). `QUICKSTART.md`, `README.md` und
  `INSTALL.md` weisen auf die Sichtbarkeit hin und sagen: Mit dem Einbinden der Factory erklärt man sich damit einverstanden.

## Scope

**Inbegriffen:**
- `docs/factory/guidelines/git-workflow.md` → „Fund-Ablage: Factory oder Projekt": Sichtbarkeit und Formulierungsregel
- `docs/factory/INSTALL.md`: Hinweis vor der Einbindung, mit Verweis auf die Regel
- Nachtrag in Factory-ADR-063 zu E45 mit D1 und D2
- Drift-Guard in der ausgelieferten Self-Test-Suite
- `QUICKSTART.md` und `README.md`: derselbe Hinweis, Drift-Guard in der Projekt-Suite

**Nicht inbegriffen:**
- Config-Schalter oder automatische Erkennung der Repo-Sichtbarkeit
- Änderungen an `scripts/lib/create-issue.sh` und `scripts/lib/content-guard.sh`
- Maschinelle Prüfung des Fund-Texts auf Projektinhalte
- Bearbeiten oder Löschen bereits angelegter Issues

## Akzeptanzkriterien

- [ ] **AK94.1 · Sichtbarkeit benannt** GIVEN `git-workflow.md` → „Fund-Ablage: Factory oder Projekt" WHEN jemand den
  Abschnitt liest THEN steht dort, dass ein Fund aus einem Konsumenten in `upstream.repo` landet, dass das Standardziel
  `nothra/dev-factory` öffentlich ist, dass Projekt-Slug, Task-ID, PR-URL, Titel, Fund-Text und der anlegende
  GitHub-Account sichtbar werden und dass sich das nicht verlässlich zurückholen lässt.
- [ ] **AK94.2 · Bewusst akzeptiert** GIVEN derselbe Abschnitt WHEN ein privater Konsument nach einer Abschaltung sucht THEN
  steht dort, dass der Herkunftsblock bewusst nicht abschaltbar ist und dass ein Bedarf als Issue im Factory-Repo
  gemeldet wird.
- [ ] **AK94.3 · Formulierungsregel** GIVEN derselbe Abschnitt WHEN ein Skill im Konsumenten einen Factory-Fund formuliert
  THEN verlangt die Regel für Titel und Body: Factory-Verhalten beschreiben, keine Fachinhalte, kein Projekt-Code, keine
  Namen von Personen, Kunden oder internen Systemen. Sie stellt klar, dass die Inhaltsprüfung nur Credentials,
  E-Mail-Adressen und Env-Werte erkennt.
- [ ] **AK94.4 · Eine Stelle** GIVEN die fünf Skills (`/review`, `/security-review`, `/test`, `/refactor`, `/codify`) WHEN
  die Regel ergänzt ist THEN verweisen sie weiterhin nur auf den Abschnitt und wiederholen sie nicht.
- [ ] **AK94.5 · Hinweis vor der Einbindung** GIVEN `INSTALL.md` WHEN jemand die Factory in ein Repo einbinden will THEN
  steht der Hinweis auf die öffentliche Sichtbarkeit vor dem ersten Einbindungsschritt und verweist auf „Fund-Ablage:
  Factory oder Projekt".
- [ ] **AK94.6 · ADR-Nachtrag** GIVEN Factory-ADR-063 WHEN #94 gemergt ist THEN hält ein Nachtrag D1 und D2 samt der
  verworfenen Alternativen (Schalter mit Standard sichtbar, Schalter mit Standard verborgen, automatisch nach Sichtbarkeit)
  fest und nennt, wann die Entscheidung neu zu treffen ist: beim ersten privaten Konsumenten.
- [ ] **AK94.7 · Drift-Guard** GIVEN die ausgelieferte Self-Test-Suite WHEN der Sichtbarkeitshinweis oder die
  Formulierungsregel aus `git-workflow.md` oder der Hinweis aus `INSTALL.md` entfernt wird THEN wird die Suite rot (Beleg:
  Mutationsprobe je Stelle).
- [ ] **AK94.8 · Verhalten unverändert** GIVEN die Änderung WHEN die bestehenden Tests zu #91 und #104 laufen THEN sind sie
  ohne Anpassung grün, und `create-issue.sh` und `content-guard.sh` sind im Diff nicht enthalten.

- [ ] **AK94.9 · Hinweis und Klausel in der Kurzanleitung** GIVEN `QUICKSTART.md` und `README.md` WHEN jemand die Factory
  einbinden will THEN steht vor dem ersten Einbindungsschritt der Hinweis auf die öffentliche Sichtbarkeit samt Klausel und
  Verweis auf die Regel; ohne ihn wird die Projekt-Suite rot. Die Klausel steht auch im Hinweis in `INSTALL.md`.

## Fehlerszenarien

- [ ] **FS94.1 · Fund ohne Projektinhalt nicht verständlich** GIVEN ein Factory-Fund lässt sich nur mit Projektinhalten
  erklären WHEN der Skill ihn ablegen will THEN verlangt die Regel ein abstrahiertes Beispiel; gelingt das nicht, bleibt der
  Fund im Report bzw. in der Task-Datei, und der Mensch entscheidet über die Ablage.

## Offene Fragen

- [x] **Q1 · Akzeptieren oder Schalter?** → D1 (2026-12-27)
- [x] **Q2 · Vorgabe für den Fund-Text?** → D2 (2026-12-27)
