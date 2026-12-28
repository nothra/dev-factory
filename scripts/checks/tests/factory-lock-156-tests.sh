#!/usr/bin/env bash
# factory-lock-156-tests.sh – Testgruppe Factory-Issues #156 und #117: Glossar, einheitliche Begriffe, Betriebsart-Variable
# FACTORY_RUN_MODE, Beschreibung der drei Workflows sowie die Skill-Texte von /pipeline und /bug-fix.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-156-tests.sh
# Liest nur Dateien der Seite `factory`.

set -uo pipefail

TESTS_DIR_156="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_156 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_156/lib/$lib_156.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_156.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_156="$(cd "$TESTS_DIR_156/../../.." && pwd)"
# Diese vier Namen erwarten _mk_pipe_repo/scaffold_310 aus lib/assert-helpers.sh.
SCRIPTS_DIR="$FACTORY_ROOT_156/scripts"
CHECKS_DIR="$SCRIPTS_DIR/checks"
PIPELINE="$SCRIPTS_DIR/run-pipeline.sh"
DEFAULTS="$FACTORY_ROOT_156/factory.defaults.yml"

DOCS_156="$FACTORY_ROOT_156/docs/factory"
COMMANDS_156="$FACTORY_ROOT_156/.claude/commands"
GLOSSARY_156="$DOCS_156/GLOSSAR.md"
OPERATING_156="$DOCS_156/OPERATING.md"
MODE_156='FACTORY_RUN_MODE=AUTOMATIC'

TMP_156="$(mktemp -d)"
test_group_trap "$TMP_156"

# flat_or_empty_156 <datei> – geflachter Inhalt; eine fehlende Datei ergibt leeren Text (Präsenz-Prüfungen werden rot)
flat_or_empty_156() { [ -f "$1" ] && flat_286 "$1"; }

echo ""
echo "Factory-Issue #156: Glossar:"

