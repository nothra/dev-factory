#!/usr/bin/env bash
# factory-lock-113-tests.sh – Testgruppe Factory-Issue #113: start-work.sh gibt bei --help/-h nur die Hilfe aus und lehnt
# eine mit '-' beginnende Beschreibung ab.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-113-tests.sh
# Jeder Lauf von start-work.sh geht über run_113 und damit über gh-Stub und Wegwerf-Repo – auch die Mutanten, die wirklich
# anlegen.

set -uo pipefail

TESTS_DIR_113="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_113 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_113/lib/$lib_113.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_113.sh (fail-closed)" >&2; exit 2; }
done
SCRIPTS_DIR_113="$(cd "$TESTS_DIR_113/../.." && pwd)"
SW_113="$SCRIPTS_DIR_113/start-work.sh"

echo ""
echo "Factory-Issue #113: start-work.sh --help und flag-artige Beschreibungen:"

TMP_113="$(mktemp -d)"
test_group_trap "$TMP_113"
REPO_113="$TMP_113/repo"
GH_LOG_113="$TMP_113/gh.log"
PREFLIGHT_MARK_113="$TMP_113/preflight-lief"

mkdir -p "$TMP_113/bin"
cat > "$TMP_113/bin/gh" <<'GHSTUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$GH_LOG_113"
[ "$1 $2" != "issue create" ] || echo "https://github.com/acme/demo/issues/901"
GHSTUB
chmod +x "$TMP_113/bin/gh"

mkdir -p "$REPO_113/scripts/project/checks/preflight.d"
git -C "$REPO_113" init -q -b main
git -C "$REPO_113" config user.email t@t
git -C "$REPO_113" config user.name t
cp "$SCRIPTS_DIR_113/../factory.defaults.yml" "$REPO_113/"
printf '#!/usr/bin/env bash\n: > "%s"\n' "$PREFLIGHT_MARK_113" > "$REPO_113/scripts/project/checks/preflight.d/10-marke.sh"
chmod +x "$REPO_113/scripts/project/checks/preflight.d/10-marke.sh"
git -C "$REPO_113" add -A
git -C "$REPO_113" commit -q -m init

# run_113 <skript> <arg…> – setzt OUT_113 (stdout), ERR_113 (stderr), RC_113 und WT_113 (Worktree-Basis, je Lauf neu).
# RUN_PATH_113 ersetzt den PATH des Laufs (Default: gh-Stub vor dem PATH der Suite).
run_113() {
  local script="$1" err="$TMP_113/stderr"; shift
  : > "$GH_LOG_113"; rm -f "$PREFLIGHT_MARK_113"
  WT_113="$(mktemp -d "$TMP_113/lauf.XXXXXX")/wt"
  OUT_113="$( cd "$REPO_113" && env -u FACTORY_ASPECT_LABELS -u FACTORY_ISSUE_LABEL -u FACTORY_NO_WORKTREE \
    GH_LOG_113="$GH_LOG_113" FACTORY_DIR="$REPO_113" FACTORY_REPO="acme/demo" \
    FACTORY_WORKTREE_BASE="$WT_113" FACTORY_WT_SKIP_INSTALL=1 \
    PATH="${RUN_PATH_113:-$TMP_113/bin:$PATH}" bash "$script" "$@" 2>"$err" )"; RC_113=$?
  ERR_113="$(cat "$err")"
}

repo_state_113() {
  git -C "$REPO_113" symbolic-ref HEAD
  git -C "$REPO_113" for-each-ref
  git -C "$REPO_113" worktree list --porcelain
  git -C "$REPO_113" status --porcelain --ignored
}

# usage_problems_113 <text> – was der Hilfe fehlt (beide Aufrufformen, jeder Branch-Typ)
usage_problems_113() {
  local types
  missing_statements "$1" 'start-work.sh <kurzbeschreibung> [branch-typ]' 'start-work.sh <issue-id> <kurzbeschreibung> [branch-typ]'
  types="$(grep_in "$1" -F 'branch-typ:')"
  missing_statements "$types" feature fix improvement hotfix chore docs test refactor
}

