#!/usr/bin/env bash
# factory-lock-118-tests.sh – Testgruppe Factory-Issue #118: Status- und Abbruchzeile zwischen den Schritten von
# run-pipeline.sh, geprüft an der Ausgabe echter Pipeline-Läufe in einem Wegwerf-Repo, sowie die Anweisung in pipeline.md.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-118-tests.sh
# Liest nur Dateien der Seite `factory`.

set -uo pipefail

TESTS_DIR_118="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_118 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_118/lib/$lib_118.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_118.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_118="$(cd "$TESTS_DIR_118/../../.." && pwd)"
# Diese vier Namen erwarten _mk_pipe_repo/scaffold_310 aus lib/assert-helpers.sh.
SCRIPTS_DIR="$FACTORY_ROOT_118/scripts"
CHECKS_DIR="$SCRIPTS_DIR/checks"
PIPELINE="$SCRIPTS_DIR/run-pipeline.sh"
DEFAULTS="$FACTORY_ROOT_118/factory.defaults.yml"

TMP_118="$(mktemp -d)"
test_group_trap "$TMP_118"

echo ""
echo "Factory-Issue #118: Dauer-Format und Skill-Anweisung:"

# AK118.6: die Funktion wird aus dem echten Skript extrahiert, nicht nachgebaut.
format_duration_118="$(awk '/^format_duration\(\) \{/ { inside = 1 } inside { print } inside && /^\}/ { exit }' "$PIPELINE")"
assert_true "$([ -n "$format_duration_118" ]; echo $?)" "#118 AK6: format_duration ist aus run-pipeline.sh extrahierbar"
for case_118 in "0:0m00s" "3:0m03s" "252:4m12s" "3599:59m59s" "3600:1h00m00s" "3723:1h02m03s"; do
  got_118="$(eval "$format_duration_118"; format_duration "${case_118%%:*}" 2>&1)"
  assert_true "$([ "$got_118" = "${case_118#*:}" ]; echo $?)" \
    "#118 AK6: ${case_118%%:*} s → ${case_118#*:} (erhalten: ${got_118})"
done

# AK118.10: Anweisung im Skill; AK118.11: Schritt-Reihenfolge, seit #117 im Pipeline-Diagramm von OPERATING.md
PIPELINE_SKILL_118="$FACTORY_ROOT_118/.claude/commands/pipeline.md"
skill_flat_118="$(flat_286 "$PIPELINE_SKILL_118")"
# shellcheck disable=SC2016 # Backticks und $ARGUMENTS sind wörtlicher Skill-Text
assert_contains_286 "$skill_flat_118" 'Starte `bash scripts/run-pipeline.sh $ARGUMENTS` im Hintergrund, mit `timeout: 7200000`' \
  "#118 AK10: pipeline.md weist an, das Skript im Hintergrund und mit dem höchsten Zeitlimit zu starten"
assert_contains_286 "$skill_flat_118" "Gib jede Status- und Abbruchzeile unverändert an den Benutzer weiter, sobald sie erscheint" \
  "#118 AK10: pipeline.md weist an, jede Status- und Abbruchzeile weiterzugeben"
# shellcheck disable=SC2016 # wie oben
assert_absent "$skill_flat_118" 'von `scripts/run-pipeline.sh` aufgerufen' \
  "#118 AK10: pipeline.md behauptet nicht, das Skript rufe den Skill auf"
# shellcheck disable=SC2016 # wie oben
assert_contains_286 "$(flat_286 "$FACTORY_ROOT_118/docs/factory/FACTORY.md")" \
  'Einzige Ausnahme: Auf Wunsch des Benutzers startet eine interaktive Session `scripts/run-pipeline.sh` über `/pipeline`' \
  "#118 AK10: das Kernprinzip in FACTORY.md erlaubt den Start der Pipeline über /pipeline"
want_steps_118='Schritt 1: /implement
Schritt 2: /review
Schritt 3: /test
Schritt 4: /refactor
Schritt 5: /security-review
Schritt 6: /codify
Schritt 7: /pr-shepherd'
assert_true "$([ "$(grep -oE '\["Schritt [0-9]+: /[a-z-]+' "$FACTORY_ROOT_118/docs/factory/OPERATING.md" | cut -c3-)" = "$want_steps_118" ]; echo $?)" \
  "#118 AK11: OPERATING.md nennt die Schritte in der Reihenfolge des Skripts"

REPO_118="$TMP_118/repo"

# mk_repo_118 – Wegwerf-Repo mit gepushtem Stand und einem claude-Stub, den Umgebungsvariablen steuern: STUB_REWORK_118=1
# lehnt das erste Review nach messbaren 2 s ab; STUB_FAIL_118/STUB_INTERRUPT_118 nennen das Skill, das scheitert bzw. einen Interrupt
# signalisiert; STUB_FLAKY_118 nennt das Skill, dessen erster Versuch nach messbaren 2 s scheitert; STUB_SECURITY_118
# überschreibt den Security-Verdict. Der Aufrufzähler hält die Reports frisch.
mk_repo_118() {
  scaffold_310 "$REPO_118" 118
  printf '# SKILL-pr-shepherd mock\n' > "$REPO_118/.claude/commands/pr-shepherd.md"
  cat > "$REPO_118/bin/claude" <<'STUB118'
#!/bin/sh
calls=$(cat "$PWD/.stub-calls" 2>/dev/null || echo 0); calls=$((calls + 1)); echo "$calls" > "$PWD/.stub-calls"
case "$*" in *"SKILL-${STUB_FAIL_118:-keins} "*) exit 1 ;; esac
case "$*" in
  *"SKILL-${STUB_FLAKY_118:-keins} "*)
    [ -f "$PWD/.stub-flaked" ] || { : > "$PWD/.stub-flaked"; /bin/sleep 2; exit 1; } ;;
