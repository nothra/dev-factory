#!/usr/bin/env bash
# factory-lock-134-tests.sh – Testgruppe Factory-Issues #134 und #138: Skills führen ihre Agenten-Rollen in
# Ausführungsklassen aus (Factory-ADR-071, geändert durch Factory-ADR-072). Guards an den Skill-, Persona- und
# Agent-Definitions-Texten sowie an der Report-Auswertung von run-pipeline.sh:
#   isoliert       – /review (drei Perspektiven) und /security-review in eigenen Agent-Definitionen, fail-closed, Nachweis
#   unabhängig     – /test in der Agent-Definition factory-test, ohne Sub-Agent mit Vermerk (#138)
#   delegiert      – /refactor gibt die Arbeit an einen Persona-Sub-Agenten ab
#   in der Session – /requirements, /architecture, /implement, /bug-fix nehmen die Rolle selbst ein
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-134-tests.sh
# Die Guards prüfen die Live-Dateien im Repo (beim Konsumenten: die per factory-sync.sh übernommenen Stände).

set -uo pipefail

TESTS_DIR_134="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_134 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_134/lib/$lib_134.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_134.sh (fail-closed)" >&2; exit 2; }
done
ROOT_134="$(cd "$TESTS_DIR_134/../../.." && pwd)"
COMMANDS_134="$ROOT_134/.claude/commands"
AGENTS_134="$ROOT_134/.claude/agents"
PERSONAS_134="$ROOT_134/docs/factory/agents"
REVIEW_134="$COMMANDS_134/review.md"
SECURITY_134="$COMMANDS_134/security-review.md"
FACTORY_MD_134="$ROOT_134/docs/factory/FACTORY.md"
ADR_071_134="$ROOT_134/docs/factory/adr/071-skills-in-isolierten-sub-agenten.md"

# ── Helfer ───────────────────────────────────────────────────────────────────────────────────────────────────────────

# flat_or_empty_134 <datei> – geflachter Inhalt; eine fehlende Datei ergibt leeren Text (jede Präsenz-Prüfung wird rot)
flat_or_empty_134() { [ -f "$1" ] && flat_286 "$1"; }

# frontmatter_value_134 <datei> <schlüssel> – Wert eines Schlüssels aus dem YAML-Frontmatter (zwischen den ersten `---`)
frontmatter_value_134() {
  [ -f "$1" ] || return 1
  awk -v key="$2" '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---"  { exit }
    NR > 1 && index($0, key ":") == 1 { v = substr($0, length(key) + 2); sub(/^[[:space:]]*/, "", v); print v; exit }
  ' "$1"
}

# line_of_134 <datei> <zeile> – Nummer der ersten Zeile, die exakt so lautet (leer, wenn keine)
line_of_134() { [ -f "$1" ] && grep -m1 -nxF -- "$2" "$1" | cut -d: -f1; }

# has_line_134 <datei> <zeile> – 0, wenn die Datei eine Zeile enthält, die exakt so lautet
has_line_134() { [ -n "$(line_of_134 "$1" "$2")" ]; }

# section_before_134 <datei> <früher> <später> – 0, wenn beide Zeilen existieren und <früher> vor <später> steht
section_before_134() {
  local early late
  early="$(line_of_134 "$1" "$2")"; late="$(line_of_134 "$1" "$3")"
  [ -n "$early" ] && [ -n "$late" ] && [ "$early" -lt "$late" ]
}

# section_text_134 <datei> <überschrift> – Text des Abschnitts ab der exakten Überschriftzeile bis vor die nächste `## `
section_text_134() {
  [ -f "$1" ] || return 1
  awk -v h="$2" '$0 == h { on = 1; next } on && /^## / { exit } on { print }' "$1" | tr '\n' ' ' | tr -s ' '
}

# has_tool_134 <tool-liste> <werkzeug-alternation> – 0, wenn die Liste eines der Werkzeuge enthält (auch als `Name(…)`)
has_tool_134() { grep -qE "(^|[ ,])($2)([ ,(]|\$)" <<< "$1"; }

# agent_tools_ok_134 <datei> – 0, wenn das Frontmatter eine Tool-Liste trägt, die lesen darf und weder schreibt noch
# Agenten startet. Ohne `tools:` erbt ein Sub-Agent alle Werkzeuge – das zählt als Verstoß (Factory-ADR-071 D2).
agent_tools_ok_134() {
  local tools
  tools="$(frontmatter_value_134 "$1" tools)" || return 1
  [ -n "$tools" ] || return 1
  has_tool_134 "$tools" Read && ! has_tool_134 "$tools" 'Edit|Write|MultiEdit|NotebookEdit|Agent|Task'
}

# agent_tools_writer_138 <datei> – 0, wenn das Frontmatter eine Tool-Liste trägt, die lesen und schreiben, aber keine
# Agenten starten darf (Klasse „unabhängig", Factory-ADR-072 E2)
agent_tools_writer_138() {
  local tools
  tools="$(frontmatter_value_134 "$1" tools)" || return 1
  has_tool_134 "$tools" Read && has_tool_134 "$tools" Edit && has_tool_134 "$tools" Write \
    && ! has_tool_134 "$tools" 'Agent|Task'
}

# without_model_138 <datei> – 0, wenn die Datei existiert und ihr Frontmatter kein `model:` trägt (das Tier des Laufs gilt)
without_model_138() { [ -f "$1" ] && [ -z "$(frontmatter_value_134 "$1" model)" ]; }

# shell_function_138 <datei> <name> – Quelltext der Top-Level-Funktion `<name>() {` bis zur ersten Zeile `}`. Steht
# dazwischen eine Zeile in Spalte 0, ist das Ende nicht erkannt: dann Exit 1, sonst enthielte das Extrakt Top-Level-Code
# des Skripts, der beim Laden liefe.
shell_function_138() {
  [ -f "$1" ] || return 1
  awk -v head="$2() {" '
    $0 == head          { on = 1; print; next }
    on && $0 == "}"     { print; done = 1; exit }
    on && /^[^[:space:]]/ { exit }
    on                  { print }
    END                 { exit done ? 0 : 1 }
  ' "$1"
}

# review_def_norm_134 <datei> – Agent-Definition einer Review-Perspektive ohne Name, Beschreibung, Titel und mit
# neutralisiertem Persona-Abschnitt (Vergleichsform für den Gleichlauf der drei Perspektiven)
review_def_norm_134() {
  [ -f "$1" ] || return 1
  sed -E '/^(name|description): /d; /^# Review-Perspektive /d' "$1" | tr '\n' ' ' | tr -s ' ' \
    | sed -E 's/„Perspektive [0-9]: [^“"]*[“"]/„PERSPEKTIVE“/'
}

# rel_134 <pfad> – Pfad relativ zum Repo-Wurzelverzeichnis (für Testnamen)
rel_134() { printf '%s' "${1#"$ROOT_134"/}"; }

# ── Geprüfte Texte ───────────────────────────────────────────────────────────────────────────────────────────────────
review_flat_134="$(flat_or_empty_134 "$REVIEW_134")"
security_flat_134="$(flat_or_empty_134 "$SECURITY_134")"
adr_flat_134="$(flat_or_empty_134 "$ADR_071_134")"
factory_md_flat_134="$(flat_or_empty_134 "$FACTORY_MD_134")"
persona_flat_134="$(flat_or_empty_134 "$PERSONAS_134/review-agent.md")"
security_persona_flat_134="$(flat_or_empty_134 "$PERSONAS_134/security-agent.md")"
review_merge_134="$(section_text_134 "$REVIEW_134" '## Zusammenführen')"
security_merge_134="$(section_text_134 "$SECURITY_134" '## Zusammenführen')"
security_catalog_134="$(section_text_134 "$SECURITY_134" '## Prüfkatalog (OWASP Top 10 + Basics)')"
inputs_ref_134="$(section_text_134 "$AGENTS_134/factory-review-logik.md" '## Eingaben')"

