#!/usr/bin/env bash
# factory-lock-171-tests.sh – Testgruppe Factory-Issue #171: ein gescheiterter /pr-shepherd-Versuch wird am Endzustand
# gemessen, ein Interrupt stoppt sofort, und die Ausgabe nennt den Weg zum Fortsetzen. Geprüft an echten Läufen von
# run-pipeline.sh in einem Wegwerf-Repo, dazu Turn-Limit, Skill-Text und Doku.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-171-tests.sh
# Liest nur Dateien der Seite `factory`.

set -uo pipefail

TESTS_DIR_171="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_171 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_171/lib/$lib_171.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_171.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_171="$(cd "$TESTS_DIR_171/../../.." && pwd)"
# Diese vier Namen erwarten _mk_pipe_repo/scaffold_310 aus lib/assert-helpers.sh.
SCRIPTS_DIR="$FACTORY_ROOT_171/scripts"
CHECKS_DIR="$SCRIPTS_DIR/checks"
PIPELINE="$SCRIPTS_DIR/run-pipeline.sh"
DEFAULTS="$FACTORY_ROOT_171/factory.defaults.yml"

TMP_171="$(mktemp -d)"
test_group_trap "$TMP_171"

echo ""
echo "Factory-Issue #171: Skill-Regeln und Doku:"

# AK171.8 – Endzustand der Live-Datei, nicht des Patches (Lesson nothra/tch-gastro-services#212)
SKILL_FILE_171="$FACTORY_ROOT_171/.claude/commands/pr-shepherd.md"
SHEPHERD_171="$(flat_286 "$SKILL_FILE_171")"
assert_contains_286 "$SHEPHERD_171" 'Nur die hier dokumentierten Befehle nutzen' "#171 AK8a: nur dokumentierte Befehle"
# shellcheck disable=SC2016 # Backticks sind wörtlicher Skill-Text
assert_contains_286 "$SHEPHERD_171" 'Nicht beobachtend auf die CI warten, außer über `scripts/checks/pr-check-wait.sh`' \
  "#171 AK8a: kein beobachtendes Warten auf die CI außer über pr-check-wait.sh"
assert_contains_286 "$SHEPHERD_171" 'Einen abgelehnten Befehl nicht in Varianten wiederholen' \
  "#171 AK8b: abgelehnter Befehl wird nicht in Varianten wiederholt"
# shellcheck disable=SC2016 # wie oben
assert_contains_286 "$SHEPHERD_171" 'Nach bestandenem `final-state-check.sh` berichten und beenden, nicht auf die CI von `main` warten' \
  "#171 AK8c: nach dem Nachweis berichten und beenden"
# shellcheck disable=SC2016 # wie oben
assert_contains_286 "$SHEPHERD_171" 'Review-Kommentare liest `gh pr view --comments`, den Link zum roten Lauf nennt `gh pr checks`' \
  "#171 AK8a: Befehle für Review-Kommentare und roten Lauf sind dokumentiert"

# interrupt_calls_171 <skill-datei> – je ausformuliertem raise-interrupt.sh-Aufruf eine Zeile, Fortsetzungszeilen verbunden
interrupt_calls_171() {
  awk '{ sub(/^[ \t]+/, ""); line = line $0 } sub(/\\$/, "", line) { next } { print line; line = "" }' "$1" \
    | grep -oE 'bash scripts/raise-interrupt\.sh \$ARGUMENTS .*'
}

# AK171.5 – die Aufrufe des Skills wirklich ausführen: ohne eigene Aktion empfiehlt der Default von raise-interrupt.sh
# einen neuen Pipeline-Lauf und widerspricht dem Hinweis zum Fortsetzen.
mkdir -p "$TMP_171/calls"
call_count_171=0
while IFS= read -r call_171; do
  call_count_171=$((call_count_171 + 1))
  (cd "$FACTORY_ROOT_171" && FACTORY_DIR="$TMP_171/calls" FINAL_STATE="Testgrund" \
    bash -c "${call_171//\$ARGUMENTS/171}") >/dev/null 2>&1 </dev/null
  action_171="$(grep '^Aktion:' "$TMP_171/calls/tasks/INTERRUPT-171.md" 2>/dev/null)"
  rm -f "$TMP_171/calls/tasks/INTERRUPT-171.md"
  type_171="$(cut -d' ' -f4 <<< "$call_171")"
  assert_contains_286 "$action_171" 'dann /pr-shepherd 171 ausführen' \
    "#171 AK5: Aufruf $call_count_171 im Skill ($type_171) nennt das Fortsetzen als Aktion"
  assert_absent "$action_171" 'Pipeline neu starten' \
    "#171 AK5: Aufruf $call_count_171 im Skill ($type_171) verlangt keinen neuen Pipeline-Lauf"
