#!/usr/bin/env bash
# factory-lock-101-tests.sh – Testgruppe Factory-Issue #101: pre-push.sh bewertet die Ziel-Refs des Pushs statt des
# aktuellen Branches (Factory-ADR-070). Reiner Tag-Push vom Checkout auf main ist erlaubt und überspringt die Suiten,
# `<lokal>:main` wird lokal blockiert, ein Handaufruf ohne Ref-Angaben verhält sich wie zuvor.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-101-tests.sh
# Offline: pre-push.sh läuft als Kopie in einer Wegwerf-Wurzel (nie gegen das echte Repo), die Gate-Kommandos und ein
# pre-push.d-Check sind Stubs, die in ein Protokoll schreiben, ob sie liefen und welchen Wert FACTORY_PUSH_TAGS_ONLY hatte.

set -uo pipefail

TESTS_DIR_101="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_101 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_101/lib/$lib_101.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_101.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_101="$(cd "$TESTS_DIR_101/../../.." && pwd)"

echo ""
echo "Factory-Issue #101: pre-push.sh bewertet die Ziel-Refs (Factory-ADR-070):"

TMP_101="$(mktemp -d)"
trap 'rm -rf "$TMP_101"' EXIT

# ── Fixture: Gate-Kopie in einer Wegwerf-Wurzel mit protokollierendem pre-push.d-Check ─────────────────────────────────
ROOT_101="$TMP_101/wurzel"
LOG_101="$TMP_101/lauf.log"
mkdir -p "$ROOT_101/scripts/checks" "$ROOT_101/scripts/lib" "$ROOT_101/scripts/project/checks/pre-push.d"
cp "$FACTORY_ROOT_101/scripts/checks/pre-push.sh" "$ROOT_101/scripts/checks/"
cp "$FACTORY_ROOT_101/scripts/lib/gate-config.sh" "$ROOT_101/scripts/lib/"
cp "$FACTORY_ROOT_101/factory.defaults.yml" "$ROOT_101/"
printf '#!/usr/bin/env bash\necho "projekt-check:${FACTORY_PUSH_TAGS_ONLY:-unset}" >> "%s"\n' "$LOG_101" \
  > "$ROOT_101/scripts/project/checks/pre-push.d/10-protokoll.sh"
chmod +x "$ROOT_101/scripts/project/checks/pre-push.d/10-protokoll.sh"
mk_feature_repo "$ROOT_101" feature/101-fixture

# Ref-Zeilen, wie git sie dem pre-push-Hook auf stdin übergibt: <local ref> <local sha> <remote ref> <remote sha>
ZERO_101="0000000000000000000000000000000000000000"
SHA_101="1111111111111111111111111111111111111111"
TAG_NEW_101="refs/tags/v1.0.0 $SHA_101 refs/tags/v1.0.0 $ZERO_101"
TAG_DEL_101="(delete) $ZERO_101 refs/tags/v0.9.0 $SHA_101"
FEATURE_101="refs/heads/fix/xyz $SHA_101 refs/heads/fix/xyz $ZERO_101"
HEAD_TO_MAIN_101="refs/heads/fix/xyz $SHA_101 refs/heads/main $SHA_101"
HEAD_TO_MASTER_101="refs/heads/fix/xyz $SHA_101 refs/heads/master $SHA_101"
DEL_MAIN_101="(delete) $ZERO_101 refs/heads/main $SHA_101"
DEL_MASTER_101="(delete) $ZERO_101 refs/heads/master $SHA_101"
NOTES_101="refs/notes/commits $SHA_101 refs/notes/commits $ZERO_101"

# gate_env_101 – stubbt die Gate-Kommandos: Test- und Typecheck-Stub protokollieren ihren Lauf
gate_env_101() {
  printf '%s\n' "FACTORY_TEST_COMMAND=echo test-suite >> '$LOG_101'" \
    "FACTORY_TYPECHECK_COMMAND=echo typecheck >> '$LOG_101'" "FACTORY_FORMAT_COMMAND=true"
}

# gate_envs_101 – füllt das Array GATE_ENVS_101 mit den Stub-Zuweisungen aus gate_env_101
gate_envs_101() {
  local e
  GATE_ENVS_101=()
  while IFS= read -r e; do GATE_ENVS_101+=("$e"); done < <(gate_env_101)
}