# untouched_problems_113 <repo-zustand vor dem Lauf> – was der letzte Lauf angelegt oder angestoßen hat
untouched_problems_113() {
  [ ! -s "$GH_LOG_113" ] || echo "gh-Aufruf"
  [ ! -e "$PREFLIGHT_MARK_113" ] || echo "Preflight lief"
  [ ! -e "$WT_113" ] || echo "Worktree angelegt"
  [ "$(repo_state_113)" = "$1" ] || echo "Repo-Zustand verändert"
}

# help_problems_113 <skript> <arg…> – Abweichungen vom Ergebnis „nur Hilfe" (AK1); leer = erfüllt
help_problems_113() {
  local before; before="$(repo_state_113)"
  run_113 "$@"
  [ "$RC_113" -eq 0 ] || echo "Exit $RC_113"
  [ -z "$ERR_113" ] || echo "stderr: $ERR_113"
  ! grep_in "$OUT_113" -qF 'Fehler:' || echo "Zeile Fehler:"
  usage_problems_113 "$OUT_113"
  untouched_problems_113 "$before"
}

# error_problems_113 <skript> <erwartete meldung> <arg…> – Abweichungen vom Ergebnis „Fehler mit Aufrufformen"; leer = erfüllt
error_problems_113() {
  local script="$1" message="$2" before; shift 2
  before="$(repo_state_113)"
  run_113 "$script" "$@"
  [ "$RC_113" -eq 1 ] || echo "Exit $RC_113"
  missing_statements "$OUT_113" 'Fehler:' "$message"
  ! grep_in "$OUT_113" -qF '\033[0;31mFehler' || echo "Farbcode steht als Text in der Ausgabe"
  usage_problems_113 "$OUT_113"
  untouched_problems_113 "$before"
}

# reject_problems_113 <skript> <abgelehntes argument> <arg…> – Abweichungen vom Ergebnis „abgelehnt" (AK5); leer = erfüllt
reject_problems_113() {
  local script="$1" rejected="$2"; shift 2
  error_problems_113 "$script" "Ungültige Beschreibung '${rejected}'" "$@"
}

# assert_no_problems_113 <abweichungen> <beschreibung>
# Backslashes verdoppelt: assert_true gibt die Beschreibung per 'echo -e' aus, '\c' schnitte sie sonst ab.
assert_no_problems_113() {
  local desc="#113 $2${1:+ – Abweichung: ${1//$'\n'/ | }}"
  assert_true "$([ -z "$1" ]; echo $?)" "${desc//\\/\\\\}"
}

assert_no_problems_113 "$(help_problems_113 "$SW_113" --help)" "AK1: '--help' gibt nur die Hilfe aus"
assert_no_problems_113 "$(help_problems_113 "$SW_113" -h)" "AK1: '-h' gibt nur die Hilfe aus"
assert_no_problems_113 "$(help_problems_113 "$SW_113" 113 --help)" "AK2: '113 --help' gibt nur die Hilfe aus"
assert_no_problems_113 "$(help_problems_113 "$SW_113" demo --help)" "AK2: 'demo --help' gibt nur die Hilfe aus"
assert_no_problems_113 "$(help_problems_113 "$SW_113" 113 demo fix -h)" "AK2: '113 demo fix -h' gibt nur die Hilfe aus"
assert_no_problems_113 "$(help_problems_113 "$SW_113" --labels unbekannt --help)" "AK3: Hilfe vor unbekanntem Aspekt-Label"
assert_no_problems_113 "$(help_problems_113 "$SW_113" --labels --help)" "AK3: Hilfe vor fehlendem --labels-Wert"
assert_no_problems_113 "$(help_problems_113 "$SW_113" demo ungueltiger-typ --help)" "AK3: Hilfe vor ungültigem Branch-Typ"
assert_no_problems_113 "$(help_problems_113 "$SW_113" --force --help)" "AK3: Hilfe vor abgelehnter Beschreibung"
assert_no_problems_113 "$(help_problems_113 "$SW_113" 113 --force -h)" "AK3: Hilfe vor abgelehnter Beschreibung im ID-Modus"

