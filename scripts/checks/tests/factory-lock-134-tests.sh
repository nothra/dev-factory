#!/usr/bin/env bash
# factory-lock-134-tests.sh – Testgruppe Factory-Issue #134: Skills führen ihre Agenten-Rollen in Sub-Agenten aus
# (Factory-ADR-071). Guards an den Skill-, Persona- und Agent-Definitions-Texten:
#   isoliert      – /review (drei Perspektiven) und /security-review in eigenen Agent-Definitionen, fail-closed, Nachweis
#   delegiert     – /implement, /bug-fix, /test, /refactor geben die Arbeit an einen Persona-Sub-Agenten ab
#   in der Session – /requirements, /architecture nehmen die Rolle selbst ein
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

# section_before_134 <datei> <früher> <später> – 0, wenn beide Zeilen existieren und <früher> vor <später> steht
section_before_134() {
  local early late
  early="$(line_of_134 "$1" "$2")"; late="$(line_of_134 "$1" "$3")"
  [ -n "$early" ] && [ -n "$late" ] && [ "$early" -lt "$late" ]
}

# agent_tools_ok_134 <datei> – 0, wenn das Frontmatter eine Tool-Liste trägt, die lesen darf und weder schreibt noch
# Agenten startet. Ohne `tools:` erbt ein Sub-Agent alle Werkzeuge – das zählt als Verstoß (Factory-ADR-071 D2).
agent_tools_ok_134() {
  local tools
  tools="$(frontmatter_value_134 "$1" tools)" || return 1
  [ -n "$tools" ] || return 1
  grep -qE '(^|[ ,])Read([ ,]|$)' <<< "$tools" || return 1
  ! grep -qE '(^|[ ,])(Edit|Write|MultiEdit|NotebookEdit|Agent|Task)([ ,(]|$)' <<< "$tools"
}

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
  assert_true "$([ "$(frontmatter_value_134 "$def_134" name)" = "$name_134" ]; echo $?)" \
    "#134 D2: .claude/agents/$name_134.md existiert und trägt name: $name_134"
  assert_true "$([ -n "$(frontmatter_value_134 "$def_134" description)" ]; echo $?)" \
    "#134 D2: $name_134 trägt eine description (der Harness wählt den Agenten danach aus)"
  agent_tools_ok_134 "$def_134"
  assert_exit 0 "$?" "#134 D2: $name_134 darf lesen, aber weder schreiben noch Agenten starten (tools: im Frontmatter)"
  def_flat_134="$(flat_or_empty_134 "$def_134")"
  assert_contains_286 "$def_flat_134" "docs/factory/agents/$persona_134" "#134 D2: $name_134 verweist auf die Persona $persona_134"
  if [ -n "$section_134" ]; then
    assert_contains_286 "$def_flat_134" "$section_134" "#134 D2: $name_134 verweist auf den Persona-Abschnitt „$section_134“"
  fi
  assert_contains_286 "$def_flat_134" 'keinen Gesprächsverlauf der aufrufenden Session' \
    "#134 D2: $name_134 hält fest, dass er keinen Gesprächsverlauf der aufrufenden Session kennt"
done <<< "$ISOLATED_AGENTS_134"

# ── AK1/AK3/AK4: /review ─────────────────────────────────────────────────────────────────────────────────────────────
REVIEW_134="$COMMANDS_134/review.md"
review_flat_134="$(flat_or_empty_134 "$REVIEW_134")"
for name_134 in factory-review-logik factory-review-qualitaet factory-review-architektur; do
  assert_contains_286 "$review_flat_134" "\`$name_134\`" "#134 AK1: review.md startet den Sub-Agenten $name_134"
done
assert_contains_286 "$review_flat_134" 'in einer einzigen Nachricht' "#134 AK1: review.md startet die drei Perspektiven parallel (D3)"
assert_contains_286 "$review_flat_134" 'keine Findings oder Einschätzungen einer anderen Perspektive' \
  "#134 AK1: review.md gibt keiner Perspektive die Findings einer anderen mit"
assert_contains_286 "$review_flat_134" 'keinen Gesprächsverlauf dieser Session' "#134 AK1: review.md gibt den Perspektiven keinen Gesprächsverlauf mit"
assert_absent "$review_flat_134" 'sequenziell' "#134 AK1: review.md spricht nicht mehr von sequenziellen Review-Runden"