done < <(interrupt_calls_171 "$SKILL_FILE_171")
assert_true "$([ "$call_count_171" -ge 7 ]; echo $?)" \
  "#171 AK5: alle Interrupt-Aufrufe des Skills geprüft (gefunden: $call_count_171)"
assert_contains_286 "$SHEPHERD_171" 'Jeder Interrupt nennt als viertes Argument die Aktion des Menschen' \
  "#171 AK5: die Regel gilt auch für nur beschriebene Aufrufe (PUSH_GATE_BLOCKED, abgelehnter Befehl)"

assert_contains_286 "$(flat_286 "$FACTORY_ROOT_171/docs/factory/OPERATING.md")" \
  'kein neuer Pipeline-Lauf nötig' "#171 AK5: OPERATING.md beschreibt das Fortsetzen ohne neuen Pipeline-Lauf"
assert_contains_286 "$(flat_286 "$FACTORY_ROOT_171/docs/factory/adr/040-pipeline-endzustands-verifikation.md")" \
  'nothra/dev-factory#171' "#171: Factory-ADR-040 trägt den Nachtrag zur Auswertung gescheiterter Versuche"

echo ""
echo "Factory-Issue #171 E2E: gescheiterte /pr-shepherd-Versuche in echten Pipeline-Läufen:"
if [ "$HAS_YQ" != 1 ]; then
  skip_yq "#171 E2E: Endzustand, Interrupt, Fortsetzen, Turn-Limit (AK1–AK7)"
  test_group_finish; exit $?
fi

assert_contains_286 "$(grep -E '^  pr-shepherd:' "$DEFAULTS")" 'Die 10 Sitzungen mit mehr als 8 Turns brauchten 13 bis 25' \
  "#171 AK7: das @reason in factory.defaults.yml nennt die Messung"

REPO_171="$TMP_171/repo"
HINT_171='/pr-shepherd 171'
NO_RERUN_171='kein neuer Pipeline-Lauf nötig'
TOLERATED_171='Endzustand erreicht, Abbruch toleriert'
OPEN_171='false\tOPEN\tfalse'
AUTO_171='false\tOPEN\ttrue'
MERGED_171='false\tMERGED\tfalse'

# mk_repo_171 – Wegwerf-Repo mit gepushtem Stand. Der claude-Stub zählt die Aufrufe des Skills STUB_FAIL_171, scheitert dort mit
# Exit 1 und signalisiert mit STUB_INTERRUPT_171=1 vorher einen Interrupt; STUB_RC_171 überschreibt den Exit-Code,
# STUB_DIRTY_171=1 hinterlässt eine uncommittete Änderung. Der gh-Stub meldet ab dem STUB_REACHED_AT_171-ten dieser Aufrufe
# STUB_PR_171, vorher einen offenen PR ohne Auto-Merge; STUB_GH_RC_171 lässt ihn scheitern.
mk_repo_171() {
  scaffold_310 "$REPO_171" 171
  printf '# SKILL-pr-shepherd mock\n' > "$REPO_171/.claude/commands/pr-shepherd.md"
  cat > "$REPO_171/bin/claude" <<'STUB171'
#!/bin/sh
case "$*" in
  *SKILL-security-review*) printf '## Ergebnis\nPASSED\n%s\n' "$$" > "$PWD/tasks/security-171.md" ;;
  *SKILL-review*) printf '## Empfehlung\nAPPROVED\n%s\n' "$$" > "$PWD/tasks/review-171.md" ;;
esac
case "$*" in
  *"SKILL-${STUB_FAIL_171:-pr-shepherd} "*)
    calls=$(cat "$PWD/.stub-calls" 2>/dev/null || echo 0); echo $((calls + 1)) > "$PWD/.stub-calls"
    [ "${STUB_INTERRUPT_171:-0}" = 0 ] || bash "$PWD/scripts/raise-interrupt.sh" 171 CI_FAILURE "Testfall 171" "CI reparieren" >/dev/null
    [ "${STUB_DIRTY_171:-0}" = 0 ] || echo "uncommittet" >> "$PWD/tasks/task-171-guard.md"
    exit "${STUB_RC_171:-1}" ;;
esac
exit 0
STUB171
  cat > "$REPO_171/bin/gh" <<'GH171'