ISOLATED_AGENT_NAMES_134='factory-review-logik factory-review-qualitaet factory-review-architektur factory-security'
# Seit Factory-ADR-072 E1 ist /refactor der einzige Skill der Klasse „delegiert".
DELEGATED_134='refactor:refactor-agent.md'

echo ""
echo "Factory-Issue #134: Skills führen ihre Agenten-Rollen in Sub-Agenten aus (Factory-ADR-071):"

# ── D2: Agent-Definitionen der Klasse „isoliert" ─────────────────────────────────────────────────────────────────────
# name:persona-abschnitt – die Prüffragen stehen nur in der Persona; die Definition verweist auf ihren Abschnitt.
ISOLATED_AGENTS_134='factory-review-logik:review-agent.md:Perspektive 1
factory-review-qualitaet:review-agent.md:Perspektive 2
factory-review-architektur:review-agent.md:Perspektive 3
factory-security:security-agent.md:'
while IFS=: read -r name_134 persona_134 section_134; do
  def_134="$AGENTS_134/$name_134.md"
  [ "$(frontmatter_value_134 "$def_134" name)" = "$name_134" ]
  assert_true "$?" "#134 D2: .claude/agents/$name_134.md existiert und trägt name: $name_134"
  [ -n "$(frontmatter_value_134 "$def_134" description)" ]
  assert_true "$?" "#134 D2: $name_134 trägt eine description (der Harness wählt den Agenten danach aus)"
  agent_tools_ok_134 "$def_134"
  assert_exit 0 "$?" "#134 D2: $name_134 darf lesen, aber weder schreiben noch Agenten starten (tools: im Frontmatter)"
  def_flat_134="$(flat_or_empty_134 "$def_134")"
  assert_contains_286 "$def_flat_134" "docs/factory/agents/$persona_134" "#134 D2: $name_134 verweist auf die Persona $persona_134"
  if [ -n "$section_134" ]; then
    assert_contains_286 "$def_flat_134" "$section_134" "#134 D2: $name_134 verweist auf den Persona-Abschnitt „${section_134}“"
  fi
  assert_contains_286 "$def_flat_134" 'keinen Gesprächsverlauf der aufrufenden Session' \
    "#134 D2: $name_134 hält fest, dass er keinen Gesprächsverlauf der aufrufenden Session kennt"
done <<< "$ISOLATED_AGENTS_134"

# Kein Anchoring über Rework-Runden: ein Report der Vorrunde liegt im Repo, die Task-Datei fasst seine Findings im
# Abschnitt `## Review-Findings` zusammen – beides darf keiner Perspektive als Eingabe dienen.
for name_134 in $ISOLATED_AGENT_NAMES_134; do
  def_flat_134="$(flat_or_empty_134 "$AGENTS_134/$name_134.md")"
  assert_contains_286 "$def_flat_134" 'Einen vorhandenen Report `tasks/review-<id>.md` oder `tasks/security-<id>.md` liest du nicht' \
    "#134 Anchoring: $name_134 liest keinen Report einer Vorrunde (kein Anchoring)"
  assert_absent "$def_flat_134" '`git show`' "#134 Tool-Grenze: $name_134 nennt kein git show (nicht in der Allow-Liste von .claude/settings.json)"
  assert_contains_286 "$def_flat_134" 'Den Abschnitt `## Review-Findings` der Task-Datei liest du nicht' \
    "#134 Anchoring: $name_134 liest die Findings-Zusammenfassung der Task-Datei nicht (kein Anchoring)"
  assert_contains_286 "$def_flat_134" 'nur in einem eigenen Verzeichnis (`mktemp -d`)' \
    "#134 Arbeitsverzeichnis: $name_134 führt Testläufe nur in einem eigenen Verzeichnis aus (parallele Perspektiven)"
done

# Testläufe im automatischen Lauf: die Allow-Liste gibt `mktemp` nicht frei – Definitionen und ADR sagen, was dann gilt.
for doc_134 in "$ADR_071_134" "$AGENTS_134/factory-review-logik.md" "$AGENTS_134/factory-security.md"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" 'Gibt die Allow-Liste `mktemp` nicht frei' \
    "#134 Arbeitsverzeichnis: $(rel_134 "$doc_134") sagt, was ohne freigegebenes mktemp gilt"
done

assert_contains_286 "$(flat_or_empty_134 "$AGENTS_134/factory-security.md")" 'Aus `.claude/commands/security-review.md` befolgst du nur den Abschnitt „Prüfkatalog“' \
  "#134 Rollentrennung: factory-security befolgt aus dem Skill nur den Prüfkatalog"

# Fehlerszenario „Sub-Agent will Dateien ändern“: die Rückgabe ist eine Antwort, kein Datei-Schreiben.
for name_134 in factory-review-logik factory-security; do
  assert_contains_286 "$(flat_or_empty_134 "$AGENTS_134/$name_134.md")" 'nicht als Datei (den Report schreibt der Skill)' \
    "#134 Fehlerszenario: $name_134 gibt Findings als Antwort zurück, den Report schreibt der Skill"
done

# Gleichlauf: die drei Review-Perspektiven gleich bis auf Name, Beschreibung, Titel und Persona-Abschnitt;
# der gemeinsame Abschnitt Eingaben auch in factory-security gleich.
review_def_ref_134="$(review_def_norm_134 "$AGENTS_134/factory-review-logik.md")"
for name_134 in factory-review-qualitaet factory-review-architektur; do
  [ -n "$review_def_ref_134" ] && [ "$(review_def_norm_134 "$AGENTS_134/$name_134.md")" = "$review_def_ref_134" ]
  assert_true "$?" "#134 Gleichlauf: $name_134 gleicht factory-review-logik bis auf Name, Titel und Persona-Abschnitt"
done
[ -n "$inputs_ref_134" ] && [ "$(section_text_134 "$AGENTS_134/factory-security.md" '## Eingaben')" = "$inputs_ref_134" ]
assert_true "$?" "#134 Gleichlauf: factory-security hat denselben Abschnitt Eingaben wie die Review-Perspektiven"
# Der Abschnitt Eingaben ist damit in allen vier Definitionen gleich; hier sein Inhalt.
assert_contains_286 "$inputs_ref_134" 'die Pfade von Spec, Task-Datei und `docs/factory/PROJECT-CONTEXT.md`' \
  "#134 AK1/AK6: die Agent-Definitionen erwarten die Pfade von Spec, Task-Datei und PROJECT-CONTEXT.md als Eingabe"

# ── AK1/AK3/AK4: /review ─────────────────────────────────────────────────────────────────────────────────────────────
for name_134 in factory-review-logik factory-review-qualitaet factory-review-architektur; do
  assert_contains_286 "$review_flat_134" "\`$name_134\`" "#134 AK1: review.md startet den Sub-Agenten $name_134"
done
assert_contains_286 "$review_flat_134" 'in einer einzigen Nachricht' "#134 AK1: review.md startet die drei Perspektiven parallel (D3)"
assert_contains_286 "$review_flat_134" 'keine Findings oder Einschätzungen einer anderen Perspektive' \
  "#134 AK1: review.md gibt keiner Perspektive die Findings einer anderen mit"
assert_contains_286 "$review_flat_134" 'keinen Gesprächsverlauf dieser Session' "#134 AK1: review.md gibt den Perspektiven keinen Gesprächsverlauf mit"
assert_absent "$review_flat_134" 'sequenziell' "#134 AK1: review.md spricht nicht mehr von sequenziellen Review-Runden"
# Die Eingaben jeder isolierten Rolle: Diff (Abschnitt Anchoring unten), dazu genau die Pfade von Spec, Task-Datei und
# PROJECT-CONTEXT.md.
assert_contains_286 "$review_flat_134" 'die Pfade von Spec (falls vorhanden), Task-Datei und `docs/factory/PROJECT-CONTEXT.md`' \
  "#134 AK1: review.md gibt den Perspektiven die Pfade von Spec, Task-Datei und PROJECT-CONTEXT.md mit"