for line_134 in '- Perspektive logik: Sub-Agent factory-review-logik' \
                '- Perspektive qualitaet: Sub-Agent factory-review-qualitaet' \
                '- Perspektive architektur: Sub-Agent factory-review-architektur'; do
  assert_true "$([ -n "$(line_of_134 "$REVIEW_134" "$line_134")" ]; echo $?)" "#134 AK3: review.md-Report-Vorlage trägt die Nachweiszeile '$line_134'"
done
section_before_134 "$REVIEW_134" '## Isolation' '## Kritische Findings (müssen behoben werden)'
assert_exit 0 "$?" "#134 AK3: review.md-Report-Vorlage hat ## Isolation vor den ausgewerteten Abschnitten (D4)"

assert_contains_286 "$review_flat_134" 'raise-interrupt.sh $ARGUMENTS SUBAGENT_UNAVAILABLE' \
  "#134 AK4: review.md eskaliert unter FACTORY_STAGE=3 über einen SUBAGENT_UNAVAILABLE-Interrupt"
assert_contains_286 "$review_flat_134" 'schreibst du keinen Review-Report' "#134 AK4: review.md schreibt ohne Sub-Agenten keinen Report"
assert_contains_286 "$review_flat_134" 'Kein Rückfall auf einen Review im Sitzungskontext' \
  "#134 AK4/AK14: review.md schließt den Rückfall auf einen nicht isolierten Review aus"

# ── AK5: Persona review-agent.md ─────────────────────────────────────────────────────────────────────────────────────
persona_flat_134="$(flat_or_empty_134 "$PERSONAS_134/review-agent.md")"
assert_absent "$persona_flat_134" 'drei Perspektiven einnimmt' "#134 AK5: review-agent.md beschreibt keinen Reviewer mehr, der alle drei Perspektiven einnimmt"
assert_contains_286 "$persona_flat_134" 'Jede Perspektive läuft in einem eigenen Sub-Agenten' \
  "#134 AK5: review-agent.md beschreibt drei getrennt einsetzbare Perspektiven"
for p_134 in 'Perspektive 1: Logik & Korrektheit' 'Perspektive 2: Code-Qualität' 'Perspektive 3: Architektur & Konsistenz'; do
  assert_true "$([ -n "$(line_of_134 "$PERSONAS_134/review-agent.md" "### $p_134")" ]; echo $?)" "#134 AK5: review-agent.md hat den Abschnitt '### $p_134'"
done
assert_absent "$persona_flat_134" 'Review-Datei schreiben' "#134 AK5: review-agent.md lässt die Perspektive keinen Report schreiben (das tut der Skill)"

# ── AK6/AK7/AK8: /security-review ────────────────────────────────────────────────────────────────────────────────────
SECURITY_134="$COMMANDS_134/security-review.md"
security_flat_134="$(flat_or_empty_134 "$SECURITY_134")"
assert_contains_286 "$security_flat_134" '`factory-security`' "#134 AK6: security-review.md startet den Sub-Agenten factory-security"
assert_contains_286 "$security_flat_134" 'keinen Gesprächsverlauf dieser Session' "#134 AK6: security-review.md gibt dem Sub-Agenten keinen Gesprächsverlauf mit"
assert_true "$([ -n "$(line_of_134 "$SECURITY_134" '- Perspektive security: Sub-Agent factory-security')" ]; echo $?)" \
  "#134 AK7: security-review.md-Report-Vorlage trägt die Nachweiszeile"
section_before_134 "$SECURITY_134" '## Isolation' '## Kritische Findings (Blocker)'
assert_exit 0 "$?" "#134 AK7: security-review.md-Report-Vorlage hat ## Isolation vor den ausgewerteten Abschnitten (D4)"
assert_contains_286 "$security_flat_134" 'raise-interrupt.sh $ARGUMENTS SUBAGENT_UNAVAILABLE' \
  "#134 AK8: security-review.md eskaliert unter FACTORY_STAGE=3 über einen SUBAGENT_UNAVAILABLE-Interrupt"