# run_gate_101 <hook|manual> <branch> <stdin-text> [NAME=WERT …] – pre-push.sh auf <branch>: `hook` mit --hook und den
# Argumenten aus dem Hook-Rumpf, `manual` als Handaufruf ohne Argumente (stdin trägt dann bewusst Ref-Zeilen, die
# pre-push.sh nicht lesen darf). Ergebnis in OUT_101 (stdout+stderr) und RC_101; das Protokoll steht in LOG_101.
run_gate_101() {
  local mode="$1" branch="$2" input="$3" args=(); shift 3
  if [ "$mode" = hook ]; then args=(--hook origin git@example.invalid:o/r.git); fi
  gate_envs_101
  git -C "$ROOT_101" checkout -q -B "$branch"
  rm -f "$LOG_101"
  OUT_101="$(cd "$ROOT_101" && printf '%s' "$input" | env -u FACTORY_PUSH_TAGS_ONLY "${GATE_ENVS_101[@]}" "$@" \
    bash scripts/checks/pre-push.sh ${args[@]+"${args[@]}"} 2>&1)"
  RC_101=$?
}
run_hook_101() { run_gate_101 hook "$@"; }
run_manual_101() { run_gate_101 manual "$@"; }

log_has_101() { grep -qxF -- "$1" "$LOG_101" 2>/dev/null; }
suites_ran_101() { log_has_101 test-suite && log_has_101 projekt-check:unset; }

# ── AK1 / AK6: reiner Tag-Push vom Checkout auf main ──────────────────────────────────────────────────────────────────
run_hook_101 main "$TAG_NEW_101"$'\n'
assert_exit 0 "$RC_101" "#101 AK101.1: Checkout auf main, Push nur eines Tags → kein Fehler (Exit 0)"
assert_absent "$OUT_101" "Direkter Push" "#101 AK101.1: Check 7 meldet beim reinen Tag-Push keinen Direkt-Push"
assert_true "$(! log_has_101 test-suite; echo $?)" "#101 AK101.6: reiner Tag-Push → Test-Suite (commands.test) läuft nicht"
assert_true "$(log_has_101 projekt-check:1; echo $?)" "#101 AK101.6: reiner Tag-Push → pre-push.d erhält FACTORY_PUSH_TAGS_ONLY=1"
assert_contains_286 "$OUT_101" "Tests: übersprungen – reiner Tag-Push" "#101 AK101.6: die Ausgabe nennt den Skip der Test-Suite samt Grund"
assert_contains_286 "$OUT_101" "Projekt-Suiten (pre-push.d): übersprungen – reiner Tag-Push" \
  "#101 AK101.6: die Ausgabe nennt den Skip der Projekt-Suiten samt Grund (run_project_checks zeigt nur Fehlschläge)"
assert_true "$(log_has_101 typecheck; echo $?)" "#101 AK101.6: die übrigen Checks laufen beim reinen Tag-Push weiter (Typecheck)"

run_hook_101 main "$TAG_DEL_101"$'\n'"$TAG_NEW_101"$'\n'
assert_exit 0 "$RC_101" "#101 AK101.6: Löschen und Anlegen von Tags → Exit 0"
assert_true "$(! log_has_101 test-suite && log_has_101 projekt-check:1; echo $?)" \
  "#101 AK101.6: Tag-Löschen zählt als reiner Tag-Push → Suiten übersprungen"

# ── AK2 / AK4 / AK5: Ziel main/master ist rot ─────────────────────────────────────────────────────────────────────────
run_hook_101 fix/xyz "$HEAD_TO_MAIN_101"$'\n'
assert_exit 1 "$RC_101" "#101 AK101.2: HEAD:main vom Feature-Branch → blockiert (Exit 1)"
assert_contains_286 "$OUT_101" "Direkter Push auf main" "#101 AK101.2: Check 7 nennt den Ziel-Branch main"
run_hook_101 fix/xyz "$HEAD_TO_MASTER_101"$'\n'
assert_exit 1 "$RC_101" "#101 AK101.2: Ziel refs/heads/master → blockiert (Exit 1)"
assert_contains_286 "$OUT_101" "Direkter Push auf master" "#101 AK101.2: Check 7 nennt den Ziel-Branch master"