# glossary_entry_156 <begriff> – Text des Eintrags „### <Begriff>" bis zur nächsten Überschrift, geflacht
glossary_entry_156() {
  [ -f "$GLOSSARY_156" ] || return 1
  term="$1" awk '/^##/ { on = ($0 == "### " ENVIRON["term"]); next } on' "$GLOSSARY_156" | tr '\n' ' ' | tr -s ' '
}
for term_156 in Phase Stage Schritt Pipeline Skill Command Agent Sub-Agent Rolle Persona Perspektive Gate Hook Check Guard Task Lauf; do
  entry_156="$(glossary_entry_156 "$term_156")"
  assert_true "$([ -n "${entry_156// /}" ]; echo $?)" "#156 AK1: das Glossar definiert „${term_156}“"
done
stage_156="$(glossary_entry_156 Stage)"
for part_156 in 'Umgebung' 'CI/CD' 'Stage 2' 'Stage 3' 'FACTORY_STAGE=3' "$MODE_156"; do
  assert_contains_286 "$stage_156" "$part_156" "#156 AK3: der Eintrag „Stage“ nennt „${part_156}“"
done
assert_contains_286 "$(glossary_entry_156 Schritt)" 'nennt die Doku den Skill dazu' \
  "#156 AK4: der Eintrag „Schritt“ trennt Pipeline-Schritt und Skill-Schritt"
relations_156="$(md_section "$GLOSSARY_156" '## Wie die Begriffe zusammenhängen' | tr '\n' ' ' | tr -s ' ')"
for part_156 in '**Phasen**' '**Skills**' '**Schritt**' '**Rolle**' '**Persona**' '**Sub-Agenten**' \
                '**Phase und Betriebsart sind zwei verschiedene Dinge.**'; do
  assert_contains_286 "$relations_156" "$part_156" "#156 AK2: die Beziehungen im Glossar erklären „${part_156}“"
done
for doc_156 in FACTORY.md OPERATING.md; do
  assert_contains_286 "$(flat_or_empty_156 "$DOCS_156/$doc_156")" '](GLOSSAR.md)' "#156 AK5: $doc_156 verweist auf das Glossar"
done
assert_absent "$(flat_or_empty_156 "$DOCS_156/FACTORY.md")" '@docs/factory/GLOSSAR.md' "#156 AK5: FACTORY.md importiert das Glossar nicht"

echo ""
echo "Factory-Issue #156: einheitliche Verwendung:"

# Lessons, ADRs und Changelog sind historisch (Spec D6) und bleiben außen vor.
USAGE_PATHS_156=("$DOCS_156/FACTORY.md" "$OPERATING_156" "$DOCS_156/agents" "$DOCS_156/guidelines" "$DOCS_156/kleinfunde.md"
  "$COMMANDS_156" "$FACTORY_ROOT_156/.claude/agents" "$PIPELINE")
for path_156 in "${USAGE_PATHS_156[@]}"; do
  assert_true "$([ -e "$path_156" ]; echo $?)" "#156 AK6/AK7: der geprüfte Pfad ${path_156#"$FACTORY_ROOT_156"/} existiert (fail-closed)"
done
# old_terms_156 <pfad>… – Fundstellen der früheren Bezeichnungen als `datei:zeile:text`
old_terms_156() { grep -rnE 'Stage[ -][0-9]|CI-Stage|FACTORY_STAGE' "$@" 2>/dev/null; }
old_156="$(old_terms_156 "${USAGE_PATHS_156[@]}")"
assert_true "$([ -z "$old_156" ]; echo $?)" \
  "#156 AK6/AK14: keine frühere Bezeichnung der Betriebsart mehr in Doku, Skills, Sub-Agenten und run-pipeline.sh"
[ -z "$old_156" ] || cut -c1-160 <<< "${old_156//$FACTORY_ROOT_156\//      }"
printf 'unter `FACTORY_STAGE=3`\n## Hinweis für Stage 3\nStage-2 advisory\nCI-Stage `verify`\nStage: Umgebung\n' > "$TMP_156/alt.md"
assert_true "$([ "$(old_terms_156 "$TMP_156/alt.md" | grep -c .)" -eq 4 ]; echo $?)" \
  "#156 AK6 (Kontrolle): die Suche findet jede frühere Schreibweise, nicht aber „Stage“ als Umgebung"
old_suite_156="$(grep -rnF --include='*.sh' 'FACTORY_STAGE' "$CHECKS_DIR" | grep -vF 'factory-lock-156-tests.sh')"
assert_true "$([ -z "$old_suite_156" ]; echo $?)" "#156 AK14: auch die Test-Suite nutzt den früheren Variablennamen nicht mehr"

# phases_as_steps_156 <pfad>… – „Phase", wo ein Schritt der Pipeline gemeint ist: „Phase 3" bis „Phase 9", „Phase 2b" und
# eine Nummer direkt vor einem Skill („Phase 1: /implement")
phases_as_steps_156() { grep -rnE 'Phase ([3-9]|2b|[12]: *`?/)' "$@" 2>/dev/null; }
phases_156="$(phases_as_steps_156 "${USAGE_PATHS_156[@]}")"
assert_true "$([ -z "$phases_156" ]; echo $?)" "#156 AK7: „Phase“ meint in Doku, Skills, Sub-Agenten und Skript nie einen Schritt"
[ -z "$phases_156" ] || cut -c1-160 <<< "${phases_156//$FACTORY_ROOT_156\//      }"
printf 'Phase 1: /implement\nPhase 2: `/review`\nPhase 2b: Rework\nPhase 7\nPhase 1 · Anforderung\nPhase 2: Umsetzung\n' > "$TMP_156/phase.md"
assert_true "$([ "$(phases_as_steps_156 "$TMP_156/phase.md" | grep -c .)" -eq 4 ]; echo $?)" \
  "#156 AK7 (Kontrolle): die Suche findet jede Phase, die einen Schritt meint, nicht aber die zwei Phasen der Factory"
assert_true "$(! grep -qE 'Phase [0-9]' "$PIPELINE"; echo $?)" "#156 AK7: run-pipeline.sh nennt seine Abschnitte nicht Phase"

# Feste Soll-Zählung, bewusst kein Vergleich mit dem Skript (Spec D4)
want_steps_156='1 /implement,2 /review,2b /implement,3 /test,4 /refactor,5 /security-review,6 /codify,'
# table_steps_156 – „<nummer> <skill>" je nummerierter Zeile der Tabelle in OPERATING.md §2.1
table_steps_156() {
  awk '/^##/ { on = /^### 2\.1 / } on' "$OPERATING_156" | grep -E '^\| [0-9]+b? \|' |
    sed -E 's/^\| ([0-9]+b?) \|[^/]*(\/[a-z-]+).*/\1 \2/' | tr '\n' ','
}
assert_true "$([ "$(table_steps_156)" = "$want_steps_156" ]; echo $?)" \
  "#156 AK7: die Schritt-Tabelle in OPERATING.md zählt wie die Pipeline (erhalten: $(table_steps_156))"
diagram_steps_156="$(grep -oE 'Schritt [0-9]+b?: /[a-z-]+' "$OPERATING_156" | sed 's/^Schritt //; s/://' | LC_ALL=C sort -u | tr '\n' ',')"
assert_true "$([ "$diagram_steps_156" = "${want_steps_156}7 /pr-shepherd," ]; echo $?)" \
  "#156 AK7/AK11: das Pipeline-Diagramm zählt Schritt 1 bis 7 samt 2b (erhalten: $diagram_steps_156)"

echo ""
echo "Factory-Issue #156: FACTORY_RUN_MODE in Skript und Skills:"

# run_mode_156 <run-pipeline.sh> – die Zuweisung vor dem claude-Aufruf, z. B. FACTORY_RUN_MODE=AUTOMATIC
run_mode_156() { grep -vE '^[[:space:]]*#' "$1" | grep -oE '[A-Z_]+=[A-Z0-9]+ claude --print' | sed 's/ claude --print$//' | sort -u; }
# skills_156 <run-pipeline.sh> – die per run_skill aufgerufenen Skills, je Zeile einer
skills_156() { grep -vE '^[[:space:]]*#' "$1" | grep -oE 'run_skill "[a-z-]+"' | cut -d'"' -f2 | sort -u; }
# mode_drift_156 <run-pipeline.sh> <commands-verzeichnis> – je Pipeline-Skill ohne die Interrupt-Regel zum Wert des Skripts
# eine Zeile; ohne ermittelbaren Wert oder Skill eine Meldung (fail-closed)
mode_drift_156() {
  local mode skills skill
  mode="$(run_mode_156 "$1")"
  skills="$(skills_156 "$1")"
  if [ -z "$mode" ] || [ -z "$skills" ]; then echo "nichts zu vergleichen"; return; fi
  for skill in $skills; do
    grep -qF -- "Unter \`$mode\` (nicht-interaktiv) niemals" "$2/$skill.md" 2>/dev/null || echo "$skill"
  done
}
assert_true "$([ "$(run_mode_156 "$PIPELINE")" = "$MODE_156" ]; echo $?)" "#156 AK14: run-pipeline.sh setzt $MODE_156 je claude-Aufruf"
drift_156="$(mode_drift_156 "$PIPELINE" "$COMMANDS_156" | tr '\n' ' ')"
assert_true "$([ -z "$drift_156" ]; echo $?)" "#156 FS4: jeder Pipeline-Skill kennt Name und Wert aus dem Skript${drift_156:+ – abweichend: $drift_156}"
sed 's/FACTORY_RUN_MODE=AUTOMATIC claude/FACTORY_ANDERS=1 claude/' "$PIPELINE" > "$TMP_156/anders.sh"
assert_true "$([ "$(mode_drift_156 "$TMP_156/anders.sh" "$COMMANDS_156")" = "$(skills_156 "$PIPELINE")" ]; echo $?)" \
  "#156 FS4 (Mutation): ein anderer Name im Skript macht den Vergleich für jeden Pipeline-Skill rot"
sed 's/ claude --print/ claude/' "$PIPELINE" > "$TMP_156/leer.sh"
assert_true "$([ "$(mode_drift_156 "$TMP_156/leer.sh" "$COMMANDS_156")" = 'nichts zu vergleichen' ]; echo $?)" \
  "#156 FS4 (Mutation): ohne erkennbaren Wert ist der Vergleich rot, nicht leer grün"
for doc_156 in "$COMMANDS_156/bug-fix.md" "$FACTORY_ROOT_156/.claude/agents/factory-test.md" "$DOCS_156/agents/coding-agent.md" \
               "$OPERATING_156" "$DOCS_156/guidelines/git-workflow.md"; do
  assert_contains_286 "$(flat_or_empty_156 "$doc_156")" "\`$MODE_156\`" "#156 AK14: $(basename "$doc_156") nennt $MODE_156"
done
# wrong_modes_156 <pfad>… – jeder genannte Wert der Variable außer AUTOMATIC und MANUAL
wrong_modes_156() { grep -rnoE 'FACTORY_RUN_MODE=[A-Za-z0-9_]+' "$@" 2>/dev/null | grep -vE '=(AUTOMATIC|MANUAL)$'; }
assert_true "$([ -z "$(wrong_modes_156 "${USAGE_PATHS_156[@]}")" ]; echo $?)" \
  "#156 AK14: keine Stelle nennt einen anderen Wert als AUTOMATIC oder MANUAL"
printf 'FACTORY_RUN_MODE=AUTOMATIC\nFACTORY_RUN_MODE=MANUAL\nFACTORY_RUN_MODE=3\nFACTORY_RUN_MODE=AUTO\n' > "$TMP_156/werte.md"
assert_true "$([ "$(wrong_modes_156 "$TMP_156/werte.md" | grep -c .)" -eq 2 ]; echo $?)" \
  "#156 AK14 (Kontrolle): die Suche meldet genau die fremden Werte"
adr_note_156="$(awk '/^## Nachtrag/ { on = /#156/ } on' "$DOCS_156/adr/004-stage3-interrupt-mechanism.md" | tr '\n' ' ' | tr -s ' ')"
for part_156 in 'FACTORY_STAGE=3' "$MODE_156" 'MANUAL' 'nicht gesetzt'; do
  assert_contains_286 "$adr_note_156" "$part_156" "#156 AK15: der Nachtrag in Factory-ADR-004 nennt „${part_156}“"
done

echo ""
echo "Factory-Issues #156/#117: Workflows, /pipeline und /bug-fix:"

phases_section_156="$(md_section "$OPERATING_156" '## Die zwei Phasen der Factory')"
assert_true "$([ "$(grep -c '^```mermaid$' <<< "$phases_section_156")" -eq 2 ]; echo $?)" \
  "#156 AK11: „Die zwei Phasen der Factory“ enthält genau zwei Mermaid-Diagramme"
for part_156 in '| **Automatisch**' '| **Manuell**' '| **Bug-Fix**' 'manuell mit `/review` weiter' 'Exit 1' 'Exit 2'; do
  assert_contains_286 "$phases_section_156" "$part_156" "#156 AK10: die Erklärung der Workflows nennt „${part_156}“"
done

pipeline_skill_156="$(flat_or_empty_156 "$COMMANDS_156/pipeline.md")"
for part_156 in 'Exit 1' 'Exit 2' 'startet neu' 'Lint' 'Coverage' 'Refactoring' '`PASSED`' '/pr-shepherd' 'PR_SHEPHERD=true' \
                '../../docs/factory/OPERATING.md#die-zwei-phasen-der-factory'; do
  assert_contains_286 "$pipeline_skill_156" "$part_156" "#117 AK1/AK2: pipeline.md nennt „${part_156}“"
done
for part_156 in 'WIP:' 'pipeline-stuck' 'rückgängig' 'Lücken schließen' 'zurück zu'; do
  assert_absent "$pipeline_skill_156" "$part_156" "#117 AK1: pipeline.md verspricht „${part_156}“ nicht mehr"
done
assert_true "$(! grep -qF 'pipeline-stuck' "$DOCS_156/gitignore.factory" "$DOCS_156/kleinfunde.md"; echo $?)" \
  "#117 AK4: Ignore-Fragment und kleinfunde.md nennen den Stuck-Report nicht mehr"

bug_fix_156="$(flat_or_empty_156 "$COMMANDS_156/bug-fix.md")"
assert_absent "$bug_fix_156" '`run-pipeline.sh` ruft `/review` auf' "#156 AK13: bug-fix.md behauptet keinen Aufruf durch run-pipeline.sh mehr"
assert_contains_286 "$bug_fix_156" 'Nächster Schritt: `/review`, manuell gestartet' "#156 AK13: bug-fix.md nennt /review als manuellen nächsten Schritt"
assert_contains_286 "$bug_fix_156" 'MISSING_INFO "Bug nicht reproduzierbar' "#156 AK13: bug-fix.md behält den Interrupt für nicht reproduzierbare Bugs"

echo ""
echo "Factory-Issue #156: Verweise auf Überschriften (FS2):"

# anchors_156 <markdown> – die Anker, die GitHub aus den Überschriften bildet (ohne Codeblöcke)
anchors_156() {
  awk '/^```/ { code = !code; next } !code && /^#+ /' "$1" | sed -E 's/^#+ +//; s/ +$//' | LC_ALL=C awk '{
    s = tolower($0); gsub(/Ä/, "ä", s); gsub(/Ö/, "ö", s); gsub(/Ü/, "ü", s)
    gsub(/[]!"#$%&\047()*+,.\/:;<=>?@[\\^`{|}~]/, "", s)
    gsub(/–|—|„|“|”|·|→|↺|§|…/, "", s)
    gsub(/ /, "-", s); print s }'
}
# dead_anchors_156 <markdown>… – je Link mit Anker, dessen Datei oder Überschrift fehlt, eine Zeile `datei → ziel`
dead_anchors_156() {
  local file link path target
  for file in "$@"; do
    while IFS= read -r link; do
      path="${link%%#*}"
      case "$path" in http*) continue ;; '') target="$file" ;; *) target="$(dirname "$file")/$path" ;; esac
      { [ -f "$target" ] && grep -qxF -- "${link#*#}" <<< "$(anchors_156 "$target")"; } || echo "$file → $link"
    done < <(grep -oE '\]\([^) ]*#[^) ]+\)' "$file" | sed 's/^](//; s/)$//')
  done
}
dead_156="$(dead_anchors_156 "$DOCS_156/FACTORY.md" "$OPERATING_156" "$GLOSSARY_156" "$DOCS_156/kleinfunde.md" \
  "$DOCS_156"/agents/*.md "$DOCS_156"/guidelines/*.md "$COMMANDS_156"/*.md "$FACTORY_ROOT_156"/.claude/agents/*.md)"