assert_contains_286 "$security_flat_134" 'schreibst du keinen Security-Report' "#134 AK8: security-review.md schreibt ohne Sub-Agenten keinen Report"
assert_contains_286 "$security_flat_134" 'Kein Rückfall auf eine Prüfung im Sitzungskontext' \
  "#134 AK8/AK14: security-review.md schließt den Rückfall auf eine nicht isolierte Prüfung aus"

# ── AK9/AK10: Klasse „delegiert" ─────────────────────────────────────────────────────────────────────────────────────
DELEGATED_134='implement:coding-agent.md
bug-fix:coding-agent.md
test:testing-agent.md
refactor:refactor-agent.md'
while IFS=: read -r skill_134 persona_134; do
  skill_flat_134="$(flat_or_empty_134 "$COMMANDS_134/$skill_134.md")"
  assert_contains_286 "$skill_flat_134" "Delegiere die Arbeit an einen Sub-Agenten mit der Persona aus \`docs/factory/agents/$persona_134\`" \
    "#134 AK9: $skill_134.md delegiert an einen Sub-Agenten mit der Persona $persona_134"
  assert_contains_286 "$skill_flat_134" 'arbeitest du die Aufgabe selbst ab' \
    "#134 AK10: $skill_134.md arbeitet ohne Sub-Agenten selbst weiter (kein Abbruch)"
  assert_absent "$skill_flat_134" 'Spawne einen spezialisierten' "#134 AK9: $skill_134.md trägt nicht mehr den alten Spawne-Satz"
done <<< "$DELEGATED_134"

# ── AK11: Klasse „in der Session" ────────────────────────────────────────────────────────────────────────────────────
IN_SESSION_134='requirements:requirements-agent.md
architecture:architect-agent.md'
while IFS=: read -r skill_134 persona_134; do
  skill_flat_134="$(flat_or_empty_134 "$COMMANDS_134/$skill_134.md")"
  assert_absent "$skill_flat_134" 'Spawne' "#134 AK11: $skill_134.md sagt nicht mehr „Spawne …“"
  assert_contains_286 "$skill_flat_134" "Nimm die Rolle der Persona aus \`docs/factory/agents/$persona_134\` selbst ein" \
    "#134 AK11: $skill_134.md lässt den Agenten der Session die Rolle selbst einnehmen"
  assert_contains_286 "$skill_flat_134" 'Dialog mit dem Menschen' "#134 AK11: $skill_134.md begründet das mit dem Dialog mit dem Menschen"
done <<< "$IN_SESSION_134"

# ── AK12: FACTORY.md → „Agent-Rollen" nennt die Klasse je Rolle ──────────────────────────────────────────────────────
FACTORY_MD_134="$ROOT_134/docs/factory/FACTORY.md"
ROLE_CLASSES_134='Requirements:in der Session
Architektur:in der Session
Implementierung:delegiert
Review:isoliert
Security:isoliert
Testing:delegiert
Refactoring:delegiert'
while IFS=: read -r role_134 class_134; do
  grep -qE "^\| ${role_134} +\|.*\| ${class_134} +\|" "$FACTORY_MD_134" 2>/dev/null
  assert_exit 0 "$?" "#134 AK12: FACTORY.md → Agent-Rollen führt $role_134 in der Klasse „$class_134“"
done <<< "$ROLE_CLASSES_134"
assert_contains_286 "$(flat_or_empty_134 "$FACTORY_MD_134")" 'adr/071-skills-in-isolierten-sub-agenten.md' \
  "#134 AK12: FACTORY.md → Agent-Rollen verweist auf Factory-ADR-071"