#!/bin/sh
[ "${STUB_GH_RC_171:-0}" = 0 ] || exit 1
[ "$1 $2" = "pr view" ] || exit 1
calls=$(cat "$PWD/.stub-calls" 2>/dev/null || echo 0)
if [ "$calls" -ge "${STUB_REACHED_AT_171:-1}" ]; then printf '%b\n' "$STUB_PR_171"; else printf 'false\tOPEN\tfalse\n'; fi
GH171
  chmod +x "$REPO_171/bin/claude" "$REPO_171/bin/gh"
  commit_310 "$REPO_171"
  git init --bare -q "$TMP_171/origin.git"
  git -C "$REPO_171" remote add origin "$TMP_171/origin.git"
  git -C "$REPO_171" push -q -u origin HEAD 2>/dev/null
}

# run_171 <pr-zustand-tsv> [env-zuweisungen…] – echter Lauf mit PR_SHEPHERD=true; Ausgabe OUT_171, Exit RC_171, CALLS_171 =
# Versuche des scheiternden Skills.
run_171() {
  local pr="$1"; shift
  git -C "$REPO_171" checkout -q -- .
  rm -f "$REPO_171/.stub-calls"
  OUT_171=$(cd "$REPO_171" && PATH="$REPO_171/bin:$PATH" \
    FACTORY_LINT_COMMAND=true FACTORY_TEST_COMMAND=true FACTORY_COVERAGE_COMMAND=true \
    env -u FACTORY_RUN_MODE -u MAX_TURNS -u MAX_REVIEW_ITERATIONS PR_SHEPHERD=true STUB_PR_171="$pr" "$@" \
    bash "$REPO_171/scripts/run-pipeline.sh" 171 --no-telemetry 2>&1); RC_171=$?
  CALLS_171="$(cat "$REPO_171/.stub-calls" 2>/dev/null || echo 0)"
}

# assert_calls_171 <soll> <beschreibung>
assert_calls_171() { assert_true "$([ "$CALLS_171" = "$1" ]; echo $?)" "$2 (Versuche: $CALLS_171)"; }

mk_repo_171

# AK171.1 – PR gemergt bzw. Auto-Merge eingeschaltet
for case_171 in "gemergt|$MERGED_171" "Auto-Merge|$AUTO_171"; do
  run_171 "${case_171#*|}"
  assert_exit 0 "$RC_171" "#171 AK1 (${case_171%%|*}): der Lauf endet mit Exit 0"
  assert_calls_171 1 "#171 AK1 (${case_171%%|*}): kein weiterer Versuch"
  assert_contains_286 "$OUT_171" "$TOLERATED_171" "#171 AK1 (${case_171%%|*}): die Ausgabe nennt den tolerierten Abbruch"
  assert_contains_286 "$OUT_171" "Endzustand verifiziert" "#171 AK1 (${case_171%%|*}): die Endzustands-Verifikation läuft danach"
  assert_absent "$OUT_171" "$NO_RERUN_171" "#171 AK5 (${case_171%%|*}): kein Hinweis zum Fortsetzen bei Erfolg"
done

# AK171.1 – Remote-Branch nach dem Merge gelöscht: MERGED greift vor der Push-Prüfung
branch_171="$(git -C "$REPO_171" rev-parse --abbrev-ref HEAD)"
git -C "$REPO_171" update-ref -d "refs/remotes/origin/$branch_171"
run_171 "$MERGED_171"
assert_exit 0 "$RC_171" "#171 AK1: gelöschter Remote-Branch nach dem Merge zählt als erreicht"
assert_calls_171 1 "#171 AK1: gelöschter Remote-Branch – kein weiterer Versuch"
git -C "$REPO_171" fetch -q origin

# AK171.2 – Endzustand erst nach dem dritten Versuch
run_171 "$MERGED_171" STUB_REACHED_AT_171=3
assert_exit 0 "$RC_171" "#171 AK2: Endzustand nach Versuch 3 zählt als Erfolg"
assert_calls_171 3 "#171 AK2: die Versuche 1 und 2 wurden wiederholt"
assert_contains_286 "$OUT_171" "$TOLERATED_171" "#171 AK2: die Ausgabe nennt den tolerierten Abbruch"