assert_true "$([ -z "$dead_156" ]; echo $?)" "#156 FS2: jeder Verweis mit Anker trifft eine vorhandene Überschrift"
[ -z "$dead_156" ] || printf '      %s\n' "${dead_156//$FACTORY_ROOT_156\//}"
printf '## Die Ärger – Sache (§1)\n[gut](#die-ärger--sache-1) [alt](#stage-3) [weg](fehlt.md#x)\n' > "$TMP_156/anker.md"
assert_true "$([ "$(dead_anchors_156 "$TMP_156/anker.md" | sed 's/.* → //' | tr '\n' ' ')" = '#stage-3 fehlt.md#x ' ]; echo $?)" \
  "#156 FS2 (Kontrolle): gemeldet werden genau die toten Verweise"

echo ""
echo "Factory-Issue #156 E2E: Betriebsart und Schrittnamen im echten Lauf:"
if [ "$HAS_YQ" != 1 ]; then
  skip_yq "#156 E2E: FACTORY_RUN_MODE und Schrittnamen (AK7, AK14)"
  test_group_finish; exit $?
fi

REPO_156="$TMP_156/repo"
scaffold_310 "$REPO_156" 156
printf '# SKILL-pr-shepherd mock\n' > "$REPO_156/.claude/commands/pr-shepherd.md"
# Der Stub protokolliert die Betriebsart jedes Aufrufs und lehnt das erste Review ab (Rework-Runde).
cat > "$REPO_156/bin/claude" <<'STUB156'
#!/bin/sh
echo "${FACTORY_RUN_MODE:-leer}/${FACTORY_STAGE:-leer}" >> "$PWD/.stub-modes"
n=$(grep -c . "$PWD/.stub-modes")
case "$*" in
  *SKILL-security-review*) printf '## Ergebnis\nPASSED\nAufruf %s\n' "$n" > "$PWD/tasks/security-156.md" ;;
  *SKILL-review*)
    verdict=APPROVED; [ -f "$PWD/.stub-reviewed" ] || { verdict=NEEDS_REWORK; : > "$PWD/.stub-reviewed"; }
    printf '## Empfehlung\n%s\nAufruf %s\n' "$verdict" "$n" > "$PWD/tasks/review-156.md" ;;