assert_contains_286 "$review_flat_134" 'keine eigene Bewertung' "#134 AK1: review.md gibt den Perspektiven keine eigene Bewertung mit"

for line_134 in '- Perspektive logik: Sub-Agent factory-review-logik' \
                '- Perspektive qualitaet: Sub-Agent factory-review-qualitaet' \
                '- Perspektive architektur: Sub-Agent factory-review-architektur'; do
  has_line_134 "$REVIEW_134" "$line_134"
  assert_true "$?" "#134 AK3: review.md-Report-Vorlage trägt die Nachweiszeile '$line_134'"
done
section_before_134 "$REVIEW_134" '## Isolation' '## Kritische Findings (müssen behoben werden)'
assert_exit 0 "$?" "#134 AK3: review.md-Report-Vorlage hat ## Isolation vor den ausgewerteten Abschnitten (D4)"
assert_contains_286 "$review_flat_134" 'immer genau drei Zeilen' "#134 Ergebnis-Regel: review.md verlangt genau drei Nachweiszeilen"

assert_contains_286 "$review_flat_134" 'raise-interrupt.sh $ARGUMENTS SUBAGENT_UNAVAILABLE' \
  "#134 AK4: review.md eskaliert unter FACTORY_RUN_MODE=AUTOMATIC über einen SUBAGENT_UNAVAILABLE-Interrupt"
assert_contains_286 "$review_flat_134" 'schreibst du keinen Review-Report' "#134 AK4: review.md schreibt ohne Sub-Agenten keinen Report"
assert_contains_286 "$review_flat_134" 'Kein Rückfall auf einen Review im Sitzungskontext' \
  "#134 AK4/AK14: review.md schließt den Rückfall auf einen nicht isolierten Review aus"
# Fehlerszenario „Perspektive liefert nichts“: kein Report, auch keiner aus den übrigen Perspektiven.
assert_contains_286 "$review_flat_134" 'liefert eine Perspektive nichts Verwertbares' \
  "#134 Fehlerszenario: review.md behandelt eine leere Rückgabe einer Perspektive wie einen Startfehler"
assert_contains_286 "$review_flat_134" 'auch keinen aus den übrigen Perspektiven' \
  "#134 Fehlerszenario: review.md schreibt keinen Report aus nur zwei Perspektiven"

# ── AK6/AK7/AK8: /security-review ────────────────────────────────────────────────────────────────────────────────────
assert_contains_286 "$security_flat_134" '`factory-security`' "#134 AK6: security-review.md startet den Sub-Agenten factory-security"
assert_contains_286 "$security_flat_134" 'keinen Gesprächsverlauf dieser Session' "#134 AK6: security-review.md gibt dem Sub-Agenten keinen Gesprächsverlauf mit"
assert_contains_286 "$security_flat_134" 'die Pfade von Task-Datei, Spec (falls vorhanden) und `docs/factory/PROJECT-CONTEXT.md`' \
  "#134 AK6: security-review.md gibt dem Sub-Agenten die Pfade von Task-Datei, Spec und PROJECT-CONTEXT.md mit"
assert_contains_286 "$security_flat_134" 'Gib ihm keine eigene Einschätzung' "#134 AK6: security-review.md gibt dem Sub-Agenten keine eigene Einschätzung mit"

has_line_134 "$SECURITY_134" '- Perspektive security: Sub-Agent factory-security'
assert_true "$?" "#134 AK7: security-review.md-Report-Vorlage trägt die Nachweiszeile"
section_before_134 "$SECURITY_134" '## Isolation' '## Kritische Findings (Blocker)'
assert_exit 0 "$?" "#134 AK7: security-review.md-Report-Vorlage hat ## Isolation vor den ausgewerteten Abschnitten (D4)"

assert_contains_286 "$security_flat_134" 'raise-interrupt.sh $ARGUMENTS SUBAGENT_UNAVAILABLE' \
  "#134 AK8: security-review.md eskaliert unter FACTORY_RUN_MODE=AUTOMATIC über einen SUBAGENT_UNAVAILABLE-Interrupt"
assert_contains_286 "$security_flat_134" 'schreibst du keinen Security-Report' "#134 AK8: security-review.md schreibt ohne Sub-Agenten keinen Report"
assert_contains_286 "$security_flat_134" 'Kein Rückfall auf eine Prüfung im Sitzungskontext' \
  "#134 AK8/AK14: security-review.md schließt den Rückfall auf eine nicht isolierte Prüfung aus"
assert_contains_286 "$security_flat_134" 'liefert er nichts Verwertbares' \
  "#134 Fehlerszenario: security-review.md behandelt eine leere Rückgabe wie einen Startfehler"

# Rollentrennung: der Prüfkatalog ist die Eingabe des Sub-Agenten, die Ergebnis-Regel gehört ins Zusammenführen.
assert_contains_286 "$security_merge_134" 'keine Kritischen und keine Wichtigen Findings → PASSED, sonst NEEDS_FIXES' \
  "#134 Rollentrennung: security-review.md führt die Ergebnis-Regel im Abschnitt Zusammenführen"
[ -n "$security_catalog_134" ]
assert_true "$?" "#134 Rollentrennung: security-review.md hat den Abschnitt Prüfkatalog"
assert_absent "$security_catalog_134" 'PASSED' "#134 Rollentrennung: der Prüfkatalog (Eingabe des Sub-Agenten) enthält keine Ergebnis-Regel"
assert_absent "$security_catalog_134" 'du übernimmst' "#134 Rollentrennung: der Prüfkatalog richtet sich nicht an den aufrufenden Agenten"

# ── Beide isolierten Skills: Ergebnis-Regeln, Zusammenführen (AK2), Nachprüfung, Abbruch (AK4/AK8/AK14) ──────────────
assert_contains_286 "$review_flat_134" 'keine Kritischen und keine Wichtigen Findings → APPROVED, sonst NEEDS_REWORK' \
  "#134 Ergebnis-Regel: review.md leitet die Empfehlung eindeutig ab (auch bei gar keinen Findings)"
assert_contains_286 "$security_flat_134" 'keine Kritischen und keine Wichtigen Findings → PASSED, sonst NEEDS_FIXES' \
  "#134 Ergebnis-Regel: security-review.md nennt die Regel für das Ergebnis"
for doc_134 in "$REVIEW_134" "$SECURITY_134"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" 'Einen vorhandenen älteren Report gibst du nicht als Ergebnis dieses Laufs aus' \
    "#134 Ergebnis-Regel: $(rel_134 "$doc_134") gibt im Fehlerfall keinen alten Report als aktuell aus"
done

# AK2: der aufrufende Agent legt Dubletten zusammen und begründet die Priorität; Fehlerszenario „fremdes Format“.
assert_contains_286 "$review_merge_134" 'Dubletten zusammenlegen:** jede Fundstelle steht einmal' \
  "#134 AK2: review.md legt Dubletten beim Zusammenführen zusammen (jede Fundstelle einmal)"
assert_contains_286 "$review_merge_134" 'Priorität je Finding begründen' "#134 AK2: review.md begründet die Priorität je Finding"
assert_contains_286 "$review_merge_134" 'gilt die höhere Stufe' "#134 AK2: review.md nimmt bei abweichender Einstufung die höhere Stufe"
assert_contains_286 "$review_merge_134" 'die Überschriften des Reports bleiben unverändert' \
  "#134 Fehlerszenario Format: review.md übersetzt abweichende Rückgaben, die Report-Überschriften bleiben"
assert_contains_286 "$security_merge_134" 'Übertrage die Rückgabe von `factory-security` in das Report-Format unten' \
  "#134 Fehlerszenario Format: security-review.md überträgt die Rückgabe in das Report-Format"

