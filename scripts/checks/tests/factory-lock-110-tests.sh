#!/usr/bin/env bash
# factory-lock-110-tests.sh – Testgruppe Factory-Issue #110: Konsumenten-Teilmenge der Self-Test-Suite (Factory-ADR-068 §5,
# Nachtrag 2026-12-13 E-B1–E-B4) – Drift-Guard des Schnitts, Auswahl des Umfangs über factory.lock, Verdrahtung im Job
# factory-self-test, Release-Bedingung (Wartestufe auf den Check-Run des Tag-Commits) und die Doku zu commands.test.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-110-tests.sh
# Weder Netz noch echtes gh: ein Fake-gh im PATH (nur Builtins) spielt die API-Antworten der Reihe nach ab und protokolliert argv.

set -uo pipefail

TESTS_DIR_110="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_110 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_110/lib/$lib_110.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_110.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_110="$(cd "$TESTS_DIR_110/../../.." && pwd)"
SUBSET_110="$TESTS_DIR_110/consumer-subset-tests.sh"
SUITE_110="$TESTS_DIR_110/run-tests.sh"
SELECT_110="$FACTORY_ROOT_110/scripts/checks/factory-self-test.sh"
RELEASE_CHECK_110="$FACTORY_ROOT_110/scripts/factory-release-check.sh"
FCI_110="$FACTORY_ROOT_110/.github/workflows/factory-ci.yml"

TMP_110="$(mktemp -d)"
trap 'rm -rf "$TMP_110"' EXIT

echo ""
echo "Factory-Issue #110: Konsumenten-Teilmenge der Self-Test-Suite:"