run_hook_101 fix/xyz "$TAG_NEW_101"$'\n'"$FEATURE_101"$'\n'"$HEAD_TO_MAIN_101"$'\n'
assert_exit 1 "$RC_101" "#101 AK101.4: mehrere Ziele, eines davon main → blockiert"
assert_contains_286 "$OUT_101" "Direkter Push auf main" "#101 AK101.4: Check 7 nennt main auch zwischen Tag- und Branch-Zielen"
assert_true "$(suites_ran_101; echo $?)" "#101 AK101.7: gemischter Push mit Branch-Ziel → Suiten laufen"

run_hook_101 fix/xyz "$DEL_MAIN_101"$'\n'
assert_exit 1 "$RC_101" "#101 AK101.5: Löschen von main auf dem Remote → blockiert"
assert_contains_286 "$OUT_101" "Direkter Push auf main" "#101 AK101.5: Check 7 nennt den gelöschten Haupt-Branch main"
run_hook_101 fix/xyz "$DEL_MASTER_101"$'\n'
assert_exit 1 "$RC_101" "#101 AK101.5: Löschen von master auf dem Remote → blockiert"
assert_contains_286 "$OUT_101" "Direkter Push auf master" "#101 AK101.5: Check 7 nennt den gelöschten Haupt-Branch"

# ── AK3: Checkout auf main, Ziel ist ein anderer Branch ───────────────────────────────────────────────────────────────
run_hook_101 main "$FEATURE_101"$'\n'
assert_exit 0 "$RC_101" "#101 AK101.3: Checkout auf main, Ziel refs/heads/fix/xyz → Check 7 grün (Exit 0)"
assert_absent "$OUT_101" "Direkter Push" "#101 AK101.3: kein Direkt-Push-Fehler für ein Feature-Ziel"
assert_true "$(suites_ran_101; echo $?)" "#101 AK101.7: Branch-Ziel → Test-Suite und pre-push.d laufen wie bisher (ohne Signal)"
assert_absent "$OUT_101" "übersprungen – reiner Tag-Push" "#101 AK101.7: Branch-Ziel → keine Skip-Meldung"

# ── AK7: gemischt Tag + Branch ────────────────────────────────────────────────────────────────────────────────────────
run_hook_101 fix/xyz "$TAG_NEW_101"$'\n'"$FEATURE_101"$'\n'
assert_exit 0 "$RC_101" "#101 AK101.7: Tag + Feature-Branch → Exit 0"
assert_true "$(suites_ran_101; echo $?)" "#101 AK101.7: Tag + Feature-Branch → Suiten laufen, kein FACTORY_PUSH_TAGS_ONLY"

# ── Fehlerszenario: Ziel weder Branch noch Tag ────────────────────────────────────────────────────────────────────────
run_hook_101 fix/xyz "$NOTES_101"$'\n'
assert_exit 0 "$RC_101" "#101 Fehlerszenario: refs/notes/* als Ziel → Check 7 grün"
assert_true "$(suites_ran_101; echo $?)" "#101 Fehlerszenario: refs/notes/* zählt nicht als reiner Tag-Push → Suiten laufen"
run_hook_101 main "$TAG_NEW_101"$'\n'"$NOTES_101"$'\n'
assert_true "$(suites_ran_101; echo $?)" "#101 Fehlerszenario: Tag + refs/notes/* → kein reiner Tag-Push, Suiten laufen"

# ── Fehlerszenario: fehlerhafte Ref-Zeilen → Check 7 rot, kein Suiten-Skip (fail-closed, ADR-070 §2) ─────────────────
for bad_101 in "refs/tags/v1 $SHA_101 refs/tags/v1|drei Felder" \
               "refs/tags/v1 $SHA_101 refs/tags/v1 $ZERO_101 zuviel|fünf Felder" \
               "v1 $SHA_101 v1 $ZERO_101|remote ref ohne refs/" \
               "|Leerzeile"; do
  line_101="${bad_101%|*}"
  run_hook_101 main "$TAG_NEW_101"$'\n'"$line_101"$'\n'
  assert_exit 1 "$RC_101" "#101 Fehlerszenario (${bad_101##*|}): fehlerhafte Ref-Zeile → Check 7 rot"
  assert_contains_286 "$OUT_101" "nicht auswertbar" "#101 Fehlerszenario (${bad_101##*|}): Meldung nennt nicht auswertbare Ref-Angaben"
  assert_true "$(suites_ran_101; echo $?)" "#101 Fehlerszenario (${bad_101##*|}): fehlerhafte Zeile → kein Suiten-Skip"