# Lesson „Review-Sub-Agent kann eine falsche Bash-/Shell-Verhaltensbehauptung als ‚empirisch geprüft' ausgeben":
# der Koordinator prüft nach der Rückgabe selbst nach – vor dem Start bleibt er ohne eigene Einschätzung (kein Anchoring).
# Fail-closed: gestrichen wird nur ein widerlegter Fund, ein nicht nachprüfbarer bleibt in seiner Stufe.
for merge_134 in "review.md:$review_merge_134" "security-review.md:$security_merge_134"; do
  assert_contains_286 "${merge_134#*:}" 'prüfst du nach der Rückgabe selbst mit einem minimalen Repro nach' \
    "#134 Nachprüfung: ${merge_134%%:*} lässt den Koordinator Kritisch-/Wichtig-Behauptungen selbst nachprüfen"
  assert_contains_286 "${merge_134#*:}" 'bleibt sie in ihrer Stufe mit dem Vermerk „nicht nachgeprüft“' \
    "#134 Nachprüfung: ${merge_134%%:*} behält nicht nachprüfbare Funde (fail-closed)"
  assert_absent "${merge_134#*:}" 'bestätigt sie sich nicht' "#134 Nachprüfung: ${merge_134%%:*} streicht Funde nicht schon mangels Bestätigung"
done
assert_contains_286 "$security_merge_134" 'Gegenprobe für die Angriffsfläche dieser Task' \
  "#134 Nachprüfung: security-review.md lässt den Koordinator die Gegenprobe selbst fahren"

# AK4/AK8 interaktiv: klare Meldung statt Report; AK14/Fehlerszenario Turn-Budget: ein Engpass ersetzt den isolierten
# Review nicht.
for doc_134 in "$REVIEW_134" "$SECURITY_134"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" '**Interaktiv:** Melde dem Menschen' \
    "#134 AK4/AK8: $(rel_134 "$doc_134") meldet interaktiv dem Menschen, welcher Sub-Agent fehlte"
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" 'auch nicht bei knappem Turn-Budget' \
    "#134 AK14: $(rel_134 "$doc_134") fällt auch bei knappem Turn-Budget nicht auf eine nicht isolierte Prüfung zurück"
done

# ── AK5 und Rollentrennung: Personas ─────────────────────────────────────────────────────────────────────────────────
assert_absent "$persona_flat_134" 'drei Perspektiven einnimmt' "#134 AK5: review-agent.md beschreibt keinen Reviewer mehr, der alle drei Perspektiven einnimmt"
assert_contains_286 "$persona_flat_134" 'Jede Perspektive läuft in einem eigenen Sub-Agenten' \
  "#134 AK5: review-agent.md beschreibt drei getrennt einsetzbare Perspektiven"
for p_134 in 'Perspektive 1: Logik & Korrektheit' 'Perspektive 2: Code-Qualität' 'Perspektive 3: Architektur & Konsistenz'; do
  has_line_134 "$PERSONAS_134/review-agent.md" "### $p_134"
  assert_true "$?" "#134 AK5: review-agent.md hat den Abschnitt '### $p_134'"
done
assert_absent "$persona_flat_134" 'Review-Datei schreiben' "#134 AK5: review-agent.md lässt die Perspektive keinen Report schreiben (das tut der Skill)"

assert_absent "$security_persona_flat_134" 'Pipeline sofort stoppen' "#134 Rollentrennung: security-agent.md stoppt die Pipeline nicht selbst"
assert_contains_286 "$security_persona_flat_134" 'als Blocker an den aufrufenden Skill zurück' \
  "#134 Rollentrennung: security-agent.md gibt Kritisches als Blocker an den Skill zurück"

# ── AK9/AK10 und Delegation: Klasse „delegiert" ──────────────────────────────────────────────────────────────────────
while IFS=: read -r skill_134 persona_134; do
  skill_flat_134="$(flat_or_empty_134 "$COMMANDS_134/$skill_134.md")"
  assert_contains_286 "$skill_flat_134" "Delegiere die Arbeit an einen Sub-Agenten mit der Persona aus \`docs/factory/agents/$persona_134\`" \
    "#134 AK9: $skill_134.md delegiert an einen Sub-Agenten mit der Persona $persona_134"
  assert_contains_286 "$skill_flat_134" 'arbeitest du die Aufgabe selbst ab' \
    "#134 AK10: $skill_134.md arbeitet ohne Sub-Agenten selbst weiter (kein Abbruch)"
  assert_absent "$skill_flat_134" 'Spawne einen spezialisierten' "#134 AK9: $skill_134.md trägt nicht mehr den alten Spawne-Satz"
  # run_skill() ersetzt $ARGUMENTS vorab im Skill-Text – ein wörtlich genannter Platzhalter würde dort zur Task-ID.
  assert_contains_286 "$skill_flat_134" 'Den Platzhalter für die Task-ID in der Skill-Datei ersetzt er durch diese Task-ID' \
    "#134 Delegation: $skill_134.md erklärt den Platzhalter, ohne ihn wörtlich zu nennen (fest im automatischen Lauf)"
  assert_absent "$skill_flat_134" 'steht `$ARGUMENTS` für' "#134 Delegation: $skill_134.md nennt den Platzhalter nicht wörtlich in der Erklärung"
  assert_contains_286 "$skill_flat_134" 'mit der Antwort und dem bisherigen Stand' \
    "#134 Delegation: $skill_134.md startet den Sub-Agenten nach einer Rückfrage mit dem bisherigen Stand neu"
done <<< "$DELEGATED_134"

# ── AK11 (#134) und AK5 (#138): Klasse „in der Session" ──────────────────────────────────────────────────────────────
# Factory-ADR-072 E1: /implement und /bug-fix kommen hinzu. Den Dialog mit dem Menschen als Grund nennen nur
# /requirements und /architecture; /implement und /bug-fix begründen es mit der Sicht auf die TDD-Arbeit (#138 unten).
IN_SESSION_134='requirements:requirements-agent.md
architecture:architect-agent.md
implement:coding-agent.md
bug-fix:coding-agent.md'
while IFS=: read -r skill_134 persona_134; do
  skill_flat_134="$(flat_or_empty_134 "$COMMANDS_134/$skill_134.md")"
  assert_absent "$skill_flat_134" 'Spawne' "#134 AK11: $skill_134.md sagt nicht mehr „Spawne …“"
  assert_contains_286 "$skill_flat_134" "Nimm die Rolle der Persona aus \`docs/factory/agents/$persona_134\` selbst ein" \
    "#134 AK11/#138 AK5: $skill_134.md lässt den Agenten der Session die Rolle selbst einnehmen"
done <<< "$IN_SESSION_134"
for skill_134 in requirements architecture; do
  assert_contains_286 "$(flat_or_empty_134 "$COMMANDS_134/$skill_134.md")" 'Dialog mit dem Menschen' \
    "#134 AK11: $skill_134.md begründet das mit dem Dialog mit dem Menschen"
done

# ── Tool-Grenze über alle Dokumente ──────────────────────────────────────────────────────────────────────────────────
# Die Agent-Definitionen sperren `Edit`/`Write` per Harness; `Bash` (für `git diff` und Testläufe) begrenzt nur der
# Prompt. Jede Stelle, die die Tool-Grenze beschreibt, sagt das mit demselben Satzteil – kein Text verspricht mehr.
TOOL_LIMIT_PHRASE_134='`Bash` begrenzt allein die Anweisung'
for doc_134 in "$ADR_071_134" "$FACTORY_MD_134" "$REVIEW_134" "$SECURITY_134" \
               "$PERSONAS_134/review-agent.md" "$PERSONAS_134/security-agent.md" \
               "$AGENTS_134/factory-review-logik.md" "$AGENTS_134/factory-review-qualitaet.md" \
               "$AGENTS_134/factory-review-architektur.md" "$AGENTS_134/factory-security.md"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" "$TOOL_LIMIT_PHRASE_134" \
    "#134 Tool-Grenze: $(rel_134 "$doc_134") grenzt die Tool-Grenze ehrlich ein (Bash nur per Anweisung lesend)"