# AK4: PATH nur mit den Werkzeugen, die das Skript bis zur Hilfe braucht – ohne gh und yq, egal wo sie installiert sind.
BIN_113="$TMP_113/bin-ohne-gh-yq"
mkdir -p "$BIN_113"
for tool_113 in bash dirname; do ln -s "$(type -P "$tool_113")" "$BIN_113/$tool_113"; done
found_113="$(env PATH="$BIN_113" bash -c 'command -v bash; command -v gh; command -v yq')"
assert_true "$([ "$found_113" = "$BIN_113/bash" ]; echo $?)" "#113 AK4 (Kontrolle): der Test-PATH enthält weder gh noch yq"
assert_no_problems_113 "$(RUN_PATH_113="$BIN_113"; help_problems_113 "$SW_113" --help)" "AK4: '--help' ohne gh und yq gibt nur die Hilfe aus"

# AK5: '-n'/'-e' (echo-Optionen) und '-x\c' (Backslash-Folge, Fehlerszenario 2) müssen wörtlich in der Meldung stehen.
# '-help', '-hx', '--helper': nur exakt '--help'/'-h' ist die Hilfe.
for arg_113 in --force -x - -- -n -e '-x\c' '--help me' -help -hx --helper; do
  assert_no_problems_113 "$(reject_problems_113 "$SW_113" "$arg_113" "$arg_113")" "AK5: Beschreibung '${arg_113}' wird abgelehnt"
done
assert_no_problems_113 "$(reject_problems_113 "$SW_113" --force 113 --force)" "AK6: ID-Modus, Beschreibung '--force' wird abgelehnt"
for arg_113 in - --; do
  assert_no_problems_113 "$(reject_problems_113 "$SW_113" "$arg_113" 113 "$arg_113")" "AK6: ID-Modus, Beschreibung '${arg_113}' wird abgelehnt"
done
assert_no_problems_113 "$(reject_problems_113 "$SW_113" '-x\c' 113 '-x\c' fix)" 'AK6: ID-Modus, Beschreibung -x\c wird wörtlich abgelehnt'

# Die Fehlerfälle, die schon vorher über usage_error() liefen, behalten Meldung, Exit 1 und Aufrufformen.
assert_no_problems_113 "$(error_problems_113 "$SW_113" 'Beschreibung (oder Issue-ID + Beschreibung) erforderlich')" "Aufruf ohne Argument bleibt ein Fehler"
assert_no_problems_113 "$(error_problems_113 "$SW_113" 'Im ID-Modus ist eine Beschreibung erforderlich' 113)" "ID-Modus ohne Beschreibung bleibt ein Fehler"
assert_no_problems_113 "$(error_problems_113 "$SW_113" '--labels erwartet einen Wert' demo --labels)" "--labels ohne Wert bleibt ein Fehler"