# ── Tool-Grenze, Anchoring über alte Reports, Ergebnis-Regeln, Delegation ────────────────
# Die Agent-Definitionen sperren `Edit`/`Write` per Harness; `Bash` (für `git diff` und Testläufe) begrenzt nur der
# Prompt. Jede Stelle, die die Tool-Grenze beschreibt, sagt das mit demselben Satzteil – kein Text verspricht mehr.
TOOL_LIMIT_PHRASE_134='`Bash` begrenzt allein die Anweisung'
ADR_071_134="$ROOT_134/docs/factory/adr/071-skills-in-isolierten-sub-agenten.md"
for doc_134 in "$ADR_071_134" "$FACTORY_MD_134" "$REVIEW_134" "$SECURITY_134" \
               "$PERSONAS_134/review-agent.md" "$PERSONAS_134/security-agent.md" \
               "$AGENTS_134/factory-review-logik.md" "$AGENTS_134/factory-review-qualitaet.md" \
               "$AGENTS_134/factory-review-architektur.md" "$AGENTS_134/factory-security.md"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" "$TOOL_LIMIT_PHRASE_134" \
    "#134 Tool-Grenze: ${doc_134#"$ROOT_134"/} grenzt die Tool-Grenze ehrlich ein (Bash nur per Anweisung lesend)"
done
adr_flat_134="$(flat_or_empty_134 "$ADR_071_134")"
assert_absent "$adr_flat_134" 'Die Tool-Grenze erzwingt so der Harness, nicht ein Prompt' \
  "#134 Tool-Grenze: ADR-071 behauptet keine vollständige Harness-Tool-Grenze mehr"
assert_absent "$(flat_or_empty_134 "$FACTORY_MD_134")" 'ohne Schreib-Tools' "#134 Tool-Grenze: FACTORY.md verspricht keine Agenten „ohne Schreib-Tools“"
assert_absent "$review_flat_134" 'Kein Sub-Agent ändert Dateien' "#134 Tool-Grenze: review.md verspricht nicht, dass kein Sub-Agent Dateien ändern kann"

# Kein Anchoring über Rework-Runden: ein Report der Vorrunde liegt im Repo und darf keiner Perspektive als Eingabe dienen.
for name_134 in factory-review-logik factory-review-qualitaet factory-review-architektur factory-security; do
  def_flat_134="$(flat_or_empty_134 "$AGENTS_134/$name_134.md")"
  assert_contains_286 "$def_flat_134" 'Einen vorhandenen Report `tasks/review-<id>.md` oder `tasks/security-<id>.md` liest du nicht' \
    "#134 Anchoring: $name_134 liest keinen Report einer Vorrunde (kein Anchoring)"
  assert_absent "$def_flat_134" '`git show`' "#134 Tool-Grenze: $name_134 nennt kein git show (nicht in der Allow-Liste von .claude/settings.json)"
done
assert_contains_286 "$adr_flat_134" 'Report der Vorrunde' "#134 Anchoring: ADR-071 D3 schließt den Report der Vorrunde als Eingabe aus"

# ADR-071 ist mit diesem PR umgesetzt; der erledigte Kleinfund zur Agenten-Anzahl ist entfernt.
grep -qE '^Accepted ' "$ADR_071_134" 2>/dev/null
assert_exit 0 "$?" "#134 Doku: ADR-071 steht auf Accepted"
grep -qE '^\| 071 \|.*\| Accepted \|$' "$ROOT_134/docs/factory/adr/README.md" 2>/dev/null
assert_exit 0 "$?" "#134 Doku: ADR-Index führt 071 als Accepted"
assert_absent "$(flat_or_empty_134 "$ROOT_134/docs/factory/kleinfunde.md")" 'widersprechen sich zur Agenten-Anzahl' \
  "#134 Doku: kleinfunde.md enthält den durch AK5 erledigten Kleinfund nicht mehr"

# Eindeutige Ergebnis-Regeln für beide isolierten Skills.
assert_contains_286 "$review_flat_134" 'keine Kritischen und keine Wichtigen Findings → APPROVED, sonst NEEDS_REWORK' \
  "#134 Ergebnis-Regel: review.md leitet die Empfehlung eindeutig ab (auch bei gar keinen Findings)"
assert_contains_286 "$security_flat_134" 'keine Kritischen und keine Wichtigen Findings → PASSED, sonst NEEDS_FIXES' \
  "#134 Ergebnis-Regel: security-review.md nennt die Regel für das Ergebnis"