done
assert_absent "$adr_flat_134" 'Die Tool-Grenze erzwingt so der Harness, nicht ein Prompt' \
  "#134 Tool-Grenze: ADR-071 behauptet keine vollständige Harness-Tool-Grenze mehr"
assert_absent "$factory_md_flat_134" 'ohne Schreib-Tools' "#134 Tool-Grenze: FACTORY.md verspricht keine Agenten „ohne Schreib-Tools“"
assert_absent "$review_flat_134" 'Kein Sub-Agent ändert Dateien' "#134 Tool-Grenze: review.md verspricht nicht, dass kein Sub-Agent Dateien ändern kann"
assert_contains_286 "$adr_flat_134" '`gh pr merge`' "#134 Tool-Grenze: ADR-071 nennt die freigegebenen gh-Befehle der Restlücke"

# ── Anchoring über Diff und Task-Datei ───────────────────────────────────────────────────────────────────────────────
# Committete Reports stehen im Diff; der Diff-Befehl schließt sie deshalb aus. Auch die Task-Datei bleibt draußen: ihr
# Abschnitt `## Review-Findings` fasst die Vorrunden zusammen (sie kommt als Pfad mit).
DIFF_CMD_134="git diff origin/main...HEAD -- . ':(exclude)tasks/review-*.md' ':(exclude)tasks/security-*.md' ':(exclude)tasks/task-*.md'"
for doc_134 in "$REVIEW_134" "$SECURITY_134" "$ADR_071_134" \
               "$AGENTS_134/factory-review-logik.md" "$AGENTS_134/factory-review-qualitaet.md" \
               "$AGENTS_134/factory-review-architektur.md" "$AGENTS_134/factory-security.md"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" "$DIFF_CMD_134" \
    "#134 Anchoring: $(rel_134 "$doc_134") gibt den Diff ohne Reports der Vorrunde und ohne Task-Datei vor"
done
assert_contains_286 "$adr_flat_134" 'Report der Vorrunde' "#134 Anchoring: ADR-071 D3 schließt den Report der Vorrunde als Eingabe aus"
assert_contains_286 "$adr_flat_134" '## Review-Findings' "#134 Anchoring: ADR-071 D3 schließt den Abschnitt Review-Findings der Task-Datei als Eingabe aus"

# ── AK12 und Doku: FACTORY.md, ADR-071, ADR-Index, OPERATING.md, kleinfunde.md ───────────────────────────────────────
# Zuordnung nach Factory-ADR-072 E1 (Implementierung in der Session, Testing unabhängig).
ROLE_CLASSES_134='Requirements:in der Session
Architektur:in der Session
Implementierung:in der Session
Review:isoliert
Security:isoliert
Testing:unabhängig
Refactoring:delegiert'
while IFS=: read -r role_134 class_134; do
  grep -qE "^\| ${role_134} +\|.*\| ${class_134} +\|" "$FACTORY_MD_134" 2>/dev/null
  assert_exit 0 "$?" "#134 AK12: FACTORY.md → Agent-Rollen führt $role_134 in der Klasse „${class_134}“"
done <<< "$ROLE_CLASSES_134"
assert_contains_286 "$factory_md_flat_134" 'adr/071-skills-in-isolierten-sub-agenten.md' \
  "#134 AK12: FACTORY.md → Agent-Rollen verweist auf Factory-ADR-071"

# ADR-071 ist mit diesem PR umgesetzt; der erledigte Kleinfund zur Agenten-Anzahl ist entfernt.
grep -qE '^Accepted ' "$ADR_071_134" 2>/dev/null
assert_exit 0 "$?" "#134 Doku: ADR-071 steht auf Accepted"
grep -qE '^\| 071 \|.*\| Accepted \|$' "$ROOT_134/docs/factory/adr/README.md" 2>/dev/null
assert_exit 0 "$?" "#134 Doku: ADR-Index führt 071 als Accepted"
assert_absent "$adr_flat_134" '„Spawne …" steht nur noch dort' "#134 Doku: ADR-071 beschreibt den tatsächlichen Skill-Wortlaut"
assert_absent "$adr_flat_134" 'validiert an Task 241' "#134 Doku: ADR-071 verweist qualifiziert auf das Ursprungs-Repo"
assert_contains_286 "$adr_flat_134" 'nicht nachgeprüft' "#134 Nachprüfung: ADR-071 D4 nennt die Regel für nicht nachprüfbare Funde"
assert_absent "$(flat_or_empty_134 "$ROOT_134/docs/factory/kleinfunde.md")" 'widersprechen sich zur Agenten-Anzahl' \
  "#134 Doku: kleinfunde.md enthält den durch AK5 erledigten Kleinfund nicht mehr"
grep -qE '^\| `SUBAGENT_UNAVAILABLE` \|' "$ROOT_134/docs/factory/OPERATING.md" 2>/dev/null
assert_exit 0 "$?" "#134 Doku: OPERATING.md → Interrupts kennt SUBAGENT_UNAVAILABLE"

# ══ Factory-Issue #138 (Factory-ADR-072): /test unabhängig, /implement und /bug-fix in der Session, Perspektive je Fund ══
TEST_SKILL_138="$COMMANDS_134/test.md"
TEST_AGENT_138="$AGENTS_134/factory-test.md"
ADR_072_138="$ROOT_134/docs/factory/adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md"
PIPELINE_138="$ROOT_134/scripts/run-pipeline.sh"
test_flat_138="$(flat_or_empty_134 "$TEST_SKILL_138")"
test_agent_flat_138="$(flat_or_empty_134 "$TEST_AGENT_138")"
adr_072_flat_138="$(flat_or_empty_134 "$ADR_072_138")"
TMP_138="$(mktemp -d)" || { echo "$(basename "$0"): kein Temp-Verzeichnis (fail-closed)" >&2; exit 2; }
test_group_trap "$TMP_138"

echo ""
echo "Factory-Issue #138: Ausführungsklassen nachgeschärft (Factory-ADR-072):"

# ── AK1: Agent-Definition factory-test ───────────────────────────────────────────────────────────────────────────────
[ "$(frontmatter_value_134 "$TEST_AGENT_138" name)" = factory-test ]
assert_true "$?" "#138 AK1: .claude/agents/factory-test.md existiert und trägt name: factory-test"
[ -n "$(frontmatter_value_134 "$TEST_AGENT_138" description)" ]
assert_true "$?" "#138 AK1: factory-test trägt eine description (der Harness wählt den Agenten danach aus)"
agent_tools_writer_138 "$TEST_AGENT_138"
assert_exit 0 "$?" "#138 AK1: factory-test darf lesen und schreiben, aber keine Agenten starten (tools: im Frontmatter)"
assert_contains_286 "$test_agent_flat_138" 'docs/factory/agents/testing-agent.md' "#138 AK1: factory-test verweist auf die Persona testing-agent.md"
assert_contains_286 "$test_agent_flat_138" 'Die Arbeitsschritte stehen in `.claude/commands/test.md` ab „Kontext laden"' \
  "#138 AK1: factory-test arbeitet die Schritte aus test.md ab „Kontext laden“ ab"
assert_contains_286 "$test_agent_flat_138" 'keinen Gesprächsverlauf der aufrufenden Session' \
  "#138 AK1: factory-test hält fest, dass er keinen Gesprächsverlauf der aufrufenden Session kennt"
assert_contains_286 "$test_agent_flat_138" 'keine Einschätzung zur Implementierung oder zu Testlücken' \
  "#138 AK1: factory-test hält fest, dass er keine Einschätzung der Session kennt"
assert_contains_286 "$test_agent_flat_138" "$DIFF_CMD_134" "#138 AK1: factory-test nennt den Diff-Befehl aus Factory-ADR-071 D3"
assert_contains_286 "$test_agent_flat_138" 'änderst du ihn nicht, sondern meldest ihn' \
  "#138 Fehlerszenario: factory-test meldet einen Fehler im Produktionscode, statt ihn zu ändern"