esac
exit 0
STUB156
chmod +x "$REPO_156/bin/claude"
commit_310 "$REPO_156"
# Aufrufer mit MANUAL: der Lauf muss den Wert überschreiben, sonst wartete ein Agent auf eine Antwort.
out_156="$(cd "$REPO_156" && PATH="$REPO_156/bin:$PATH" \
  FACTORY_LINT_COMMAND=true FACTORY_TEST_COMMAND=true FACTORY_COVERAGE_COMMAND=true \
  env -u FACTORY_STAGE -u MAX_REVIEW_ITERATIONS PR_SHEPHERD=true FACTORY_RUN_MODE=MANUAL \
  bash "$REPO_156/scripts/run-pipeline.sh" 156 2>&1)"
# Neun Aufrufe: sieben Skills, dazu /implement und /review der Rework-Runde
assert_true "$([ "$(sort "$REPO_156/.stub-modes" 2>/dev/null | uniq -c | tr -s ' ')" = ' 9 AUTOMATIC/leer' ]; echo $?)" \
  "#156 AK14: jeder der neun claude-Aufrufe läuft mit $MODE_156, auch wenn der Aufrufer MANUAL exportiert"
steps_156="$(sed "s/$(printf '\033')\[[0-9;]*m//g" <<< "$out_156" | grep -oE '^(Schritt|Phase) [0-9]b?:' | tr -d ':' | tr '\n' ',')"
assert_true "$([ "$steps_156" = 'Schritt 1,Schritt 2,Schritt 2b,Schritt 2,Schritt 3,Schritt 4,Schritt 5,Schritt 6,Schritt 7,' ]; echo $?)" \
  "#156 AK7: der Lauf gibt Schritt 1 bis 7 und das Rework als Schritt 2b aus (erhalten: $steps_156)"

test_group_finish; exit $?