# Delegierte Skills: $ARGUMENTS erklärt, Neustart nach Rückfrage mit bisherigem Stand.
while IFS=: read -r skill_134 _; do
  skill_flat_134="$(flat_or_empty_134 "$COMMANDS_134/$skill_134.md")"
  # run_skill() ersetzt $ARGUMENTS vorab im Skill-Text – ein wörtlich genannter Platzhalter würde dort zur Task-ID.
  assert_contains_286 "$skill_flat_134" 'Den Platzhalter für die Task-ID in der Skill-Datei ersetzt er durch diese Task-ID' \
    "#134 Delegation: $skill_134.md erklärt den Platzhalter, ohne ihn wörtlich zu nennen (Stage-3-fest)"
  assert_absent "$skill_flat_134" 'steht `$ARGUMENTS` für' "#134 Delegation: $skill_134.md nennt den Platzhalter nicht wörtlich in der Erklärung"
  assert_contains_286 "$skill_flat_134" 'mit der Antwort und dem bisherigen Stand' \
    "#134 Delegation: $skill_134.md startet den Sub-Agenten nach einer Rückfrage mit dem bisherigen Stand neu"
done <<< "$DELEGATED_134"

# ── Anchoring über Diff und Task-Datei, eigenes Arbeitsverzeichnis, Rollentrennung ──────────────────────────────────
# Committete Reports stehen im Diff; der Diff-Befehl schließt sie deshalb aus. Die Task-Datei fasst Findings der Vorrunde
# im Abschnitt `## Review-Findings` zusammen; den lesen die Perspektiven nicht.
# Auch die Task-Datei bleibt draußen: ihr Abschnitt `## Review-Findings` fasst die Vorrunden zusammen (sie kommt als Pfad mit).
DIFF_CMD_134="git diff origin/main...HEAD -- . ':(exclude)tasks/review-*.md' ':(exclude)tasks/security-*.md' ':(exclude)tasks/task-*.md'"
for doc_134 in "$REVIEW_134" "$SECURITY_134" "$ADR_071_134" \
               "$AGENTS_134/factory-review-logik.md" "$AGENTS_134/factory-review-qualitaet.md" \
               "$AGENTS_134/factory-review-architektur.md" "$AGENTS_134/factory-security.md"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" "$DIFF_CMD_134" \
    "#134 Anchoring: ${doc_134#"$ROOT_134"/} gibt den Diff ohne Reports der Vorrunde und ohne Task-Datei vor"
done
assert_contains_286 "$adr_flat_134" '## Review-Findings' "#134 Anchoring: ADR-071 D3 schließt den Abschnitt Review-Findings der Task-Datei als Eingabe aus"
for name_134 in factory-review-logik factory-review-qualitaet factory-review-architektur factory-security; do
  def_flat_134="$(flat_or_empty_134 "$AGENTS_134/$name_134.md")"
  assert_contains_286 "$def_flat_134" 'Den Abschnitt `## Review-Findings` der Task-Datei liest du nicht' \
    "#134 Anchoring: $name_134 liest die Findings-Zusammenfassung der Task-Datei nicht (kein Anchoring)"
  assert_contains_286 "$def_flat_134" 'nur in einem eigenen Verzeichnis (`mktemp -d`)' \
    "#134 Arbeitsverzeichnis: $name_134 führt Testläufe nur in einem eigenen Verzeichnis aus (parallele Perspektiven)"
done
assert_contains_286 "$(flat_or_empty_134 "$AGENTS_134/factory-security.md")" 'Aus `.claude/commands/security-review.md` befolgst du nur den Abschnitt „Prüfkatalog“' \
  "#134 Rollentrennung: factory-security befolgt aus dem Skill nur den Prüfkatalog"
for doc_134 in "$REVIEW_134" "$SECURITY_134"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" 'Einen vorhandenen älteren Report gibst du nicht als Ergebnis dieses Laufs aus' \
    "#134 Ergebnis-Regel: ${doc_134#"$ROOT_134"/} gibt im Fehlerfall keinen alten Report als aktuell aus"
done
security_persona_flat_134="$(flat_or_empty_134 "$PERSONAS_134/security-agent.md")"
assert_absent "$security_persona_flat_134" 'Pipeline sofort stoppen' "#134 Rollentrennung: security-agent.md stoppt die Pipeline nicht selbst"
assert_contains_286 "$security_persona_flat_134" 'als Blocker an den aufrufenden Skill zurück' \
  "#134 Rollentrennung: security-agent.md gibt Kritisches als Blocker an den Skill zurück"