assert_contains_286 "$test_agent_flat_138" 'Du startest keinen weiteren Agenten' \
  "#138 AK1: factory-test startet sich nicht selbst erneut (die Abschnitte vor „Kontext laden“ gelten dem Aufrufer)"
assert_contains_286 "$test_agent_flat_138" 'setzt weder den Nachweis' "#138 AK2: factory-test setzt den Nachweis nicht selbst"
assert_contains_286 "$test_agent_flat_138" 'ein Teilstand ist kein vollständiges Ergebnis' \
  "#138 Fehlerszenario: factory-test gibt einen Teilstand nicht als vollständig zurück"
assert_contains_286 "$test_agent_flat_138" 'löst du keinen Interrupt aus und stellst keine Rückfrage' \
  "#138 AK4: factory-test löst im automatischen Lauf keinen Interrupt selbst aus, er gibt den Punkt zurück"
assert_contains_286 "$test_agent_flat_138" 'ablegen tut sie der Aufrufer' \
  "#138 Fehlerszenario: factory-test meldet Funde außerhalb des Scopes nur, ablegen tut sie der Aufrufer"
testing_persona_flat_138="$(flat_or_empty_134 "$PERSONAS_134/testing-agent.md")"
for doc_138 in "$TEST_AGENT_138" "$PERSONAS_134/testing-agent.md"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_138")" 'dass du keinen Produktionscode änderst, begrenzt allein die Anweisung' \
    "#138 Tool-Grenze: $(rel_134 "$doc_138") sagt ehrlich, dass nur die Anweisung den Produktionscode schützt"
done
assert_absent "$testing_persona_flat_138" 'Kein** Schreibzugriff auf Produktionscode' \
  "#138 Tool-Grenze: testing-agent.md verspricht keinen fehlenden Schreibzugriff auf Produktionscode"
assert_contains_286 "$testing_persona_flat_138" 'Ohne Sub-Agent nimmt die Session die Rolle ein' \
  "#138 AK3: testing-agent.md nennt den Fall ohne Sub-Agent"

# ── AK1: /test startet factory-test ohne Verlauf und ohne Einschätzung ───────────────────────────────────────────────
assert_contains_286 "$test_flat_138" 'Starte den Sub-Agenten `factory-test`' "#138 AK1: test.md startet den Sub-Agenten factory-test"
assert_contains_286 "$test_flat_138" 'nie als Fork dieser Session' "#138 AK1: test.md startet factory-test nie als Fork der Session"
assert_contains_286 "$test_flat_138" "$DIFF_CMD_134" "#138 AK1: test.md gibt den Diff-Befehl aus Factory-ADR-071 D3 mit"
assert_contains_286 "$test_flat_138" 'die Pfade von Spec (falls vorhanden), Task-Datei und `docs/factory/PROJECT-CONTEXT.md`' \
  "#138 AK1: test.md gibt die Pfade von Spec, Task-Datei und PROJECT-CONTEXT.md mit"
assert_contains_286 "$test_flat_138" 'keinen Gesprächsverlauf dieser Session' "#138 AK1: test.md gibt keinen Gesprächsverlauf mit"
assert_contains_286 "$test_flat_138" 'keine Einschätzung zur Implementierung oder zu vorhandenen Testlücken' \
  "#138 AK1: test.md gibt keine Einschätzung zur Implementierung oder zu Testlücken mit"
assert_contains_286 "$test_flat_138" 'auch nicht, wenn du selbst implementiert hast' \
  "#138 Fehlerszenario: test.md untersagt die Zusammenfassung der eigenen Implementierung"
assert_absent "$test_flat_138" 'Delegiere die Arbeit' "#138 AK1: test.md delegiert nicht mehr an einen Standard-Sub-Agenten"
# run_skill() ersetzt den Platzhalter vorab im Skill-Text – ein wörtlich genannter Platzhalter würde dort zur Task-ID.
assert_contains_286 "$test_flat_138" 'den Platzhalter für die Task-ID in der Skill-Datei ersetzt er durch' \
  "#138 AK1: test.md erklärt den Platzhalter, ohne ihn wörtlich zu nennen (fest im automatischen Lauf)"

# ── AK2: Nachweis in der Task-Datei, maschinell prüfbar ──────────────────────────────────────────────────────────────
# Das Prüfmuster steht in Factory-ADR-072 E4. Es trifft die erste Vorlagenzeile, nicht aber die zweite mit dem
# Platzhalter `<Grund>`: unverändert kopiert ist sie kein Nachweis.
NACHWEIS_RE_138='^- Tests: (Sub-Agent factory-test$|nicht unabhängig – [^<].*)'
assert_contains_286 "$adr_072_flat_138" "grep -cE '$NACHWEIS_RE_138'" "#138 AK2: Factory-ADR-072 E4 nennt das Prüfmuster des Nachweises"
for line_138 in '## Testunabhängigkeit' '- Tests: Sub-Agent factory-test' '- Tests: nicht unabhängig – <Grund>'; do
  has_line_134 "$TEST_SKILL_138" "$line_138"
  assert_true "$?" "#138 AK2: test.md-Vorlage trägt die Zeile '$line_138'"
done
[ "$(grep -cE -- "$NACHWEIS_RE_138" "$TEST_SKILL_138" 2>/dev/null)" = 1 ]
assert_true "$?" "#138 AK2: das Prüfmuster trifft in der Vorlage von test.md nur die Form ohne Platzhalter"
printf '## Testunabhängigkeit\n- Tests: Sub-Agent factory-test\n- Tests: nicht unabhängig – kein Agent-Werkzeug\n' > "$TMP_138/mit.md"
printf '## Testunabhängigkeit\n- Tests: Sub-Agent irgendwer\n- Tests: nicht unabhängig – \n- Tests: nicht unabhängig – <Grund>\n' > "$TMP_138/ohne.md"
[ "$(grep -cE -- "$NACHWEIS_RE_138" "$TMP_138/mit.md")" = 2 ] && [ "$(grep -cE -- "$NACHWEIS_RE_138" "$TMP_138/ohne.md")" = 0 ]
assert_true "$?" "#138 AK2: das Prüfmuster erkennt beide Nachweisformen und weist leere, fremde und Platzhalter-Zeilen zurück"
assert_contains_286 "$test_flat_138" 'lege den Abschnitt an, falls er fehlt' "#138 AK2: test.md legt den Nachweis-Abschnitt bei Bedarf an"
assert_contains_286 "$test_flat_138" 'frühere Zeilen bleiben stehen' "#138 AK2: test.md behält die Nachweise früherer Läufe"
assert_contains_286 "$(section_text_134 "$TEST_SKILL_138" '## Output')" 'setzt der aufrufende Agent' \
  "#138 AK2: test.md → Output weist Nachweis und Status-Haken dem aufrufenden Agenten zu"
assert_contains_286 "$test_flat_138" 'der Sub-Agent committet nur seine Tests' "#138 AK2: test.md lässt den Sub-Agenten nur seine Tests committen"
# Fehlerszenario „Teilstand als vollständig“: der Haken hängt an grünen Tests ohne offene Punkte; die offenen Punkte
# gehören dem Aufrufer.
assert_contains_286 "$test_flat_138" 'Den Status-Haken `Tests vollständig` setzt du nur, wenn alles zutrifft: die Tests sind grün, kein Fehler im Produktionscode ist gemeldet, keine Rückfrage ist offen, kein Interrupt ist ausgelöst' \
  "#138 Fehlerszenario: test.md setzt den Haken nur bei grünen Tests ohne Produktionsfehler, Rückfrage oder Interrupt"
assert_contains_286 "$test_flat_138" 'die Coverage-Schwelle ist erreicht und der Sub-Agent hat die Aufgabe als abgeschlossen gemeldet' \
  "#138 Fehlerszenario: test.md setzt den Haken nur mit erreichter Coverage und abgeschlossener Aufgabe"