# AK171.3/.5 – nicht erreicht: <lage>|<grund>|<pr-zustand>|<env>; STUB_RC_171=1 ist der Default und füllt nur das Feld
not_reached_171=(
  "offen ohne Auto-Merge|PR weder gemergt noch Auto-Merge scharfgeschaltet|$OPEN_171|STUB_RC_171=1"
  "gh nicht erreichbar|PR-Zustand nicht verifizierbar|$MERGED_171|STUB_GH_RC_171=1"
  "gemergt, Arbeitsbaum nicht sauber|Working Tree nicht sauber|$MERGED_171|STUB_DIRTY_171=1"
)
for case_171 in "${not_reached_171[@]}"; do
  IFS='|' read -r situation_171 reason_171 pr_171 env_171 <<< "$case_171"
  run_171 "$pr_171" "$env_171"
  assert_exit 1 "$RC_171" "#171 AK3 ($situation_171): Exit 1"
  assert_calls_171 3 "#171 AK3 ($situation_171): drei Versuche"
  assert_true "$([ "$(grep -cF "$reason_171" <<< "$OUT_171")" -eq 3 ]; echo $?)" \
    "#171 AK3 ($situation_171): die Ausgabe nennt je Versuch den Grund"
  after_171="$(sed -n '/failed after 3 attempts/,$p' <<< "$OUT_171")"
  assert_contains_286 "$after_171" "$HINT_171" "#171 AK5 ($situation_171): die Abschlussmeldung nennt $HINT_171"
  assert_contains_286 "$after_171" "$NO_RERUN_171" "#171 AK5 ($situation_171): und dass kein neuer Pipeline-Lauf nötig ist"
done

# AK171.4/.5 – Interrupt: sofortiger Stopp, auch bei erreichtem Endzustand und (bisheriges Verhalten) bei Exit 0
for case_171 in "Endzustand offen|$OPEN_171|1" "Endzustand erreicht|$MERGED_171|1" "Exit 0|$OPEN_171|0"; do
  IFS='|' read -r situation_171 pr_171 skill_rc_171 <<< "$case_171"
  run_171 "$pr_171" STUB_INTERRUPT_171=1 STUB_RC_171="$skill_rc_171"
  assert_true "$([ "$RC_171" -ne 0 ]; echo $?)" "#171 AK4 ($situation_171): Exit ≠ 0"
  assert_calls_171 1 "#171 AK4 ($situation_171): kein weiterer Versuch"
  assert_true "$(grep -qF 'Pipeline pausiert – CI_FAILURE: Testfall 171' "$REPO_171/tasks/task-171-guard.md"; echo $?)" \
    "#171 AK4 ($situation_171): Blocker-Eintrag in der Task-Datei"
  assert_absent "$OUT_171" "$TOLERATED_171" "#171 AK4 ($situation_171): der Schritt zählt nicht als Erfolg"
  after_171="$(sed -n '/\[INTERRUPT\]/,$p' <<< "$OUT_171")"
  assert_contains_286 "$after_171" "$HINT_171" "#171 AK5 ($situation_171): der Interrupt-Stopp nennt $HINT_171"
  assert_contains_286 "$after_171" "$NO_RERUN_171" "#171 AK5 ($situation_171): und dass kein neuer Pipeline-Lauf nötig ist"
done

# AK171.6 – anderer Skill: der Endzustand wäre erreicht, ändert aber nichts
run_171 "$MERGED_171" STUB_FAIL_171=refactor
assert_exit 1 "$RC_171" "#171 AK6: gescheitertes /refactor bleibt trotz erreichtem Endzustand rot"
assert_calls_171 3 "#171 AK6: /refactor behält drei Versuche"
assert_absent "$OUT_171" "$TOLERATED_171" "#171 AK6: kein tolerierter Abbruch bei /refactor"
assert_absent "$OUT_171" "$NO_RERUN_171" "#171 AK6: kein Hinweis zum Fortsetzen bei /refactor"
run_171 "$MERGED_171" STUB_FAIL_171=refactor STUB_INTERRUPT_171=1 STUB_RC_171=0
assert_calls_171 1 "#171 AK6: der Interrupt in /refactor stoppt nach dem ersten Versuch"
assert_contains_286 "$OUT_171" '[INTERRUPT] CI_FAILURE' "#171 AK6: der Interrupt in /refactor wurde ausgelöst"
assert_absent "$OUT_171" "$NO_RERUN_171" "#171 AK6: kein Hinweis zum Fortsetzen beim Interrupt in /refactor"

# AK171.7 – Limit aus den Defaults, MAX_TURNS sticht
run_171 "$MERGED_171"
assert_true "$(grep -qE 'Starte: /pr-shepherd 171 \(model: [^,]+, max 30 turns\)' <<< "$OUT_171"; echo $?)" \
  "#171 AK7: /pr-shepherd startet mit max 30 turns"
run_171 "$MERGED_171" MAX_TURNS=12
assert_true "$(grep -qE 'Starte: /pr-shepherd 171 \(model: [^,]+, max 12 turns\)' <<< "$OUT_171"; echo $?)" \
  "#171 AK7: MAX_TURNS hat Vorrang"

test_group_finish; exit $?