grep -qE '^\| `SUBAGENT_UNAVAILABLE` \|' "$ROOT_134/docs/factory/OPERATING.md" 2>/dev/null
assert_exit 0 "$?" "#134 Doku: OPERATING.md → Interrupts kennt SUBAGENT_UNAVAILABLE"

# ── Rollentrennung im Security-Skill, Nachprüfung durch den Koordinator, Gleichlauf der Kopien ──────────────────────
# section_text_134 <datei> <überschrift> – Text des Abschnitts ab der exakten Überschriftzeile bis vor die nächste `## `
section_text_134() {
  [ -f "$1" ] || return 1
  awk -v h="$2" '$0 == h { on = 1; next } on && /^## / { exit } on { print }' "$1" | tr '\n' ' ' | tr -s ' '
}
security_merge_134="$(section_text_134 "$SECURITY_134" '## Zusammenführen')"
security_catalog_134="$(section_text_134 "$SECURITY_134" '## Prüfkatalog (OWASP Top 10 + Basics)')"
assert_contains_286 "$security_merge_134" 'keine Kritischen und keine Wichtigen Findings → PASSED, sonst NEEDS_FIXES' \
  "#134 Rollentrennung: security-review.md führt die Ergebnis-Regel im Abschnitt Zusammenführen"
assert_true "$([ -n "$security_catalog_134" ]; echo $?)" "#134 Rollentrennung: security-review.md hat den Abschnitt Prüfkatalog"
assert_absent "$security_catalog_134" 'PASSED' "#134 Rollentrennung: der Prüfkatalog (Eingabe des Sub-Agenten) enthält keine Ergebnis-Regel"
assert_absent "$security_catalog_134" 'du übernimmst' "#134 Rollentrennung: der Prüfkatalog richtet sich nicht an den aufrufenden Agenten"

# Lesson „Review-Sub-Agent kann eine falsche Bash-/Shell-Verhaltensbehauptung als ‚empirisch geprüft' ausgeben":
# der Koordinator prüft nach der Rückgabe selbst nach – vor dem Start bleibt er ohne eigene Einschätzung (kein Anchoring).
review_merge_134="$(section_text_134 "$REVIEW_134" '## Zusammenführen')"
for merge_134 in "review.md:$review_merge_134" "security-review.md:$security_merge_134"; do
  assert_contains_286 "${merge_134#*:}" 'prüfst du nach der Rückgabe selbst mit einem minimalen Repro nach' \
    "#134 Nachprüfung: ${merge_134%%:*} lässt den Koordinator Kritisch-/Wichtig-Behauptungen selbst nachprüfen"
done
assert_contains_286 "$security_merge_134" 'Gegenprobe für die Angriffsfläche dieser Task' \
  "#134 Nachprüfung: security-review.md lässt den Koordinator die Gegenprobe selbst fahren"

# Delegations-Absatz: in allen vier Skills derselbe Wortlaut bis auf Persona- und Skill-Pfad.
delegation_text_134() {
  [ -f "$1" ] || return 1
  awk '/^Delegiere die Arbeit/ { on = 1 } on && !NF { exit } on { print }' "$1" | tr '\n' ' ' | tr -s ' ' \
    | sed -E 's#`docs/factory/agents/[a-z-]+\.md`#PERSONA#; s#`\.claude/commands/[a-z-]+\.md`#SKILL#'
}
delegation_ref_134="$(delegation_text_134 "$COMMANDS_134/implement.md")"
assert_true "$([ -n "$delegation_ref_134" ]; echo $?)" "#134 Delegation: implement.md hat einen Delegations-Absatz als Referenz"
for skill_134 in bug-fix test refactor; do
  assert_true "$([ "$(delegation_text_134 "$COMMANDS_134/$skill_134.md")" = "$delegation_ref_134" ]; echo $?)" \
    "#134 Delegation: $skill_134.md hat denselben Delegations-Absatz wie implement.md (bis auf Persona/Skill)"
done