assert_contains_286 "$test_flat_138" 'Prüfe mit `git status --porcelain`, ob die Implementierung committet ist' \
  "#138 AK1: test.md prüft vor dem Start auf eine uncommittete Implementierung"
assert_contains_286 "$test_flat_138" 'Committe sie in diesem Fall zuerst über `bash scripts/factory-commit.sh' \
  "#138 AK1: test.md committet die Implementierung vor dem Start über factory-commit.sh"
assert_contains_286 "$(section_text_134 "$TEST_SKILL_138" '## Regeln')" 'Der aufrufende Agent eskaliert sofort' \
  "#138 AK4: test.md → Regeln weist die Eskalation dem Aufrufer zu"
assert_contains_286 "$(section_text_134 "$TEST_SKILL_138" '## Regeln')" 'er gibt den Punkt in seiner Rückgabe zurück' \
  "#138 AK4: test.md → Regeln lässt factory-test den Punkt nur zurückgeben"
assert_contains_286 "$(section_text_134 "$TEST_SKILL_138" '## Automatischer Lauf – Interrupt statt Rückfrage')" 'diese Regel richtet sich an dich als aufrufenden Agenten' \
  "#138 AK4: test.md → Automatischer Lauf richtet das Rückfrage-Verbot an den Aufrufer"
assert_contains_286 "$test_flat_138" 'Der Nachweis gehört zu jedem Lauf, auch zu einem unvollständigen' \
  "#138 AK2: test.md trägt den Nachweis auch für einen unvollständigen Lauf ein"
assert_contains_286 "$test_flat_138" 'Ablegen tut ihn der aufrufende Agent, der Sub-Agent meldet ihn nur in seiner Rückgabe' \
  "#138 Fehlerszenario: test.md weist die Ablage von Funden außerhalb des Scopes dem Aufrufer zu"
assert_contains_286 "$(section_text_134 "$TEST_SKILL_138" '## Automatischer Lauf – Interrupt statt Rückfrage')" 'Den Interrupt löst der aufrufende Agent aus.' \
  "#138 AK4: test.md → Automatischer Lauf legt fest, dass der Aufrufer den Interrupt auslöst"

# ── AK3/AK4: ohne Sub-Agent mit Vermerk, Rückfragen per Neustart ─────────────────────────────────────────────────────
assert_contains_286 "$test_flat_138" 'arbeitest du die Aufgabe selbst ab – mit derselben Persona, ohne Abbruch und ohne Interrupt' \
  "#138 AK3: test.md arbeitet ohne Sub-Agenten selbst weiter (kein Abbruch, kein Interrupt)"
assert_contains_286 "$test_flat_138" 'gibst seinen Teilstand nicht als vollständig aus' \
  "#138 Fehlerszenario: test.md gibt einen Teilstand des Sub-Agenten nicht als vollständig aus"
assert_contains_286 "$test_flat_138" 'mit Frage, Antwort und bisherigem Stand' "#138 AK4: test.md startet nach einer Rückfrage mit Frage, Antwort und Stand neu"
assert_contains_286 "$test_flat_138" 'weiterhin ohne Implementierungsverlauf' "#138 AK4: test.md gibt auch beim Neustart keinen Implementierungsverlauf mit"
assert_contains_286 "$test_flat_138" 'unter `FACTORY_RUN_MODE=AUTOMATIC` gilt stattdessen der Interrupt' "#138 AK4: test.md behält im automatischen Lauf den Interrupt"
assert_contains_286 "$test_flat_138" 'raise-interrupt.sh $ARGUMENTS' "#138 AK4: test.md nennt den Interrupt-Aufruf weiterhin"

# ── AK5/AK6: /implement und /bug-fix in der Session ─────────────────────────────────────────────────────────────────
for skill_138 in implement bug-fix; do
  skill_flat_138="$(flat_or_empty_134 "$COMMANDS_134/$skill_138.md")"
  assert_absent "$skill_flat_138" 'Delegiere' "#138 AK5: $skill_138.md delegiert nicht mehr"
  assert_absent "$skill_flat_138" 'Sub-Agenten mit der Persona' "#138 AK5: $skill_138.md startet keinen Persona-Sub-Agenten mehr"
  assert_contains_286 "$skill_flat_138" 'damit die TDD-Arbeit ungebrochen in deiner Sicht bleibt' \
    "#138 AK5: $skill_138.md begründet die Klasse mit der ungebrochenen Sicht auf die TDD-Arbeit"
  assert_contains_286 "$skill_flat_138" 'adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md' "#138 AK5: $skill_138.md verweist auf Factory-ADR-072"
  assert_contains_286 "$skill_flat_138" 'Die Klasse setzt keinen anwesenden Menschen voraus' \
    "#138 AK6: $skill_138.md setzt keinen anwesenden Menschen voraus"
  assert_contains_286 "$skill_flat_138" 'raise-interrupt.sh $ARGUMENTS' "#138 AK6: $skill_138.md behält den Interrupt im automatischen Lauf"
done

# ── AK7/AK8: Perspektive je Finding im Review-Report ────────────────────────────────────────────────────────────────
# Mehrere Perspektiven in fester Reihenfolge ohne Wiederholung: je Kombination genau eine Schreibweise (#140 zählt sie).
PERSPECTIVE_RE_138='^- \[[ x]\] \[(koordinator|logik(, qualitaet)?(, architektur)?|qualitaet(, architektur)?|architektur)\] '
for section_138 in '## Kritische Findings (müssen behoben werden)' '## Wichtige Findings (sollten behoben werden)' '## Nitpicks (optional)'; do
  assert_contains_286 "$(section_text_134 "$REVIEW_134" "$section_138")" '- [ ] [<perspektive>] `Datei:Zeile` – Beschreibung' \
    "#138 AK7: review.md-Vorlage nennt unter '$section_138' die Perspektive direkt nach der Checkbox"
done
assert_absent "$review_flat_134" '- [ ] [Datei:Zeile]' "#138 AK7: review.md-Vorlage hat keine Finding-Zeile ohne Perspektive mehr"
assert_contains_286 "$review_flat_134" "$PERSPECTIVE_RE_138" "#138 AK7: review.md nennt das Prüfmuster der Perspektiven-Angabe"
assert_contains_286 "$review_merge_134" 'direkt nach der Checkbox' "#138 AK7: review.md → Zusammenführen setzt die Perspektive direkt nach der Checkbox"
assert_contains_286 "$review_merge_134" '`logik`, `qualitaet`, `architektur`' "#138 AK7: review.md nennt die erlaubten Perspektiven"
assert_contains_286 "$review_merge_134" '`[logik, architektur]`' "#138 AK7: review.md nennt bei zusammengelegten Dubletten alle Perspektiven"
assert_contains_286 "$review_merge_134" '`koordinator`' "#138 Fehlerszenario: review.md weist eigene Funde des Koordinators als solche aus"
assert_contains_286 "$review_merge_134" 'nie zusammen mit einer Perspektive' "#138 Fehlerszenario: review.md mischt koordinator nicht mit Perspektiven"
assert_contains_286 "$review_merge_134" 'in dieser Reihenfolge und ohne Wiederholung' "#138 AK7: review.md legt Reihenfolge und Wiederholungsfreiheit fest"
printf -- '- [ ] [logik] `a.sh:1` – x\n- [x] [logik, architektur] `a.sh:2` – y\n- [ ] [koordinator] `a.sh:3` – z\n- [ ] [logik, qualitaet, architektur] `a.sh:4` – w\n' > "$TMP_138/gut.md"
printf -- '- [ ] `a.sh:1` – x\n- [ ] [koordinator, logik] `a.sh:2` – y\n- [ ] [Logik] `a.sh:3` – z\n- [ ] [logik,qualitaet] `a.sh:4` – w\n- [ ] [architektur, logik] `a.sh:5` – v\n- [ ] [logik, logik] `a.sh:6` – u\n' > "$TMP_138/schlecht.md"
[ "$(grep -cE -- "$PERSPECTIVE_RE_138" "$TMP_138/gut.md")" = 4 ] && [ "$(grep -cE -- "$PERSPECTIVE_RE_138" "$TMP_138/schlecht.md")" = 0 ]
assert_true "$?" "#138 AK7: das Prüfmuster erkennt gültige Perspektiven-Angaben und weist ungültige zurück"