esac
case "$*" in
  *"SKILL-${STUB_INTERRUPT_118:-keins} "*)
    bash "$PWD/scripts/raise-interrupt.sh" 118 MISSING_INFO "Testfall 118" "Angabe ergänzen" >/dev/null ;;
esac
case "$*" in
  *SKILL-security-review*)
    printf '## Ergebnis\n%s\nAufruf %s\n' "${STUB_SECURITY_118:-PASSED}" "$calls" > "$PWD/tasks/security-118.md" ;;
  *SKILL-review*)
    reviews=$(cat "$PWD/.stub-reviews" 2>/dev/null || echo 0); reviews=$((reviews + 1)); echo "$reviews" > "$PWD/.stub-reviews"
    verdict=APPROVED
    [ "${STUB_REWORK_118:-0}" = 1 ] && [ "$reviews" -eq 1 ] && { verdict=NEEDS_REWORK; /bin/sleep 2; }
    printf '## Empfehlung\n%s\nAufruf %s\n' "$verdict" "$calls" > "$PWD/tasks/review-118.md" ;;
esac
exit 0
STUB118
  chmod +x "$REPO_118/bin/claude"
  commit_310 "$REPO_118"
  git init --bare -q "$TMP_118/origin.git"
  git -C "$REPO_118" remote add origin "$TMP_118/origin.git"
  git -C "$REPO_118" push -q -u origin HEAD 2>/dev/null
}

# commit_change_118 <message> – Änderungen an getrackten Dateien im Wegwerf-Repo committen
commit_change_118() { git -C "$REPO_118" -c user.email=t@t -c user.name=t commit -qam "$1"; }

# run_118 "<pipeline-argumente>" [env-argumente…] – echter Lauf in $REPO_118; Ausgabe OUT_118, Exit-Code RC_118.
# Getrackte Dateien werden vorher zurückgesetzt: ein Interrupt-Lauf trägt einen Blocker in die Task-Datei ein.
run_118() {
  local pipeline_args="$1"; shift
  git -C "$REPO_118" checkout -q -- .
  rm -f "$REPO_118/.stub-reviews" "$REPO_118/.stub-flaked"
  # shellcheck disable=SC2086 # Wort-Trennung der Pipeline-Argumente ist gewollt
  OUT_118=$(cd "$REPO_118" && PATH="$REPO_118/bin:$PATH" \
    FACTORY_LINT_COMMAND=true FACTORY_TEST_COMMAND=true FACTORY_COVERAGE_COMMAND=true \
    env -u PR_SHEPHERD -u FACTORY_RUN_MODE -u MAX_REVIEW_ITERATIONS "$@" \
    bash "$REPO_118/scripts/run-pipeline.sh" $pipeline_args 2>&1); RC_118=$?
}