# Agent-Definitionen: die drei Review-Perspektiven gleich bis auf Name, Beschreibung, Titel und Persona-Abschnitt;
# der gemeinsame Abschnitt Eingaben auch in factory-security gleich.
review_def_norm_134() {
  [ -f "$1" ] || return 1
  sed -E '/^(name|description): /d; /^# Review-Perspektive /d' "$1" | tr '\n' ' ' | tr -s ' ' \
    | sed -E 's/„Perspektive [0-9]: [^“"]*[“"]/„PERSPEKTIVE“/'
}
review_def_ref_134="$(review_def_norm_134 "$AGENTS_134/factory-review-logik.md")"
for name_134 in factory-review-qualitaet factory-review-architektur; do
  assert_true "$([ -n "$review_def_ref_134" ] && [ "$(review_def_norm_134 "$AGENTS_134/$name_134.md")" = "$review_def_ref_134" ]; echo $?)" \
    "#134 Gleichlauf: $name_134 gleicht factory-review-logik bis auf Name, Titel und Persona-Abschnitt"
done
inputs_ref_134="$(section_text_134 "$AGENTS_134/factory-review-logik.md" '## Eingaben')"
assert_true "$([ -n "$inputs_ref_134" ] && [ "$(section_text_134 "$AGENTS_134/factory-security.md" '## Eingaben')" = "$inputs_ref_134" ]; echo $?)" \
  "#134 Gleichlauf: factory-security hat denselben Abschnitt Eingaben wie die Review-Perspektiven"

# Testläufe unter Stage 3: die Allow-Liste gibt `mktemp` nicht frei – Definitionen und ADR sagen, was dann gilt.
for doc_134 in "$ADR_071_134" "$AGENTS_134/factory-review-logik.md" "$AGENTS_134/factory-security.md"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" 'Gibt die Allow-Liste `mktemp` nicht frei' \
    "#134 Arbeitsverzeichnis: ${doc_134#"$ROOT_134"/} sagt, was ohne freigegebenes mktemp gilt"
done
assert_contains_286 "$review_flat_134" 'immer genau drei Zeilen' "#134 Ergebnis-Regel: review.md verlangt genau drei Nachweiszeilen"
assert_absent "$adr_flat_134" '„Spawne …" steht nur noch dort' "#134 Doku: ADR-071 beschreibt den tatsächlichen Skill-Wortlaut"
assert_contains_286 "$adr_flat_134" '`gh pr merge`' "#134 Tool-Grenze: ADR-071 nennt die freigegebenen gh-Befehle der Restlücke"

# Nachprüfung fail-closed: gestrichen wird nur ein widerlegter Fund, ein nicht nachprüfbarer bleibt in seiner Stufe.
for merge_134 in "review.md:$review_merge_134" "security-review.md:$security_merge_134"; do
  assert_contains_286 "${merge_134#*:}" 'bleibt sie in ihrer Stufe mit dem Vermerk „nicht nachgeprüft“' \
    "#134 Nachprüfung: ${merge_134%%:*} behält nicht nachprüfbare Funde (fail-closed)"
  assert_absent "${merge_134#*:}" 'bestätigt sie sich nicht' "#134 Nachprüfung: ${merge_134%%:*} streicht Funde nicht schon mangels Bestätigung"
done
assert_contains_286 "$adr_flat_134" 'nicht nachgeprüft' "#134 Nachprüfung: ADR-071 D4 nennt die Regel für nicht nachprüfbare Funde"
assert_absent "$adr_flat_134" 'validiert an Task 241' "#134 Doku: ADR-071 verweist qualifiziert auf das Ursprungs-Repo"

# ── Eingaben (AK1/AK6), Zusammenführen (AK2, Fehlerszenario Format), Abbruch (AK4/AK8, Fehlerszenarien) ───────────────
# Die Eingaben jeder isolierten Rolle: Diff (oben), dazu genau die Pfade von Spec, Task-Datei und PROJECT-CONTEXT.md.
assert_contains_286 "$review_flat_134" 'die Pfade von Spec (falls vorhanden), Task-Datei und `docs/factory/PROJECT-CONTEXT.md`' \
  "#134 AK1: review.md gibt den Perspektiven die Pfade von Spec, Task-Datei und PROJECT-CONTEXT.md mit"