# assert_created_113 <beschreibung> <branch> <arg…> – der Lauf legt Worktree und Task-Datei an
assert_created_113() {
  local what="#113 $1" branch="$2"; shift 2
  run_113 "$SW_113" "$@"
  assert_exit 0 "$RC_113" "$what → exit 0"
  assert_true "$([ -f "$WT_113/${branch/\//-}/tasks/task-${branch#*/}.md" ]; echo $?)" "$what: Worktree und Task-Datei angelegt"
}
# assert_gh_received_113 <beschreibung> <gh-argumente> – prüft den gh-Aufruf des letzten Laufs
assert_gh_received_113() { assert_contains_286 "$(cat "$GH_LOG_113")" "$2" "#113 $1: gh erhält '$2'"; }

assert_created_113 "AK7: 'user-login'" feature/901-user-login user-login
# Gegenprobe zu untouched_problems_113: die Marke entsteht, sobald ein Lauf den Preflight erreicht.
assert_true "$([ -e "$PREFLIGHT_MARK_113" ]; echo $?)" "#113 (Kontrolle): ein gültiger Lauf führt den Fixture-Preflight aus"
assert_created_113 "AK7: '--help' im Inneren" feature/901-start-work---help-behandeln "start-work --help behandeln"

# AK8: Aspekt-Labels werden gegen die Config geprüft, das braucht yq (ADR-009).
if [ "$HAS_YQ" = 1 ]; then
  LABEL_ARGS_113='--label security --label test'
  assert_created_113 "AK8: --labels a,b vorn" fix/901-lbl-a --labels security,test lbl-a fix
  assert_gh_received_113 "AK8: --labels a,b vorn" "$LABEL_ARGS_113"
  assert_created_113 "AK8: --labels a,b hinten" fix/901-lbl-b lbl-b fix --labels security,test
  assert_gh_received_113 "AK8: --labels a,b hinten" "$LABEL_ARGS_113"
  assert_created_113 "AK8: --labels=a,b vorn" fix/901-lbl-c --labels=security,test lbl-c fix
  assert_gh_received_113 "AK8: --labels=a,b vorn" "$LABEL_ARGS_113"
  assert_created_113 "AK8: --labels=a,b hinten" fix/901-lbl-d lbl-d fix --labels=security,test
  assert_gh_received_113 "AK8: --labels=a,b hinten" "$LABEL_ARGS_113"
  assert_created_113 "AK8: --labels im ID-Modus" feature/113-lbl-e --labels security 113 lbl-e
  assert_gh_received_113 "AK8: --labels im ID-Modus" "issue view 113"
  # Beschreibung = Positionsargument nach dem Herauslösen von --labels (Spec → „Begriffe").
  assert_no_problems_113 "$(reject_problems_113 "$SW_113" --force --labels security --force)" "AK5: Ablehnung auch hinter --labels a"
  assert_no_problems_113 "$(reject_problems_113 "$SW_113" --force --labels=security,test 113 --force)" "AK6: Ablehnung auch hinter --labels=a,b"
else
  skip_yq "#113 AK5/AK6/AK8: --labels vor und nach den Positionsargumenten"
fi

# AK9 Mutationsbeleg: ohne die jeweilige Prüfzeile melden dieselben Prüfungen Abweichungen.
mkdir -p "$TMP_113/mut/scripts/lib"
cp "$SCRIPTS_DIR_113/lib/"*.sh "$TMP_113/mut/scripts/lib/"
# mutant_113 <name> <zeilenanfang ohne Einrückung> – Kopie mit ':' statt der Zeile; setzt MUT_113
mutant_113() {
  MUT_113="$TMP_113/mut/scripts/$1.sh"
  head="$2" awk '{ line = $0; sub(/^[[:space:]]+/, "", line) } index(line, ENVIRON["head"]) == 1 { print ":"; next } { print }' \
    "$SW_113" > "$MUT_113"
  assert_true "$([ "$(diff "$SW_113" "$MUT_113" | grep -c '^<')" -eq 1 ] && bash -n "$MUT_113"; echo $?)" \
    "#113 AK9 (Mutation $1): genau eine Zeile ersetzt, Kopie syntaktisch gültig"
}
# assert_mutant_red_113 <abweichungen> <erwartete abweichung> <beschreibung>
assert_mutant_red_113() { assert_contains_286 "$1" "$2" "#113 AK9 (Mutation): $3 (der Test oben wäre rot)"; }

mutant_113 ohne-hilfe 'case "$arg" in --help|-h)'
assert_mutant_red_113 "$(help_problems_113 "$MUT_113" --help)" 'Zeile Fehler:' "ohne Hilfe-Erkennung ist '--help' ein Fehler"
assert_mutant_red_113 "$(help_problems_113 "$MUT_113" 113 -h)" 'Zeile Fehler:' "ohne Hilfe-Erkennung ist '113 -h' ein Fehler"
assert_mutant_red_113 "$(help_problems_113 "$MUT_113" --labels --help)" 'Zeile Fehler:' "ohne Hilfe-Erkennung ist '--labels --help' ein Fehler"
mutant_113 ohne-bindestrich-pruefung '[[ "$RAW_DESC" != -* ]]'
assert_mutant_red_113 "$(reject_problems_113 "$MUT_113" --force --force)" 'Worktree angelegt' "ohne Bindestrich-Prüfung legt '--force' an"
assert_mutant_red_113 "$(reject_problems_113 "$MUT_113" --force 113 --force)" 'Worktree angelegt' "ohne Bindestrich-Prüfung legt '113 --force' an"

test_group_finish; exit $?