# events_118 [meldung] – Ereignisfolge des letzten Laufs: Skill-Starts, Status- und Abbruchzeilen im vollen Format (Uhrzeit,
# Dauern, keine Farbcodes), Metrik-Erhebung und optional die Fehlermeldung. Eine Zeile mit „gesamt <zahl>", die das Format
# verfehlt, erscheint als „formatfehler". `dur` bringt eine eigene Gruppe mit und steht zweimal im Muster – daher ist der
# Nachfolger `\4`.
events_118() {
  local esc clock='[0-2][0-9]:[0-5][0-9]:[0-5][0-9]' dur='([0-9]+h[0-5][0-9]m|[0-9]+m)[0-5][0-9]s'
  esc="$(printf '\033')"
  sed -nE \
    -e "s#^${esc}\[[0-9;]*m→ Starte: (/[a-z-]+) .*#start \1#p;t" \
    -e "s#^${clock} (/[a-z-]+) abgeschlossen \(${dur}\) · gesamt ${dur} · als Nächstes: (/[a-z-]+|Abschluss)\$#fertig \1 > \4#p;t" \
    -e "s#^${clock} (/[a-z-]+|Abschluss) abgebrochen \(${dur}\) · gesamt ${dur}\$#abbruch \1#p;t" \
    -e "s#.*gesamt [0-9].*#formatfehler#p;t" \
    -e "s#.*Prozess-Metriken (erheben|übersprungen).*#metriken#p;t" \
    -e "s#.*${1:-KEINE-MELDUNG-118}.*#meldung#p" <<< "$OUT_118"
}

# assert_events_118 <ist> <soll> <beschreibung> – Vergleich der ganzen Folge; bei Abweichung steht das Ist in der Ausgabe
assert_events_118() {
  local rc=0
  [ "$1" = "$2" ] || { rc=1; printf 'Ereignisse:\n%s\n' "$1"; }
  assert_true "$rc" "$3"
}