# AK8 als Verhaltenstest: derselbe Report mit und ohne Angabe ergibt dieselbe Zählung (count_section_items aus
# run-pipeline.sh, nicht dupliziert). Das Verdict liest report_verdict allein unter `## Empfehlung`, das beide Fixtures
# gleich setzen; sein Vergleich belegt nur, dass die Angabe das Parsen des Reports nicht stört – aussagekräftig ist die
# Zählung.
printf 'f() {\n  echo a\n}  # Ende\necho TOP-LEVEL\ng() {\n  :\n}\n' > "$TMP_138/ohne-ende.sh"
! shell_function_138 "$TMP_138/ohne-ende.sh" f > /dev/null
assert_true "$?" "#138 AK8: die Extraktion verweigert eine Funktion ohne erkennbares Ende (kein Top-Level-Code im Test)"
COUNT_FN_FILE_138="$TMP_138/count-section-items.sh"
shell_function_138 "$PIPELINE_138" count_section_items > "$COUNT_FN_FILE_138"
assert_true "$?" "#138 AK8: count_section_items ist aus run-pipeline.sh extrahierbar"
# review_counts_138 <task-id> – „<kritisch> <wichtig> <verdict>" für $TMP_138/tasks/review-<task-id>.md
review_counts_138() {
  local file="$TMP_138/tasks/review-$1.md"
  (
    # shellcheck source=/dev/null
    source "$COUNT_FN_FILE_138" && source "$ROOT_134/scripts/lib/report-verdict.sh" || exit 1
    printf '%s %s %s' "$(count_section_items "$file" '## Kritische Findings' '## Wichtige Findings')" \
      "$(count_section_items "$file" '## Wichtige Findings' '## Nitpicks')" "$(report_verdict review "$1" "$TMP_138/tasks")"
  )
}
# write_review_138 <task-id> <präfix-kritisch> <präfix-wichtig> <präfix-nitpick> – Fixture-Report mit 2 Kritischen,
# 1 Wichtigen Finding und 1 Nitpick
write_review_138() {
  printf '# Review: Task %s\n\n## Isolation\n- Perspektive logik: Sub-Agent factory-review-logik\n\n' "$1"
  printf '## Kritische Findings (müssen behoben werden)\n- [ ] %s`a.sh:1` – x – y\n- [ ] %s`a.sh:2` – x – y\n\n' "$2" "$2"
  printf '## Wichtige Findings (sollten behoben werden)\n- [ ] %s`a.sh:3` – x\n\n' "$3"
  printf '## Nitpicks (optional)\n- [ ] %s`a.sh:4` – x\n\n## Positives\n- gut\n\n## Empfehlung\nNEEDS_REWORK\n' "$4"
}
mkdir -p "$TMP_138/tasks"
write_review_138 1 '' '' '' > "$TMP_138/tasks/review-1.md"
write_review_138 2 '[logik, architektur] ' '[koordinator] ' '[qualitaet] ' > "$TMP_138/tasks/review-2.md"
counts_without_138="$(review_counts_138 1)"; counts_with_138="$(review_counts_138 2)"
[ "$counts_without_138" = '2 1 NEEDS_REWORK' ]
assert_true "$?" "#138 AK8: Referenz ohne Perspektiven-Angabe zählt 2 Kritische, 1 Wichtiges, Verdict NEEDS_REWORK (war: $counts_without_138)"
[ "$counts_with_138" = "$counts_without_138" ]
assert_true "$?" "#138 AK8: mit Perspektiven-Angabe bleiben Zählung und Verdict gleich (war: $counts_with_138)"

# ── AK9: dieselbe Klasse in ADR-072, FACTORY.md, Skills und Personas ─────────────────────────────────────────────────
# skill:klasse – die Tabelle in Factory-ADR-072 E1 und der Klassenname im Skill-Text müssen übereinstimmen.
SKILL_CLASSES_138='review:isoliert
security-review:isoliert
test:unabhängig
refactor:delegiert
requirements:in der Session
architecture:in der Session
implement:in der Session
bug-fix:in der Session'
while IFS=: read -r skill_138 class_138; do
  row_138="$(grep -E "^\| \*\*${class_138}\*\* \|" "$ADR_072_138" 2>/dev/null)"
  grep_in "$row_138" -qF -- "\`$skill_138\`"
  assert_exit 0 "$?" "#138 AK9: Factory-ADR-072 E1 führt $skill_138 in der Klasse „${class_138}“"
  assert_contains_286 "$(flat_or_empty_134 "$COMMANDS_134/$skill_138.md")" "Klasse „${class_138}\"" \
    "#138 AK9: $skill_138.md nennt die Klasse „${class_138}“"
done <<< "$SKILL_CLASSES_138"
assert_contains_286 "$factory_md_flat_134" '`.claude/agents/factory-review-*.md` bzw. `factory-security.md`' \
  "#138 AK9: FACTORY.md nennt die isolierten Definitionen ausdrücklich, nicht über das Präfix factory-"
assert_contains_286 "$adr_072_flat_138" 'an der Liste der isolierten Agenten fest' \
  "#138 Doku: ADR-072 E2 macht die Grenze aus #136 nicht am Präfix fest"
assert_contains_286 "$factory_md_flat_134" '**unabhängig** =' "#138 AK9: FACTORY.md → Agent-Rollen erklärt die Klasse „unabhängig“"
assert_contains_286 "$factory_md_flat_134" 'adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md' "#138 AK9: FACTORY.md → Agent-Rollen verweist auf Factory-ADR-072"
assert_contains_286 "$testing_persona_flat_138" 'Klasse „unabhängig"' \
  "#138 AK9: testing-agent.md nennt die Klasse „unabhängig“"
assert_contains_286 "$testing_persona_flat_138" '`factory-test`' "#138 AK9: testing-agent.md nennt die Agent-Definition factory-test"
assert_contains_286 "$(flat_or_empty_134 "$PERSONAS_134/coding-agent.md")" 'Klasse „in der Session"' \
  "#138 AK9: coding-agent.md nennt die Klasse „in der Session“"
grep -qE '^Accepted ' "$ADR_072_138" 2>/dev/null
assert_exit 0 "$?" "#138 Doku: ADR-072 steht auf Accepted"
grep -qE '^\| 072 \|.*\| Accepted \|$' "$ROOT_134/docs/factory/adr/README.md" 2>/dev/null
assert_exit 0 "$?" "#138 Doku: ADR-Index führt 072 als Accepted"
assert_contains_286 "$adr_flat_134" 'Teilweise geändert durch [Factory-ADR-072]' "#138 Doku: ADR-071 verweist auf Factory-ADR-072"
assert_contains_286 "$adr_flat_134" 'Zuordnung abgelöst durch [Factory-ADR-072]' "#138 Doku: ADR-071 D1 verweist auf die neue Zuordnung"

# ── AK10: gleiche Modelle, Folge-Issue ───────────────────────────────────────────────────────────────────────────────
assert_contains_286 "$adr_072_flat_138" 'Gleiche Modelle für alle Review-Perspektiven, vorerst' "#138 AK10: ADR-072 begründet gleiche Modelle (E6)"
assert_contains_286 "$adr_072_flat_138" 'Neu entschieden wird nach der Auswertung in #140' "#138 AK10: ADR-072 verweist auf das Folge-Issue #140"
for name_138 in factory-review-logik factory-review-qualitaet factory-review-architektur factory-security factory-test; do
  without_model_138 "$AGENTS_134/$name_138.md"
  assert_exit 0 "$?" "#138 AK10: $name_138 setzt kein festes model: (das Tier des Laufs gilt)"
done

test_group_finish; exit $?