assert_contains_286 "$review_flat_134" 'keine eigene Bewertung' "#134 AK1: review.md gibt den Perspektiven keine eigene Bewertung mit"
assert_contains_286 "$security_flat_134" 'die Pfade von Task-Datei, Spec (falls vorhanden) und `docs/factory/PROJECT-CONTEXT.md`' \
  "#134 AK6: security-review.md gibt dem Sub-Agenten die Pfade von Task-Datei, Spec und PROJECT-CONTEXT.md mit"
assert_contains_286 "$security_flat_134" 'Gib ihm keine eigene Einschätzung' "#134 AK6: security-review.md gibt dem Sub-Agenten keine eigene Einschätzung mit"
# Der Abschnitt Eingaben ist in allen vier Definitionen gleich (Gleichlauf oben); hier sein Inhalt.
assert_contains_286 "$inputs_ref_134" 'die Pfade von Spec, Task-Datei und `docs/factory/PROJECT-CONTEXT.md`' \
  "#134 AK1/AK6: die Agent-Definitionen erwarten die Pfade von Spec, Task-Datei und PROJECT-CONTEXT.md als Eingabe"

# AK2: der aufrufende Agent legt Dubletten zusammen und begründet die Priorität; Fehlerszenario „fremdes Format“.
assert_contains_286 "$review_merge_134" 'Dubletten zusammenlegen:** jede Fundstelle steht einmal' \
  "#134 AK2: review.md legt Dubletten beim Zusammenführen zusammen (jede Fundstelle einmal)"
assert_contains_286 "$review_merge_134" 'Priorität je Finding begründen' "#134 AK2: review.md begründet die Priorität je Finding"
assert_contains_286 "$review_merge_134" 'gilt die höhere Stufe' "#134 AK2: review.md nimmt bei abweichender Einstufung die höhere Stufe"
assert_contains_286 "$review_merge_134" 'die Überschriften des Reports bleiben unverändert' \
  "#134 Fehlerszenario Format: review.md übersetzt abweichende Rückgaben, die Report-Überschriften bleiben"
assert_contains_286 "$security_merge_134" 'Übertrage die Rückgabe von `factory-security` in das Report-Format unten' \
  "#134 Fehlerszenario Format: security-review.md überträgt die Rückgabe in das Report-Format"

# Fehlerszenario „Perspektive liefert nichts“: kein Report, auch keiner aus den übrigen Perspektiven.
assert_contains_286 "$review_flat_134" 'liefert eine Perspektive nichts Verwertbares' \
  "#134 Fehlerszenario: review.md behandelt eine leere Rückgabe einer Perspektive wie einen Startfehler"
assert_contains_286 "$review_flat_134" 'auch keinen aus den übrigen Perspektiven' \
  "#134 Fehlerszenario: review.md schreibt keinen Report aus nur zwei Perspektiven"
assert_contains_286 "$security_flat_134" 'liefert er nichts Verwertbares' \
  "#134 Fehlerszenario: security-review.md behandelt eine leere Rückgabe wie einen Startfehler"
# AK4/AK8 interaktiv: klare Meldung statt Report.
for doc_134 in "$REVIEW_134" "$SECURITY_134"; do
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" '**Interaktiv:** Melde dem Menschen' \
    "#134 AK4/AK8: ${doc_134#"$ROOT_134"/} meldet interaktiv dem Menschen, welcher Sub-Agent fehlte"
  # AK14/Fehlerszenario Turn-Budget: ein Engpass ersetzt den isolierten Review nicht.
  assert_contains_286 "$(flat_or_empty_134 "$doc_134")" 'auch nicht bei knappem Turn-Budget' \
    "#134 AK14: ${doc_134#"$ROOT_134"/} fällt auch bei knappem Turn-Budget nicht auf eine nicht isolierte Prüfung zurück"
done

# Fehlerszenario „Sub-Agent will Dateien ändern“: die Rückgabe ist eine Antwort, kein Datei-Schreiben.
for name_134 in factory-review-logik factory-security; do
  assert_contains_286 "$(flat_or_empty_134 "$AGENTS_134/$name_134.md")" 'nicht als Datei (den Report schreibt der Skill)' \
    "#134 Fehlerszenario: $name_134 gibt Findings als Antwort zurück, den Report schreibt der Skill"
done

test_group_finish; exit $?