done
# Isoliert (Lesson „Negativ-Test auf den Ziel-Pfad isolieren"): auf einem Feature-Checkout ohne main-Ziel trägt allein die
# fehlerhafte Zeile das Rot, nicht der Fallback auf den aktuellen Branch.
run_hook_101 fix/xyz "v1 $SHA_101 v1 $ZERO_101"$'\n'
assert_exit 1 "$RC_101" "#101 Fehlerszenario: fehlerhafte Zeile auf Feature-Checkout → rot (kein stilles Grün)"
assert_absent "$OUT_101" "Direkter Push" "#101 Fehlerszenario: das Rot kommt aus der Ref-Prüfung, nicht aus einem main-Treffer"

# ── --hook ohne Zeilen: wie Handaufruf (ADR-070 §2) ───────────────────────────────────────────────────────────────────
run_hook_101 main ""
assert_exit 1 "$RC_101" "#101 ADR-070 §2: --hook ohne Ref-Zeilen auf main → Check 7 wie Handaufruf rot"
assert_contains_286 "$OUT_101" "Direkter Push auf main" "#101 ADR-070 §2: --hook ohne Ref-Zeilen nennt den aktuellen Branch main"
run_hook_101 fix/xyz ""
assert_exit 0 "$RC_101" "#101 ADR-070 §2: --hook ohne Ref-Zeilen auf Feature-Branch → grün"
assert_true "$(suites_ran_101; echo $?)" "#101 ADR-070 §2: --hook ohne Ref-Zeilen → Suiten laufen"

# ── Geerbtes Signal schaltet keine Suite ab (ADR-070 §3) ──────────────────────────────────────────────────────────────
run_hook_101 fix/xyz "$FEATURE_101"$'\n' FACTORY_PUSH_TAGS_ONLY=1 \
  "FACTORY_TEST_COMMAND=echo test-suite:\${FACTORY_PUSH_TAGS_ONLY:-unset} >> '$LOG_101'"
assert_true "$(log_has_101 projekt-check:unset; echo $?)" "#101 ADR-070 §3: geerbtes FACTORY_PUSH_TAGS_ONLY=1 bei Branch-Push → pre-push.d sieht es nicht"
assert_true "$(log_has_101 test-suite:unset; echo $?)" "#101 ADR-070 §3: geerbtes FACTORY_PUSH_TAGS_ONLY=1 ist schon für Check 1 (commands.test) entfernt"
run_manual_101 fix/xyz "" FACTORY_PUSH_TAGS_ONLY=1
assert_true "$(suites_ran_101; echo $?)" "#101 ADR-070 §3: geerbtes FACTORY_PUSH_TAGS_ONLY=1 beim Handaufruf → Suiten laufen, Signal entfernt"

# ── AK8: Handaufruf ohne Ref-Angaben wie bisher (stdin wird ignoriert) ────────────────────────────────────────────────
run_manual_101 main "$TAG_NEW_101"$'\n'
assert_exit 1 "$RC_101" "#101 AK101.8: Handaufruf auf main → Check 7 rot, auch wenn stdin eine Tag-Zeile trägt"
assert_contains_286 "$OUT_101" "Direkter Push auf main" "#101 AK101.8: Handaufruf nennt den aktuellen Branch"
assert_true "$(suites_ran_101; echo $?)" "#101 AK101.8: Handaufruf → Suiten laufen wie bisher"
run_manual_101 fix/xyz "$HEAD_TO_MAIN_101"$'\n'
assert_exit 0 "$RC_101" "#101 AK101.8: Handaufruf auf Feature-Branch → grün (stdin mit main-Ziel wird nicht gelesen)"