# durations_118 – je Statuszeile „<schritt> <schrittdauer in s> <gesamtlaufzeit in s>"
durations_118() {
  awk '
    function seconds(text,  parts, n, i, total) {
      gsub(/[()s]/, "", text); n = split(text, parts, /[hm]/); total = 0
      for (i = 1; i <= n; i++) total = total * 60 + parts[i]
      return total
    }
    / abgeschlossen \(.* gesamt / { print $2, seconds($4), seconds($7) }' <<< "$OUT_118"
}

# assert_no_lines_118 <lage> – FS118.3: Exit 1, aber weder Schritt-Start noch Status-/Abbruchzeile
assert_no_lines_118() {
  assert_exit 1 "$RC_118" "#118 FS3: $1 endet mit Exit 1"
  # Die Metrik-Erhebung zählt nicht: sie läuft, sobald der Preflight bestanden ist.
  assert_events_118 "$(events_118 | grep -v '^metriken$')" "" "#118 FS3: $1 erzeugt weder Status- noch Abbruchzeile"
}

echo ""
echo "Factory-Issue #118 E2E: Status- und Abbruchzeilen in echten Pipeline-Läufen:"
if [ "$HAS_YQ" != 1 ]; then
  skip_yq "#118 E2E: Status- und Abbruchzeilen (AK1–AK7, AK12, FS1–FS4)"
  test_group_finish; exit $?
fi

mk_repo_118

# Folge ab dem bestandenen Review, ohne PR Shepherd
after_review_118='start /test
fertig /test > /refactor
start /refactor
fertig /refactor > /security-review
start /security-review
fertig /security-review > /codify
start /codify
fertig /codify > Abschluss
metriken'
happy_118="start /implement
fertig /implement > /review
start /review
fertig /review > /test
$after_review_118"

# AK118.7 (Abbruch) – ohne Review-Report
rm -f "$REPO_118/tasks/review-118.md"
run_118 "118 --dry-run"
assert_exit 2 "$RC_118" "#118 AK7: Dry-Run ohne APPROVED-Report endet weiter im Circuit Breaker (exit 2)"
assert_events_118 "$(events_118 | tail -2)" "abbruch /review
metriken" "#118 AK7: der Dry-Run-Abbruch trägt die Abbruchzeile"

# AK118.1/.2/.5/.6 – Lauf ohne Rework; das Coverage-Gate braucht messbar 2 s (/bin/sleep: der Stub `sleep` ist no-op)
run_118 118 FACTORY_COVERAGE_COMMAND="/bin/sleep 2"
assert_exit 0 "$RC_118" "#118 AK1: gelungener Lauf endet mit Exit 0"
assert_events_118 "$(events_118)" "$happy_118" \
  "#118 AK1/AK2/AK5: je Schritt genau eine Statuszeile vor dem Start des genannten Nachfolgers, zuletzt Abschluss"
assert_absent "$OUT_118" "/pr-shepherd" "#118 AK4: ohne PR_SHEPHERD=true kommt /pr-shepherd nicht vor"
assert_true "$(durations_118 | awk '$1 == "/test" && $2 >= 2 { ok = 1 } END { exit !ok }'; echo $?)" \
  "#118 AK6: die Gate-Laufzeit (2 s) steckt in der Schrittdauer von /test"
# Schritte überlappen nicht: liefe eine Dauer über mehrere Schritte weiter, zählten die 2 s des Gates mehrfach und die Summe
# überstiege die Gesamtlaufzeit.
assert_true "$(durations_118 | awk '{ sum += $2; total = $3 } END { exit !(NR == 6 && sum <= total) }'; echo $?)" \
  "#118 AK6: jede Zeile trägt nur ihre eigene Dauer (Summe <= Gesamtlaufzeit)"

# AK118.7 – Dry-Run mit APPROVED-Report: dieselbe Folge
printf '## Empfehlung\nAPPROVED\n' > "$REPO_118/tasks/review-118.md"
run_118 "118 --dry-run"
assert_exit 0 "$RC_118" "#118 AK7: Dry-Run mit APPROVED-Report endet mit Exit 0"
assert_events_118 "$(events_118)" "$happy_118" "#118 AK7: der Dry-Run zeigt dieselbe Folge wie der echte Lauf"

# AK118.3 – Rework-Schleife
run_118 118 STUB_REWORK_118=1
assert_events_118 "$(events_118)" "start /implement
fertig /implement > /review
start /review
fertig /review > /implement
start /implement
fertig /implement > /review
start /review
fertig /review > /test
$after_review_118" "#118 AK3: jede Rework-Runde bekommt eigene Zeilen mit richtigem Nachfolger"
# Die 2 s des ersten Reviews dürfen in keiner späteren Zeile noch einmal stecken (Summe wie bei AK118.6).
assert_true "$(durations_118 | awk 'NR == 2 { first_review = $2 } { sum += $2; total = $3 }
  END { exit !(NR == 8 && first_review >= 2 && sum <= total) }'; echo $?)" \
  "#118 AK3: jede Wiederholung trägt nur ihre eigene Dauer"

# AK118.4 + FS118.2 – PR Shepherd läuft, danach scheitert die Endzustands-Verifikation (der gh-Stub liefert keinen PR)
run_118 118 PR_SHEPHERD=true
assert_exit 1 "$RC_118" "#118 FS2: gescheiterte Endzustands-Verifikation endet mit Exit 1"
assert_events_118 "$(events_118 'Endzustand nicht verifiziert' | tail -6)" "fertig /codify > /pr-shepherd
start /pr-shepherd
fertig /pr-shepherd > Abschluss
meldung
abbruch Abschluss
metriken" "#118 AK4/FS2: /pr-shepherd hat eine eigene Zeile, der Abbruch danach nennt Abschluss"

# FS118.1 – je Abbruchursache: <schritt>|<exit>|<fehlermeldung (Regex)>|<env-zuweisungen>
abort_cases_118=(
  '/implement|1|failed after 3 attempts|STUB_FAIL_118=implement'
  '/test|1|Gate fehlgeschlagen: Coverage|FACTORY_COVERAGE_COMMAND=false'
  '/review|2|Circuit Breaker ausgelöst|MAX_REVIEW_ITERATIONS=0 STUB_REWORK_118=1'
  '/security-review|1|Kritische Security-Findings|STUB_SECURITY_118=NEEDS_FIXES'
  '/refactor|1|\[INTERRUPT\]|STUB_INTERRUPT_118=refactor'
)
for case_118 in "${abort_cases_118[@]}"; do
  IFS='|' read -r step_118 want_rc_118 message_118 env_118 <<< "$case_118"
  # shellcheck disable=SC2086 # eine oder mehrere Zuweisungen, Wort-Trennung gewollt
  run_118 118 $env_118
  abort_events_118="$(events_118 "$message_118")"
  assert_exit "$want_rc_118" "$RC_118" "#118 FS1/FS4: Abbruch in ${step_118} behält Exit ${want_rc_118}"
  assert_events_118 "$(tail -4 <<< "$abort_events_118")" "start $step_118
meldung
abbruch $step_118
metriken" "#118 FS1: Abbruch in ${step_118} – Abbruchzeile nach der Meldung und vor den Metriken, keine Zeile abgeschlossen"
  assert_true "$([ "$(grep -c '^abbruch ' <<< "$abort_events_118")" -eq 1 ]; echo $?)" \
    "#118 FS1: genau eine Abbruchzeile im Lauf (${step_118})"
done

# FS118.3 – Abbruch vor dem ersten Schritt
run_118 ""
assert_no_lines_118 "Aufruf ohne Task-ID"
run_118 118 -u FACTORY_TEST_COMMAND
assert_no_lines_118 "fehlendes Gate-Kommando"
mv "$REPO_118/docs/specs/spec-118-fixture.md" "$TMP_118/spec.weg"
commit_change_118 "ohne spec"
run_118 118
assert_no_lines_118 "gescheiterter Preflight"
git -C "$REPO_118" reset -q --hard HEAD~1

# Schrittdauer samt Wiederholungsversuch, lokale Uhrzeit (Zone mit 5:45 h Versatz zu UTC) und Gesamtlaufzeit ab
# Skriptstart, obwohl SECONDS aus der Umgebung vorbelegt ist.
zone_118='FTY-05:45'
before_118="$(TZ="$zone_118" date +%H:%M:%S)"
run_118 118 STUB_FLAKY_118=test TZ="$zone_118" SECONDS=100000
after_118="$(TZ="$zone_118" date +%H:%M:%S)"
assert_exit 0 "$RC_118" "#118 AK1: Lauf mit einem Wiederholungsversuch endet mit Exit 0"
assert_events_118 "$(events_118)" "$happy_118" "#118 AK1: ein Wiederholungsversuch erzeugt keine zusätzliche Zeile"
assert_true "$(durations_118 | awk '$1 == "/test" && $2 >= 2 { ok = 1 } END { exit !ok }'; echo $?)" \
  "#118 AK6: der gescheiterte Versuch (2 s) steckt in der Schrittdauer von /test"
assert_true "$(durations_118 | awk '$3 >= 1000 { late = 1 } END { exit !(NR == 6 && !late) }'; echo $?)" \
  "#118 AK1: die Gesamtlaufzeit zählt ab Skriptstart, nicht ab einem vorbelegten SECONDS"
# Der Fall from > to ist der Lauf über Mitternacht.
assert_true "$(awk -v from="$before_118" -v to="$after_118" '
  / abgeschlossen \(.* gesamt / { n++; ok = from <= to ? ($1 >= from && $1 <= to) : ($1 >= from || $1 <= to); if (!ok) bad = 1 }
  END { exit !(n == 6 && !bad) }' <<< "$OUT_118"; echo $?)" "#118 AK1: die Uhrzeit ist die lokale Zeit"

# FS118.1 – die Abbruchzeile nennt die Dauer des abgebrochenen Schritts und daneben die Gesamtlaufzeit: 2 s im ersten
# Review, weitere 2 s im Gate von /test, das danach scheitert.
run_118 118 STUB_REWORK_118=1 FACTORY_COVERAGE_COMMAND="/bin/sleep 2; false"
assert_exit 1 "$RC_118" "#118 FS1: Abbruch nach langsamem Gate endet mit Exit 1"
abort_times_118="$(awk '
  function seconds(text,  parts, n, i, total) {
    gsub(/[()s]/, "", text); n = split(text, parts, /[hm]/); total = 0
    for (i = 1; i <= n; i++) total = total * 60 + parts[i]
    return total
  }
  / \/test abgebrochen \(.* gesamt / { print seconds($4), seconds($7) }' <<< "$OUT_118")"
assert_true "$(awk '$1 >= 2 && $2 >= $1 + 2 { ok = 1 } END { exit !ok }' <<< "$abort_times_118"; echo $?)" \
  "#118 FS1: Abbruchzeile mit eigener Schrittdauer und Gesamtlaufzeit (erhalten: ${abort_times_118})"

# FS118.4 – Mutation: das Erzeugen jeder Zeile scheitert; Exit-Codes und Ablauf bleiben. Zugleich Beleg zu AK118.12: ohne die
# Ausgabe fehlen genau die Ereignisse, die die Folgen oben verlangen.
awk '{ print } /^print_step_status\(\) \{/ { print "  return 1" }' "$PIPELINE" > "$REPO_118/scripts/run-pipeline.sh"
cmp -s "$PIPELINE" "$REPO_118/scripts/run-pipeline.sh"
assert_exit 1 "$?" "#118 FS4: Mutation greift (Zeilenausgabe scheitert)"
commit_change_118 "mutation"
git -C "$REPO_118" push -q 2>/dev/null
run_118 118
assert_exit 0 "$RC_118" "#118 FS4: scheiternde Statuszeilen lassen den gelungenen Lauf bei Exit 0"
assert_events_118 "$(events_118)" "$(grep -v '^fertig ' <<< "$happy_118")" \
  "#118 FS4/AK12: der Ablauf bleibt gleich, nur die Statuszeilen fehlen"
run_118 118 MAX_REVIEW_ITERATIONS=0 STUB_REWORK_118=1
assert_exit 2 "$RC_118" "#118 FS4: scheiternde Abbruchzeile lässt den Exit-Code des Circuit Breakers bei 2"
assert_absent "$(events_118)" "abbruch " "#118 AK12: ohne die Ausgabe fehlt die Abbruchzeile"

test_group_finish; exit $?