# ── AK2/AK3: Drift-Guard des Schnitts ────────────────────────────────────────────────────────────────────────────────
# Soll-Liste der Abschnitte (Titel der `# ─── …`-Überschrift ohne Rahmen), im Test festgeschrieben und nicht aus der Datei gelesen.
SUBSET_TITLES_110='Konsumenten-Teilmenge: Runner-Versionen (Factory-ADR-068 E-B2)
Konsumenten-Teilmenge: echte Config des Repos (Factory-ADR-068 E-B3)
Stufe-2.5: Factory-Config Phase 1b – run-pipeline liest die Config (nothra/tch-gastro-services#25)
nothra/tch-gastro-services#431 AK-H3/H4/F-6: run-pipeline.sh liest die Gate-Kommandos aus der Config (Verhalten)
nothra/tch-gastro-services#262: Hook-Installation install-hooks.sh und commit-msg-Hook end-to-end (ADR-042)
nothra/tch-gastro-services#431 T1a-2 · Gruppe G: Erweiterungspunkte in den Git-Gates (AK-G1…G4, F-5)
nothra/tch-gastro-services#431 T1a-2 · Gruppe H: Gate-Kommandos aus der Konfiguration (AK-H1…H6, F-6)
nothra/tch-gastro-services#431 /test-Ergänzungen: Fail-closed bei unlesbarer Config, Fail-open beim Install-Schritt
Hook-Umgebung: GIT_DIR & Co. schlagen nicht in Wegwerf-Repos durch (Factory-Issue #6)'

# section_titles_110 <datei> – die Titel aller `# ─── `-Überschriften, ohne den Rahmen aus `─`
section_titles_110() { sed -nE 's/^# ─── (.*[^ ─])[ ─]*$/\1/p' "$1"; }

# subset_drift_110 <teilmenge> <suite> – meldet je Abweichung eine Zeile und endet dann mit 1; fail-closed bei fehlender Datei
subset_drift_110() {
  local subset="$1" suite="$2" problems="" title suite_titles
  [ -f "$subset" ] && [ -f "$suite" ] || { echo "Teilmenge oder Suite fehlt"; return 1; }
  [ "$(section_titles_110 "$subset")" = "$SUBSET_TITLES_110" ] || problems="${problems}Abschnittsliste der Teilmenge weicht ab"$'\n'
  suite_titles="$(section_titles_110 "$suite")"
  while IFS= read -r title; do
    grep_in "$suite_titles" -qxF -- "$title" && problems="${problems}Abschnitt doppelt in der Suite: $title"$'\n'
  done <<< "$SUBSET_TITLES_110"
  grep -qE '^test_group_start consumer-subset "\$CHECKS_DIR/tests/consumer-subset-tests\.sh"$' "$suite" ||
    problems="${problems}die Suite startet die Teilmenge nicht als Gruppe"$'\n'
  [ -z "$problems" ] || { printf '%s' "$problems"; return 1; }
}

drift_out_110="$(subset_drift_110 "$SUBSET_110" "$SUITE_110")"
assert_true "$?" "#110 AK2/AK3: Schnitt der Teilmenge stimmt mit der Soll-Liste, kein Abschnitt doppelt, die Suite startet sie ${drift_out_110:+– $drift_out_110}"

# Mutationsbelege je Seite (Lesson testing.md: Drift-Guard braucht einen Negativtest je Seite)
mut_110() { cp "$SUBSET_110" "$TMP_110/subset.sh"; cp "$SUITE_110" "$TMP_110/suite.sh"; }
mut_110; printf '# ─── Zusätzlicher Abschnitt ───\n' >> "$TMP_110/subset.sh"
subset_drift_110 "$TMP_110/subset.sh" "$TMP_110/suite.sh" >/dev/null
assert_exit 1 "$?" "#110 AK3: ein zusätzlicher Abschnitt in der Teilmenge macht den Guard rot"
mut_110; grep -vF '# ─── Hook-Umgebung:' "$SUBSET_110" > "$TMP_110/subset.sh"
subset_drift_110 "$TMP_110/subset.sh" "$TMP_110/suite.sh" >/dev/null
assert_exit 1 "$?" "#110 AK3: ein fehlender Abschnitt in der Teilmenge macht den Guard rot"
mut_110; printf '# ─── Hook-Umgebung: GIT_DIR & Co. schlagen nicht in Wegwerf-Repos durch (Factory-Issue #6) ───────\n' >> "$TMP_110/suite.sh"
subset_drift_110 "$TMP_110/subset.sh" "$TMP_110/suite.sh" >/dev/null
assert_exit 1 "$?" "#110 AK3: ein Abschnitt der Teilmenge zusätzlich in der Suite macht den Guard rot"
mut_110; grep -vF 'test_group_start consumer-subset' "$SUITE_110" > "$TMP_110/suite.sh"
subset_drift_110 "$TMP_110/subset.sh" "$TMP_110/suite.sh" >/dev/null
assert_exit 1 "$?" "#110 AK2: startet die Suite die Teilmenge nicht, ist der Guard rot"
subset_drift_110 "$TMP_110/gibt-es-nicht.sh" "$SUITE_110" >/dev/null
assert_exit 1 "$?" "#110: fehlende Teilmengen-Datei → Guard rot (fail-closed)"

# AK14: der Neutralitäts-Guard (#28 AK6) umfasst die Teilmenge
grep -qE '^SHIPPED_TESTS_28=.*consumer-subset-tests\.sh' "$SUITE_110"
assert_true "$?" "#110 AK14: SHIPPED_TESTS_28 (Neutralitäts-Guard) enthält die Teilmengen-Datei"

# ── AK6/F1: Auswahl des Umfangs über factory.lock ────────────────────────────────────────────────────────────────────
assert_true "$([ -f "$SELECT_110" ]; echo $?)" "#110 AK6: scripts/checks/factory-self-test.sh vorhanden"
# mk_select_root_110 <dir> <exit-suite> <exit-teilmenge> – Wegwerf-Wurzel mit dem Auswahl-Skript und zwei Attrappen
mk_select_root_110() {
  mkdir -p "$1/scripts/checks/tests"
  cp "$SELECT_110" "$1/scripts/checks/"
  printf 'echo VOLLE-SUITE "$@"\nexit %s\n' "$2" > "$1/scripts/checks/tests/run-tests.sh"
  printf 'echo TEILMENGE "$@"\nexit %s\n' "$3" > "$1/scripts/checks/tests/consumer-subset-tests.sh"
}
R_110="$TMP_110/select"; mk_select_root_110 "$R_110" 0 0
out_110="$(FACTORY_DIR="$R_110" bash "$R_110/scripts/checks/factory-self-test.sh" 2>&1)"; rc_110=$?
assert_true "$([ "$rc_110" = 0 ] && grep_in "$out_110" -qx 'VOLLE-SUITE'; echo $?)" \
  "#110 AK6: ohne factory.lock läuft die volle Suite (Ist: rc=$rc_110, $out_110)"
assert_absent "$out_110" 'TEILMENGE' "#110 AK6: ohne factory.lock läuft die Teilmenge nicht zusätzlich"
: > "$R_110/factory.lock"
out_110="$(FACTORY_DIR="$R_110" bash "$R_110/scripts/checks/factory-self-test.sh" 2>&1)"; rc_110=$?
assert_true "$([ "$rc_110" = 0 ] && grep_in "$out_110" -qx 'TEILMENGE'; echo $?)" "#110 AK6: mit factory.lock läuft die Teilmenge (Ist: rc=$rc_110, $out_110)"
assert_absent "$out_110" 'VOLLE-SUITE' "#110 AK6: mit factory.lock läuft die volle Suite nicht"
R2_110="$TMP_110/select-rot"; mk_select_root_110 "$R2_110" 5 3
FACTORY_DIR="$R2_110" bash "$R2_110/scripts/checks/factory-self-test.sh" >/dev/null 2>&1
assert_exit 5 "$?" "#110 AK6: der Exit-Code der vollen Suite geht durch"
: > "$R2_110/factory.lock"
FACTORY_DIR="$R2_110" bash "$R2_110/scripts/checks/factory-self-test.sh" >/dev/null 2>&1
assert_exit 3 "$?" "#110 AK6: der Exit-Code der Teilmenge geht durch"
rm "$R2_110/scripts/checks/tests/consumer-subset-tests.sh"
out_110="$(FACTORY_DIR="$R2_110" bash "$R2_110/scripts/checks/factory-self-test.sh" 2>&1)"; rc_110=$?
assert_exit 2 "$rc_110" "#110 F1: mit factory.lock und fehlender Teilmenge → Exit 2 (fail-closed, kein Rückfall auf grün)"
assert_contains_286 "$out_110" 'consumer-subset-tests.sh' "#110 F1: die Meldung nennt die fehlende Teilmengen-Datei"
rm "$R2_110/factory.lock" "$R2_110/scripts/checks/tests/run-tests.sh"
FACTORY_DIR="$R2_110" bash "$R2_110/scripts/checks/factory-self-test.sh" >/dev/null 2>&1
assert_exit 2 "$?" "#110 F1: ohne factory.lock und fehlende volle Suite → Exit 2"

# ── AK7: Verdrahtung im Job factory-self-test ────────────────────────────────────────────────────────────────────────
JOB_110="$(ci_job_block factory-self-test "$FCI_110")"
assert_true "$(grep_in "$JOB_110" -qxE '        run: bash scripts/checks/factory-self-test\.sh'; echo $?)" \
  "#110 AK7: der Job factory-self-test ruft scripts/checks/factory-self-test.sh auf"
assert_absent "$JOB_110" 'run: bash scripts/checks/tests/run-tests.sh' "#110 AK7: der Job ruft die volle Suite nicht mehr direkt auf"

# ── AK8–AK11, F3–F6: Release-Bedingung ──────────────────────────────────────────────────────────────────────────────
# Fake-gh: jede Zeile von <dir>/plan ist eine Antwort (`<exit> <datei>`); Aufruf n nimmt Zeile n, danach die letzte.
# argv je Aufruf nach <dir>/argv. Nur Builtins (Lesson testing.md #66).
mk_fake_gh_110() {
  mkdir -p "$1/bin"
  cat > "$1/bin/gh" <<'GH'
#!/usr/bin/env bash
dir="${FAKE_GH_110:?}"; n=0
[ -f "$dir/count" ] && read -r n < "$dir/count"
n=$((n + 1)); printf '%s\n' "$n" > "$dir/count"
printf '%s\n' "$*" >> "$dir/argv"
i=0; code=1; file=""
while read -r c f; do i=$((i + 1)); code="$c"; file="$f"; [ "$i" -ge "$n" ] && break; done < "$dir/plan"
[ -n "$file" ] && [ -f "$dir/$file" ] && while IFS= read -r line || [ -n "$line" ]; do printf '%s\n' "$line"; done < "$dir/$file"
exit "$code"
GH
  chmod +x "$1/bin/gh"
}
# run_json_110 <id> <app> <status> <conclusion> – ein Check-Run-Objekt
run_json_110() { printf '{"id":%s,"name":"factory-self-test","status":"%s","conclusion":%s,"app":{"slug":"%s"}}' "$1" "$3" "$4" "$2"; }
# runs_110 <datei> <objekt>… – Antwortdatei mit den Check-Runs
runs_110() { local f="$1" sep=""; shift; { printf '{"total_count":%s,"check_runs":[' "$#"; for o in "$@"; do printf '%s%s' "$sep" "$o"; sep=,; done; printf ']}\n'; } > "$G_110/$f"; }

REL_110="$TMP_110/release"; mkdir -p "$REL_110"
mk_feature_repo "$REL_110" main >/dev/null 2>&1
git -C "$REL_110" tag v1.2.3
TAG_SHA_110="$(git -C "$REL_110" rev-parse 'v1.2.3^{commit}')"
G_110="$TMP_110/gh"; mk_fake_gh_110 "$G_110"
# release_wait_110 <tries> – Wartestufe mit Fake-gh; Ausgabe in REL_OUT_110, Exit in REL_RC_110, Aufrufzahl in REL_CALLS_110
release_wait_110() {
  rm -f "$G_110/count" "$G_110/argv"
  REL_OUT_110="$(PATH="$G_110/bin:$PATH" FAKE_GH_110="$G_110" FACTORY_DIR="$REL_110" GITHUB_REPOSITORY=acme/factory \
      FACTORY_RELEASE_WAIT_TRIES="$1" FACTORY_RELEASE_WAIT_INTERVAL=0 bash "$RELEASE_CHECK_110" --self-test v1.2.3 2>&1)"
  REL_RC_110=$?
  REL_CALLS_110=0; [ -f "$G_110/count" ] && read -r REL_CALLS_110 < "$G_110/count"
}
OK_110="$(run_json_110 20 github-actions completed '"success"')"
FAIL_110="$(run_json_110 30 github-actions completed '"failure"')"
OLD_OK_110="$(run_json_110 10 github-actions completed '"success"')"
RUNNING_110="$(run_json_110 20 github-actions in_progress null)"

runs_110 ok.json "$OK_110"; printf '0 ok.json\n' > "$G_110/plan"
release_wait_110 3
assert_exit 0 "$REL_RC_110" "#110 AK8: grüner Check-Run factory-self-test auf dem Tag-Commit → Exit 0 (Ist: $REL_OUT_110)"
assert_true "$(grep -qF "commits/$TAG_SHA_110/check-runs" "$G_110/argv" && grep -qF 'check_name=factory-self-test' "$G_110/argv" &&
  grep -qF 'repos/acme/factory/' "$G_110/argv"; echo $?)" "#110 AK8: gefragt wird nach factory-self-test auf dem Tag-Commit des Repos"

runs_110 running.json "$RUNNING_110"; printf '0 running.json\n0 running.json\n0 ok.json\n' > "$G_110/plan"
release_wait_110 5
assert_true "$([ "$REL_RC_110" = 0 ] && [ "$REL_CALLS_110" = 3 ]; echo $?)" "#110 AK9: laufender Check → warten, grün → Exit 0 (Ist: rc=$REL_RC_110, Aufrufe=$REL_CALLS_110)"
runs_110 empty.json; printf '0 empty.json\n' > "$G_110/plan"
release_wait_110 4
assert_true "$([ "$REL_RC_110" = 1 ] && [ "$REL_CALLS_110" = 4 ]; echo $?)" "#110 AK9: kein Check-Run bis zum Timeout → Exit 1 nach allen Versuchen (Ist: rc=$REL_RC_110, Aufrufe=$REL_CALLS_110)"
assert_contains_286 "$REL_OUT_110" 'factory-self-test' "#110 AK9: die Timeout-Meldung nennt den Check"
printf '0 running.json\n' > "$G_110/plan"
release_wait_110 2
assert_exit 1 "$REL_RC_110" "#110 AK9: läuft der Check bis zum Timeout → Exit 1"

runs_110 fail.json "$FAIL_110"; printf '0 fail.json\n0 ok.json\n' > "$G_110/plan"
release_wait_110 5
assert_true "$([ "$REL_RC_110" = 1 ] && [ "$REL_CALLS_110" = 1 ]; echo $?)" "#110 AK10: roter Check → sofort Exit 1, kein weiteres Warten (Ist: rc=$REL_RC_110, Aufrufe=$REL_CALLS_110)"
runs_110 cancel.json "$(run_json_110 20 github-actions completed '"cancelled"')"; printf '0 cancel.json\n' > "$G_110/plan"
release_wait_110 5
assert_exit 1 "$REL_RC_110" "#110 AK10: abgebrochener Check → Exit 1"

printf '1 nichts\n0 kaputt.json\n0 ok.json\n' > "$G_110/plan"; printf 'kein json\n' > "$G_110/kaputt.json"
release_wait_110 5
assert_true "$([ "$REL_RC_110" = 0 ] && [ "$REL_CALLS_110" = 3 ]; echo $?)" "#110 F3: gh scheitert oder liefert kein JSON → weiter versuchen, nie grün (Ist: rc=$REL_RC_110, Aufrufe=$REL_CALLS_110)"
printf '1 nichts\n' > "$G_110/plan"
release_wait_110 3
assert_exit 1 "$REL_RC_110" "#110 F3: gh scheitert durchgehend → Exit 1 nach dem Timeout"
printf '0 kaputt.json\n' > "$G_110/plan"
release_wait_110 2
assert_exit 1 "$REL_RC_110" "#110 F3: ungültiges JSON durchgehend → Exit 1"

runs_110 fremd.json "$(run_json_110 40 andere-app completed '"success"')"; printf '0 fremd.json\n' > "$G_110/plan"
release_wait_110 2
assert_exit 1 "$REL_RC_110" "#110 F4: ein grüner Check gleichen Namens einer anderen App gibt nicht frei"
runs_110 fremd-rot.json "$OK_110" "$(run_json_110 50 andere-app completed '"failure"')"; printf '0 fremd-rot.json\n' > "$G_110/plan"
release_wait_110 2
assert_exit 0 "$REL_RC_110" "#110 F4: ein roter Check einer anderen App sperrt nicht (nur github-actions zählt)"

runs_110 rot-nach-gruen.json "$OLD_OK_110" "$FAIL_110"; printf '0 rot-nach-gruen.json\n' > "$G_110/plan"
release_wait_110 2
assert_exit 1 "$REL_RC_110" "#110 F5: neuester Lauf rot, älterer grün → Exit 1"
runs_110 gruen-nach-rot.json "$FAIL_110" "$(run_json_110 31 github-actions completed '"success"')"; printf '0 gruen-nach-rot.json\n' > "$G_110/plan"
release_wait_110 2
assert_exit 0 "$REL_RC_110" "#110 F5: grüner Re-run nach rotem Lauf → Exit 0 (es zählt die höchste ID)"

printf '0 ok.json\n' > "$G_110/plan"
# Leer gilt wie nicht gesetzt (Default), wie bei pr-check-wait.sh
for bad_110 in 0 abc -1 1.5; do
  PATH="$G_110/bin:$PATH" FAKE_GH_110="$G_110" FACTORY_DIR="$REL_110" GITHUB_REPOSITORY=acme/factory \
    FACTORY_RELEASE_WAIT_TRIES="$bad_110" FACTORY_RELEASE_WAIT_INTERVAL=0 bash "$RELEASE_CHECK_110" --self-test v1.2.3 >/dev/null 2>&1
  assert_exit 2 "$?" "#110 F6: FACTORY_RELEASE_WAIT_TRIES='$bad_110' → Exit 2"
done
PATH="$G_110/bin:$PATH" FAKE_GH_110="$G_110" FACTORY_DIR="$REL_110" GITHUB_REPOSITORY=acme/factory \
  FACTORY_RELEASE_WAIT_TRIES=2 FACTORY_RELEASE_WAIT_INTERVAL=x bash "$RELEASE_CHECK_110" --self-test v1.2.3 >/dev/null 2>&1
assert_exit 2 "$?" "#110 F6: ungültiges FACTORY_RELEASE_WAIT_INTERVAL → Exit 2"
PATH="$G_110/bin:$PATH" FAKE_GH_110="$G_110" FACTORY_DIR="$REL_110" GITHUB_REPOSITORY= \
  bash "$RELEASE_CHECK_110" --self-test v1.2.3 >/dev/null 2>&1
assert_exit 2 "$?" "#110: ohne GITHUB_REPOSITORY → Exit 2"
PATH="$G_110/bin:$PATH" FAKE_GH_110="$G_110" FACTORY_DIR="$REL_110" GITHUB_REPOSITORY=acme/factory \
  bash "$RELEASE_CHECK_110" --self-test v9.9.9 >/dev/null 2>&1
assert_exit 2 "$?" "#110: Tag ohne Commit im Repo → Exit 2"

# ── AK12/AK13: Doku ──────────────────────────────────────────────────────────────────────────────────────────────────
for doc_110 in docs/factory/OPERATING.md .claude/commands/setup-project.md; do
  assert_contains_286 "$(flat_286 "$FACTORY_ROOT_110/$doc_110")" 'commands.test` ist beim Konsumenten seine Produkt-Suite' \
    "#110 AK12: $doc_110 sagt, dass commands.test beim Konsumenten die Produkt-Suite ist"
done
ADR68_110="$(flat_286 "$FACTORY_ROOT_110/docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md")"
for e_110 in E-B1 E-B2 E-B3 E-B4; do
  assert_contains_286 "$ADR68_110" "**$e_110 ·" "#110 AK13: ADR-068 dokumentiert $e_110"
done
assert_contains_286 "$(flat_286 "$FACTORY_ROOT_110/docs/factory/adr/029-branch-protection-main-ruleset.md")" '**Keine Ruleset-Migration:**' \
  "#110 AK13: ADR-029 hält fest, dass keine Ruleset-Migration nötig ist"
assert_contains_286 "$(flat_286 "$FACTORY_ROOT_110/docs/factory/OPERATING.md")" 'factory-release-check.sh --self-test' \
  "#110 AK11: OPERATING.md beschreibt die Wartestufe des Release-Ablaufs"

test_group_finish