# ── AK9: Handaufruf wartet nicht auf Eingabe ──────────────────────────────────────────────────────────────────────────
# stdin ist ein FIFO, dessen Schreibende offen bleibt: wer es liest, blockiert. Die Zeitgrenze liegt weit über der Laufzeit
# des Gates mit Stubs; ein Lesen von stdin ließe den Lauf bis zum Abbruch hängen.
FIFO_101="$TMP_101/stdin.fifo"
mkfifo "$FIFO_101"
exec 7<> "$FIFO_101"
gate_envs_101
git -C "$ROOT_101" checkout -q -B fix/xyz
(cd "$ROOT_101" && exec env -u FACTORY_PUSH_TAGS_ONLY "${GATE_ENVS_101[@]}" bash scripts/checks/pre-push.sh < "$FIFO_101" > /dev/null 2>&1) &
pid_101=$!
waited_101=0
while kill -0 "$pid_101" 2>/dev/null && [ "$waited_101" -lt 150 ]; do sleep 0.2; waited_101=$((waited_101 + 1)); done
if kill -0 "$pid_101" 2>/dev/null; then
  kill "$pid_101" 2>/dev/null; wait "$pid_101" 2>/dev/null
  assert_true 1 "#101 AK101.9: Handaufruf mit offenem stdin endet ohne auf Eingabe zu warten (hing > 30 s)"
else
  wait "$pid_101"; rc_101=$?
  assert_exit 0 "$rc_101" "#101 AK101.9: Handaufruf mit offenem stdin endet ohne auf Eingabe zu warten"
fi
exec 7>&-

# ── E2E über echtes git push und den installierten Hook-Rumpf (install-hooks.sh, ADR-042) ────────────────────────────
# Isoliert von der Git-Konfiguration des Rechners: ein globales core.hooksPath ließe install-hooks.sh fail-closed abbrechen.
E2E_101="$TMP_101/e2e"
REMOTE_101="$TMP_101/remote.git"
mkdir -p "$E2E_101/scripts/checks" "$E2E_101/scripts/lib"
cp "$FACTORY_ROOT_101/scripts/install-hooks.sh" "$E2E_101/scripts/"
cp "$FACTORY_ROOT_101/scripts/checks/pre-push.sh" "$E2E_101/scripts/checks/"
cp "$FACTORY_ROOT_101/scripts/lib/gate-config.sh" "$E2E_101/scripts/lib/"
cp "$FACTORY_ROOT_101/factory.defaults.yml" "$E2E_101/"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
git init -q --bare "$REMOTE_101"
mk_feature_repo "$E2E_101" main
git -C "$E2E_101" remote add origin "$REMOTE_101"
bash "$E2E_101/scripts/install-hooks.sh" > /dev/null 2>&1
assert_exit 0 "$?" "#101 E2E (Vorbedingung): install-hooks.sh installiert die Hooks in der Wegwerf-Wurzel"
git -C "$E2E_101" tag v9.9.9
# push_101 <git-push-argumente…> – echter Push über den installierten pre-push-Hook; Protokoll in LOG_101
push_101() {
  gate_envs_101
  rm -f "$LOG_101"
  OUT_101="$(cd "$E2E_101" && env -u FACTORY_PUSH_TAGS_ONLY "${GATE_ENVS_101[@]}" git push -q origin "$@" 2>&1)"
  RC_101=$?
}
push_101 v9.9.9
assert_exit 0 "$RC_101" "#101 E2E AK101.1: git push origin <tag> vom Checkout auf main geht durch den Hook"
assert_true "$(! log_has_101 test-suite && log_has_101 typecheck; echo $?)" "#101 E2E AK101.6: Tag-Push über den Hook überspringt nur die Test-Suite"
git -C "$E2E_101" checkout -q -b fix/xyz
push_101 HEAD:main
assert_exit 1 "$RC_101" "#101 E2E AK101.2: git push origin HEAD:main vom Feature-Branch wird vom Hook blockiert"
assert_contains_286 "$OUT_101" "Direkter Push auf main" "#101 E2E AK101.2: der Block kommt aus Check 7 (Ziel-Ref main)"
assert_true "$(! git -C "$REMOTE_101" rev-parse -q --verify refs/heads/main > /dev/null; echo $?)" \
  "#101 E2E AK101.2: refs/heads/main kommt auf dem Remote nicht an"
push_101 fix/xyz
assert_exit 0 "$RC_101" "#101 E2E AK101.7: Feature-Branch-Push geht durch, Suiten laufen"
assert_true "$(log_has_101 test-suite; echo $?)" "#101 E2E AK101.7: beim Feature-Branch-Push läuft die Test-Suite"
unset GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM

test_group_finish; exit $?
