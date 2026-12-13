#!/usr/bin/env bash
# consumer-subset-tests.sh – Konsumenten-Teilmenge der Self-Test-Suite (Factory-ADR-068 §5, Nachtrag 2026-12-13 E-B1–E-B3)
#
# Enthält nur Prüfungen, die beim Konsumenten anders ausgehen können als im Factory-Repo: Config-Schichtung mit
# factory.defaults.yml, commands.* und die Gates mit der Config des Repos, die pre-*.d-Erweiterungen und die
# Hook-Installation sowie bash-, yq- und Git-Version des Runners. Beim Konsumenten (factory.lock vorhanden) ist sie
# der Umfang des Required Checks factory-self-test (scripts/checks/factory-self-test.sh). Im Factory-Repo startet die volle
# Suite sie als Testgruppe mit (Factory-ADR-066).
#
# Allein startbar:  bash scripts/checks/tests/consumer-subset-tests.sh
#
# Gelesen werden nur factory.defaults.yml und factory.config.yml des laufenden Repos – keine projekteigene Datei
# (Factory-ADR-064 D6, Neutralitäts-Guard #28 AK6). Die Abschnitts-Überschriften (`# ─── …`) sind die Soll-Liste des
# Drift-Guards in factory-lock-110-tests.sh; ein neuer Abschnitt braucht dort eine Zeile.

set -uo pipefail

TESTS_DIR_110="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_110 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_110/lib/$lib_110.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_110.sh (fail-closed)" >&2; exit 2; }
done
CHECKS_DIR="$(cd "$TESTS_DIR_110/.." && pwd)"
SCRIPTS_DIR="$(cd "$CHECKS_DIR/.." && pwd)"
FACTORY_ROOT="$(cd "$SCRIPTS_DIR/.." && pwd)"
PIPELINE="$FACTORY_ROOT/scripts/run-pipeline.sh"
SW="$SCRIPTS_DIR/start-work.sh"
DEFAULTS_YML="$FACTORY_ROOT/factory.defaults.yml"
CMCHECK="$CHECKS_DIR/commit-msg-check.sh"
INSTALL_HOOKS="$SCRIPTS_DIR/install-hooks.sh"
TMP_CM="$(mktemp -d)"
# Dieselbe Vorgabe wie in run-tests.sh: Pipeline-Läufe in Wegwerf-Repos brauchen lint/test/coverage (nothra/tch-gastro-services#431);
# Gruppe G unten nimmt sie wieder zurück, damit deren Fehlend-Tests und alle späteren Abschnitte nichts erben.
export FACTORY_LINT_COMMAND=true FACTORY_TEST_COMMAND=true FACTORY_COVERAGE_COMMAND=true
TMP_110="$(mktemp -d)"
trap 'rm -rf "$TMP_CM" "$TMP_110"' EXIT

# ─── Konsumenten-Teilmenge: Runner-Versionen (Factory-ADR-068 E-B2) ───────────────────────────────
echo ""
echo "Konsumenten-Teilmenge: Runner-Versionen:"
# Ohne yq liefe die Teilmenge über die yq-Zweige still grün – beim Konsumenten installiert der Job yq vorher, ein Fehlen ist rot (F2).
assert_true "$([ "$HAS_YQ" = 1 ]; echo $?)" "Teilmenge: yq ist installiert (Voraussetzung, kein stilles Überspringen)"
{ [ "${BASH_VERSINFO[0]}" -gt 3 ] || { [ "${BASH_VERSINFO[0]}" -eq 3 ] && [ "${BASH_VERSINFO[1]}" -ge 2 ]; }; }
assert_true "$?" "Teilmenge: bash ≥ 3.2 (Ist: ${BASH_VERSION})"
YQ_PIN_110="$(sed -nE 's/^YQ_VERSION="(v[0-9]+\.[0-9]+\.[0-9]+)"$/\1/p' "$SCRIPTS_DIR/install-yq.sh")"
YQ_IST_110="$(yq --version 2>/dev/null | grep -oE 'v[0-9]+\.[0-9]+\.[0-9]+' | head -1)"
assert_true "$([ -n "$YQ_PIN_110" ] && [ "$YQ_IST_110" = "$YQ_PIN_110" ]; echo $?)" \
  "Teilmenge: yq hat die in install-yq.sh gepinnte Version (Soll: ${YQ_PIN_110:-?}, Ist: ${YQ_IST_110:-keins})"
mkdir -p "$TMP_110/wt-probe"; mk_feature_repo "$TMP_110/wt-probe" feature/110-probe >/dev/null 2>&1
git -C "$TMP_110/wt-probe" worktree add -q -b feature/110-probe-wt "$TMP_110/wt-probe-wt" >/dev/null 2>&1
assert_true "$([ -d "$TMP_110/wt-probe-wt" ]; echo $?)" "Teilmenge: git worktree add funktioniert (Ist: $(git --version))"

# ─── Konsumenten-Teilmenge: echte Config des Repos (Factory-ADR-068 E-B3) ───────────────────────────
# Prüft, wie die Gates die geschichtete Config verwenden – nicht, ob sie gültig ist (das ist config-validation, ADR-041).
# Das Orakel liest die Schichten einzeln (Override gewinnt, auch mit leerem Wert), gate_command die gemergte Config.
echo ""
echo "Konsumenten-Teilmenge: echte Config (factory.defaults.yml × factory.config.yml):"
# expected_command_110 <root> <schlüssel> – der Wert, den die Schichtung für commands.<schlüssel> ergeben muss
expected_command_110() {
  if [ -f "$1/factory.config.yml" ] && [ "$(yq ".commands | has(\"$2\")" "$1/factory.config.yml" 2>/dev/null)" = true ]; then
    yq ".commands.$2 // \"\"" "$1/factory.config.yml"
  else
    yq ".commands.$2 // \"\"" "$1/factory.defaults.yml"
  fi
}
# resolved_command_110 <root> <schlüssel> – was die Gates auflösen (ohne Env-Override)
resolved_command_110() {
  env -u "FACTORY_$(printf '%s' "$2" | tr '[:lower:]' '[:upper:]')_COMMAND" bash -c \
    'FACTORY_DIR="$1"; source "$2/lib/gate-config.sh"; gate_command "$3" optional' _ "$1" "$SCRIPTS_DIR" "$2"
}
# check_real_config_110 <root> <etikett> – je commands-Schlüssel Orakel gegen Gate
check_real_config_110() {
  local root="$1" label="$2" key want got
  [ -n "$(cd "$root" && FACTORY_DIR="$root" bash -c 'source "$1/lib/gate-config.sh"; factory_cfg schemaVersion' _ "$SCRIPTS_DIR")" ]
  assert_true "$?" "Teilmenge ($label): die geschichtete Config lädt (schemaVersion gesetzt)"
  for key in lint test typecheck format coverage install; do
    want="$(expected_command_110 "$root" "$key")"; got="$(resolved_command_110 "$root" "$key")"
    assert_true "$([ "$want" = "$got" ]; echo $?)" "Teilmenge ($label): commands.$key löst wie konfiguriert auf (Soll: '$want', Ist: '$got')"
  done
}
if [ "$HAS_YQ" = 1 ]; then
  check_real_config_110 "$FACTORY_ROOT" "echtes Repo"
  # Gegenprobe ohne factory.config.yml: dann gelten die Defaults (AK4) – an einer Kopie der Defaults, nicht am echten Repo.
  mkdir -p "$TMP_110/ohne-config"; cp "$DEFAULTS_YML" "$TMP_110/ohne-config/"
  check_real_config_110 "$TMP_110/ohne-config" "ohne factory.config.yml"
  # Gegenprobe mit widersprechenden Schichten: der Override gewinnt, auch mit leerem Wert.
  mkdir -p "$TMP_110/override"; cp "$DEFAULTS_YML" "$TMP_110/override/"
  printf 'commands:\n  lint: "echo lint-110"\n  install: ""\n' > "$TMP_110/override/factory.config.yml"
  assert_true "$([ "$(resolved_command_110 "$TMP_110/override" lint)" = 'echo lint-110' ]; echo $?)" \
    "Teilmenge (Gegenprobe): ein gesetztes commands.lint wird genau so aufgelöst"
fi

# ─── Stufe-2.5: Factory-Config Phase 1b – run-pipeline liest die Config (nothra/tch-gastro-services#25) ─
echo ""
echo "Factory-Config Phase 1b (#25, ADR-009):"

DEFAULTS="$FACTORY_ROOT/factory.defaults.yml"
assert_true "$([[ -f "$DEFAULTS" ]]; echo $?)" "factory.defaults.yml vorhanden"
grep -q '^schemaVersion:' "$DEFAULTS"; assert_true "$?" "factory.defaults.yml hat schemaVersion"

# Struktur-Checks (yq-frei): run-pipeline.sh liest die Config statt Hardcode-case.
grep -q 'load_config' "$PIPELINE"; assert_true "$?" "run-pipeline.sh ruft load_config (Phase 1b)"
grep -q 'cfg_skill_field' "$PIPELINE"; assert_true "$?" "run-pipeline.sh löst Tier/Turns aus der Config auf"
# Hardcode-case ist WEG (Config ist die einzige Quelle – kein Drift mehr)
! grep -qE 'implement\|refactor\|test\|bug-fix\) +echo 20' "$PIPELINE"
assert_true "$?" "alter Hardcode-case ist entfernt (Config = Single Source of Truth)"

# yq-abhängige Checks: nur wo yq vorhanden ist (siehe HAS_YQ oben, ADR-009). Die echte
# Resolution wird dort getestet, wo yq da ist; run-pipeline.sh selbst bricht ohne yq
# laut ab (Prerequisite, kein Fallback) – das wird hier bewusst nicht erzwungen.
if [ "$HAS_YQ" = 1 ]; then
  yq eval '.' "$DEFAULTS" >/dev/null 2>&1; assert_true "$?" "factory.defaults.yml parst als valides YAML (yq)"

  # Kanonische Werte (= heutiges Verhalten, via Config)
  [ "$(yq '.skills.implement.tier' "$DEFAULTS")" = "heavy" ] && [ "$(yq '.skills.implement.max_turns' "$DEFAULTS")" = "20" ]
  assert_true "$?" "Config: implement = heavy/20"
  [ "$(yq '.skills.codify.tier' "$DEFAULTS")" = "light" ] && [ "$(yq '.skills.codify.max_turns' "$DEFAULTS")" = "8" ]
  assert_true "$?" "Config: codify = light/8"
  [ "$(yq '.default.max_turns' "$DEFAULTS")" = "10" ]
  assert_true "$?" "Config: default max_turns = 10 (unbekannte Skills)"

  # Behavioral end-to-end: run-pipeline --dry-run löst implement aus der Config zu opus/20 auf
  TMP_CFG="$(mktemp -d)"; mkdir -p "$TMP_CFG/scripts/checks" "$TMP_CFG/scripts/lib" "$TMP_CFG/tasks" "$TMP_CFG/docs/factory"
  cp "$PIPELINE" "$TMP_CFG/scripts/"; cp "$CHECKS_DIR/config-validation-check.sh" "$TMP_CFG/scripts/checks/"; cp "$DEFAULTS" "$TMP_CFG/"
  cp_pipeline_libs "$TMP_CFG"
  echo "# ctx" > "$TMP_CFG/docs/factory/PROJECT-CONTEXT.md"; echo "# Task 1: x" > "$TMP_CFG/tasks/task-1-x.md"
  mk_spec_fixture "$TMP_CFG" 1   # 3 AK → Tier light, unterste Turn-Stufe (Factory-ADR-065)
  git -C "$TMP_CFG" init -q; git -C "$TMP_CFG" add .
  git -C "$TMP_CFG" -c user.email="t@t.com" -c user.name="t" commit -q -m init
  cfg_out=$(bash "$TMP_CFG/scripts/run-pipeline.sh" 1 --dry-run 2>&1 || true)
  grep_in "$cfg_out" -q 'Starte: /implement 1 (model: claude-sonnet-5-5, max 20 turns)'
  assert_true "$?" "Phase 1b: run-pipeline löst implement (3 AK) aus der Config zu sonnet/20 auf (end-to-end)"
  # Team-Override greift: factory.config.yml setzt implement auf 5 Turns → 5 statt 20
  printf 'skills:\n  implement: { max_turns: 5 }\n' > "$TMP_CFG/factory.config.yml"
  git -C "$TMP_CFG" add .; git -C "$TMP_CFG" -c user.email="t@t.com" -c user.name="t" commit -q -m override
  ovr_out=$(bash "$TMP_CFG/scripts/run-pipeline.sh" 1 --dry-run 2>&1 || true)
  grep_in "$ovr_out" -q 'Starte: /implement 1 (model: claude-sonnet-5-5, max 5 turns)'
  assert_true "$?" "Phase 1b: Team-Override (factory.config.yml) übersteuert Defaults (Turns 20→5)"

  rm -rf "$TMP_CFG"

  # nothra/tch-gastro-services#91 Turn-Budget-Dry-Run: review + security-review zeigen max 30 turns im Output (AC Lücke 2).
  # Bestehender mock review-2.md (APPROVED) sorgt dafür, dass Review-Loop sofort endet und
  # die Pipeline bis Phase 5 (security-review) läuft – beide "Starte:"-Zeilen erscheinen.
  TMP_DRY91="$(mktemp -d)"; mkdir -p "$TMP_DRY91/scripts/checks" "$TMP_DRY91/scripts/lib" "$TMP_DRY91/tasks" "$TMP_DRY91/docs/factory"
  cp "$PIPELINE" "$TMP_DRY91/scripts/"; cp "$CHECKS_DIR/config-validation-check.sh" "$TMP_DRY91/scripts/checks/"; cp "$DEFAULTS" "$TMP_DRY91/"
  cp_pipeline_libs "$TMP_DRY91"
  echo "# ctx" > "$TMP_DRY91/docs/factory/PROJECT-CONTEXT.md"
  echo "# Task 2: budget-dry" > "$TMP_DRY91/tasks/task-2-budget-dry.md"
  mk_spec_fixture "$TMP_DRY91" 2
  printf '## Empfehlung\nAPPROVED\n' > "$TMP_DRY91/tasks/review-2.md"
  git -C "$TMP_DRY91" init -q; git -C "$TMP_DRY91" add .
  git -C "$TMP_DRY91" -c user.email="t@t.com" -c user.name="t" commit -q -m init
  dry91_out=$(bash "$TMP_DRY91/scripts/run-pipeline.sh" 2 --dry-run 2>&1 || true)
  grep_in "$dry91_out" -q '/review 2 (model: claude-opus-5-5, max 30 turns)'
  assert_true "$?" "#91: dry-run zeigt /review mit max 30 turns (Turn-Budget, Lücke 2)"
  grep_in "$dry91_out" -q '/security-review 2 (model: claude-opus-5-5, max 30 turns)'
  assert_true "$?" "#91: dry-run zeigt /security-review mit max 30 turns (Turn-Budget, Lücke 2)"
  # nothra/tch-gastro-services#212 F4: --dry-run läuft bis zum Ende (APPROVED-Review) und markiert die Endzustands-
  # Verifikation als übersprungen, statt sie auszuführen/abzubrechen.
  grep_in "$dry91_out" -q 'DRY-RUN.*Endzustands-Verifikation übersprungen'
  assert_true "$?" "#212 F4: --dry-run markiert Endzustands-Verifikation als übersprungen (kein Abbruch)"
  # nothra/tch-gastro-services#312: dieselbe Dry-Run-Ausnahme für das jetzt fail-closed Security-Gate. Ohne sie blockierte
  # jeder --dry-run ab Phase 5 – dort läuft kein Skill, also entsteht nie ein Security-Report.
  # Direkte Assertion statt bloß transitiver Absicherung über die Erfolgs-Ausgabe darunter.
  grep_in "$dry91_out" -q 'DRY-RUN.*Security-Gate übersprungen'
  assert_true "$?" "#312: --dry-run markiert das Security-Gate als übersprungen (kein Abbruch)"
  grep_in "$dry91_out" -q 'Pipeline erfolgreich abgeschlossen'
  assert_true "$?" "#212 F4: --dry-run erreicht die Erfolgs-Ausgabe (Verifikation blockiert nicht)"
  rm -rf "$TMP_DRY91"
else
  skip_yq "YAML-Parse, Config-Werte (implement/codify/default) und End-to-End-Resolution"
fi

# ─── nothra/tch-gastro-services#431 AK-H3/H4/F-6: run-pipeline.sh liest die Gate-Kommandos aus der Config (Verhalten) ───
# Der Struktur-Grep oben belegt nur die Verdrahtung. Hier beide Richtungen am echten Konsumenten
# (Lesson nothra/tch-gastro-services#348: „Wert gültig" ≠ „Wert angewendet"): (a) ohne Env gewinnt commands.* aus der Config,
# (b) fehlt ein Pflicht-Kommando in Config UND Env, bricht der Lauf VOR dem ersten Agenten-Schritt ab.
echo ""
echo "#431 AK-H3/H4: run-pipeline.sh – Gate-Kommandos aus factory.config.yml, fail-closed:"
if [ "$HAS_YQ" = 1 ]; then
  TMP_H431="$(mktemp -d)"
  mkdir -p "$TMP_H431/scripts/checks" "$TMP_H431/scripts/lib" "$TMP_H431/tasks" \
           "$TMP_H431/docs/factory" "$TMP_H431/.claude/commands" "$TMP_H431/bin"
  cp "$PIPELINE" "$TMP_H431/scripts/"
  cp "$CHECKS_DIR/config-validation-check.sh" "$CHECKS_DIR/interrupt-check.sh" "$TMP_H431/scripts/checks/"
  cp_pipeline_libs "$TMP_H431"
  cp "$DEFAULTS_YML" "$TMP_H431/"
  echo "# ctx" > "$TMP_H431/docs/factory/PROJECT-CONTEXT.md"
  echo "# implement mock" > "$TMP_H431/.claude/commands/implement.md"
  echo "# Task 431: gate" > "$TMP_H431/tasks/task-431-gate.md"
  mk_spec_fixture "$TMP_H431" 431
  CLAUDE_CALLED_H431="$TMP_H431/claude-called.marker"
  printf '#!/bin/sh\ntouch "%s"\nexit 0\n' "$CLAUDE_CALLED_H431" > "$TMP_H431/bin/claude"; chmod +x "$TMP_H431/bin/claude"
  git -C "$TMP_H431" init -q
  # run_pipe_h431 <env-Zuweisungen…> – alle drei Gate-Variablen vorab entfernen (die Suite exportiert sie global).
  run_pipe_h431() {
    ( cd "$TMP_H431" && PATH="$TMP_H431/bin:$PATH" \
        env -u PR_SHEPHERD -u FACTORY_STAGE \
            -u FACTORY_LINT_COMMAND -u FACTORY_TEST_COMMAND -u FACTORY_COVERAGE_COMMAND "$@" \
        bash "$TMP_H431/scripts/run-pipeline.sh" 431 2>&1 )
  }

  # (b) weder Config noch Env: Abbruch mit Schlüsselname, ohne dass /implement je startet.
  out_h431="$(run_pipe_h431)"; rc_h431=$?
  assert_exit 1 "$rc_h431" "#431 AK-H4/F-6: Pipeline ohne Lint-Kommando bricht mit exit 1 ab"
  assert_contains_286 "$out_h431" 'commands.lint' "#431 AK-H4/F-6: Pipeline ohne Lint-Kommando nennt den Schlüssel commands.lint"
  assert_true "$([ ! -f "$CLAUDE_CALLED_H431" ]; echo $?)" "#431 AK-H4/F-6: der Abbruch erfolgt vor dem ersten Agenten-Schritt (claude nie aufgerufen)"
  # Je Pflicht-Kommando ein eigener Fall: nur das fehlende wird genannt, die gesetzten nicht.
  out_h431="$(run_pipe_h431 FACTORY_LINT_COMMAND=true FACTORY_TEST_COMMAND=true)"; rc_h431=$?
  assert_exit 1 "$rc_h431" "#431 AK-H4/F-6: Pipeline ohne Coverage-Kommando bricht mit exit 1 ab"
  assert_contains_286 "$out_h431" 'commands.coverage' "#431 AK-H4/F-6: fehlendes Coverage-Kommando wird mit commands.coverage genannt"
  assert_absent "$out_h431" 'commands.lint' "#431 AK-H4: das gesetzte Lint-Kommando wird nicht als fehlend gemeldet"
  assert_true "$([ ! -f "$CLAUDE_CALLED_H431" ]; echo $?)" "#431 AK-H4/F-6: auch bei fehlendem Coverage-Kommando startet kein Agent"

  # (a) Config-Kommandos werden angewendet: rotes Lint aus der Config stoppt den Lauf, Marker beweist die Ausführung.
  MARKER_H431="$TMP_H431/cfg-lint-ran.marker"
  cat > "$TMP_H431/factory.config.yml" <<CFG
commands:
  lint: "touch '$MARKER_H431'; false"
  test: "true"
  coverage: "true"
CFG
  out_h431="$(run_pipe_h431)"; rc_h431=$?
  assert_exit 1 "$rc_h431" "#431 AK-H3: rotes commands.lint aus der Config beendet den Lauf mit exit 1"
  assert_contains_286 "$out_h431" 'Gate fehlgeschlagen: Lint' "#431 AK-H3: rotes commands.lint aus der Config stoppt die Pipeline am Lint-Gate"
  assert_true "$([ -f "$MARKER_H431" ]; echo $?)" "#431 AK-H3: das Lint-Gate führt das Kommando aus der Config tatsächlich aus (Marker)"
  # Env-Override hat Vorrang vor der Config.
  rm -f "$MARKER_H431"
  out_h431="$(run_pipe_h431 FACTORY_LINT_COMMAND=false)"
  assert_contains_286 "$out_h431" 'Gate fehlgeschlagen: Lint' "#431 AK-H3: der Lauf scheitert mit dem Env-Kommando (false)"
  assert_true "$([ ! -f "$MARKER_H431" ]; echo $?)" "#431 AK-H3: FACTORY_LINT_COMMAND hat Vorrang – das Config-Kommando läuft nicht"
  rm -rf "$TMP_H431"
else
  skip_yq "#431 AK-H3/H4: run-pipeline.sh liest Gate-Kommandos aus der Config"
fi

# ─── nothra/tch-gastro-services#262: Hook-Installation install-hooks.sh und commit-msg-Hook end-to-end (ADR-042) ──────
echo ""
echo "#262 install-hooks.sh (idempotente Hook-Installation, ADR-042):"

# ih_repo <name> → Wegwerf-Repo mit kopiertem Installer + Check-Skript (alle
# Laufzeit-Abhängigkeiten mitkopieren, bash-gotchas §5); gibt den Arbeitsbaum-Pfad aus.
ih_repo() {
  local wt="$TMP_CM/$1"
  mkdir -p "$wt/scripts/checks"
  git init -q -b main "$wt" >/dev/null 2>&1
  git -C "$wt" config user.email t@t
  git -C "$wt" config user.name t
  cp "$INSTALL_HOOKS" "$wt/scripts/"
  cp "$CMCHECK" "$wt/scripts/checks/"
  printf '%s\n' "$wt"
}

WT=$(ih_repo install)
# Veralteter Hook-Stand vor dem Lauf → der Installer muss ihn aktualisieren (Retrofit).
printf '#!/usr/bin/env bash\necho veraltet\n' > "$WT/.git/hooks/pre-push"
ih_out=$(bash "$WT/scripts/install-hooks.sh" 2>&1); ih_rc=$?
assert_exit 0 "$ih_rc" "#262 AK7: install-hooks.sh läuft im git-Repo durch (exit 0)"
grep_in "$ih_out" -qF 'vorhandener pre-push Hook wird durch den Factory-Stand ersetzt'
assert_true "$?" "#262: Ersetzen eines abweichenden vorhandenen Hooks wird gemeldet (kein stiller Verlust)"
for hook in pre-commit pre-push commit-msg; do
  [ -x "$WT/.git/hooks/$hook" ]
  assert_true "$?" "#262 AK7: Hook '$hook' installiert und ausführbar"
done
grep -qF 'bash scripts/checks/pre-commit.sh' "$WT/.git/hooks/pre-commit"
assert_true "$?" "#262 AK7: pre-commit-Hook ruft pre-commit.sh auf"
grep -qF 'bash scripts/checks/pre-push.sh' "$WT/.git/hooks/pre-push"
assert_true "$?" "#262 AK7: pre-push-Hook ruft pre-push.sh auf (veralteter Stand überschrieben)"
grep -qF 'veraltet' "$WT/.git/hooks/pre-push"
assert_true "$([ $? -ne 0 ]; echo $?)" "#262 AK7: veralteter Hook-Inhalt bleibt nicht stehen"
{ grep -qF 'scripts/checks/commit-msg-check.sh' "$WT/.git/hooks/commit-msg" &&
  grep -qF 'bash "$CHECK" "$1"' "$WT/.git/hooks/commit-msg"; }
assert_true "$?" "#262 AK7: commit-msg-Hook ruft commit-msg-check.sh mit dem Message-Pfad auf"

# Idempotenz: zweiter Lauf → exit 0, unveränderte Hook-Inhalte, keine Ersetzungs-Warnung.
hooks_before=$(cat "$WT/.git/hooks/pre-commit" "$WT/.git/hooks/pre-push" "$WT/.git/hooks/commit-msg")
ih_out=$(bash "$WT/scripts/install-hooks.sh" 2>&1); ih_rc=$?
assert_exit 0 "$ih_rc" "#262 AK7: wiederholter Aufruf → exit 0 (idempotent)"
grep_in "$ih_out" -qF 'wird durch den Factory-Stand ersetzt'
assert_true "$([ $? -ne 0 ]; echo $?)" "#262: identischer Hook-Stand meldet keine Ersetzung (Warnung diskriminiert)"
hooks_after=$(cat "$WT/.git/hooks/pre-commit" "$WT/.git/hooks/pre-push" "$WT/.git/hooks/commit-msg")
[ "$hooks_before" = "$hooks_after" ]
assert_true "$?" "#262 AK7: wiederholter Aufruf verändert die Hook-Inhalte nicht"

# Kein git-Repo → fail-closed (kein stilles „nichts installiert, alles gut").
mkdir -p "$TMP_CM/nogit/scripts"; cp "$INSTALL_HOOKS" "$TMP_CM/nogit/scripts/"
bash "$TMP_CM/nogit/scripts/install-hooks.sh" >/dev/null 2>&1
assert_true "$([ $? -ne 0 ]; echo $?)" "#262: install-hooks.sh ohne git-Repo → exit ≠ 0 (fail-closed)"

# Gesetztes core.hooksPath (z. B. husky): Git führt NUR Hooks aus diesem Verzeichnis aus –
# eine Installation nach .git/hooks wäre wirkungslos. Fail-closed statt Schein-Erfolg.
WT=$(ih_repo hookspath)
git -C "$WT" config core.hooksPath ".husky"
ih_out=$(bash "$WT/scripts/install-hooks.sh" 2>&1); ih_rc=$?
assert_true "$([ $ih_rc -ne 0 ]; echo $?)" "#262: gesetztes core.hooksPath → exit ≠ 0 (fail-closed, keine wirkungslose Installation)"
grep_in "$ih_out" -qF 'core.hooksPath'
assert_true "$?" "#262: Abbruch nennt core.hooksPath als Ursache (pfadspezifisches Signal)"
[ -e "$WT/.git/hooks/commit-msg" ]
assert_true "$([ $? -ne 0 ]; echo $?)" "#262: bei gesetztem core.hooksPath wird kein Hook geschrieben"
# Gegenprobe: dieselbe Repo-Anlage OHNE die Option installiert wie gewohnt (die Ablehnung
# hängt an der Option, nicht am Testrepo).
git -C "$WT" config --unset core.hooksPath
bash "$WT/scripts/install-hooks.sh" >/dev/null 2>&1
assert_exit 0 "$?" "#262: ohne core.hooksPath läuft dasselbe Repo durch (Gegenprobe)"
[ -x "$WT/.git/hooks/commit-msg" ]
assert_true "$?" "#262: Gegenprobe installiert den commit-msg-Hook"

# Worktree-Fall (ADR-042-Begründung): Hooks liegen im gemeinsamen git-Verzeichnis und
# gelten damit repo-weit – ein Lauf aus dem Worktree heraus installiert in den Hauptbaum.
WT=$(ih_repo worktreebase)
git -C "$WT" add -A >/dev/null 2>&1
git -C "$WT" commit -q -m "chore: init" >/dev/null 2>&1
git -C "$WT" worktree add -q -b feature/262-probe "$TMP_CM/worktreebase-wt" >/dev/null 2>&1
bash "$TMP_CM/worktreebase-wt/scripts/install-hooks.sh" >/dev/null 2>&1
assert_exit 0 "$?" "#262: install-hooks.sh läuft aus einem Worktree heraus durch"
[ -x "$WT/.git/hooks/commit-msg" ]
assert_true "$?" "#262: aus dem Worktree installierter Hook landet im gemeinsamen .git (gilt repo-weit)"

echo ""
echo "#262 commit-msg-Hook end-to-end (echtes 'git commit' im Wegwerf-Repo):"

# cm_e2e_repo <name> → Repo mit real installierten Hooks. Der pre-commit-Hook wird bewusst
# durch einen No-op ersetzt: nur der commit-msg-Pfad darf über Erfolg/Ablehnung entscheiden
# (pre-commit.sh ruft `pnpm lint` und ist im Wegwerf-Repo gar nicht vorhanden – sonst wäre
# der Test rot aus dem falschen Grund, Lesson nothra/tch-gastro-services#214).
cm_e2e_repo() {
  local wt
  wt=$(ih_repo "$1")
  git -C "$wt" add -A >/dev/null 2>&1
  git -C "$wt" commit -q -m "chore: init" >/dev/null 2>&1
  bash "$wt/scripts/install-hooks.sh" >/dev/null 2>&1
  # Fail-closed: ohne installierten Hook wären die folgenden Erfolgsfälle grün aus dem
  # falschen Grund (nichts würde prüfen). Kein assert_* hier – die Ausgabe dieser Funktion
  # wird per Kommandosubstitution gelesen.
  if [ ! -x "$wt/.git/hooks/commit-msg" ]; then
    echo "cm_e2e_repo: commit-msg-Hook wurde in '$wt' nicht installiert" >&2
    return 1
  fi
  printf '#!/usr/bin/env bash\nexit 0\n' > "$wt/.git/hooks/pre-commit"
  chmod +x "$wt/.git/hooks/pre-commit"
  printf '%s\n' "$wt"
}

WT=$(cm_e2e_repo e2e-regular)
echo "x" > "$WT/x.txt"; git -C "$WT" add -A
git -C "$WT" commit -q -m "fix: foo" >/dev/null 2>&1
assert_exit 0 "$?" "#262 AK1: reguläre Message wird wie bisher committet"
[ "$(git -C "$WT" log --format=%s -1)" = "fix: foo" ]
assert_true "$?" "#262 AK1: Commit trägt die unveränderte Message"

for flag_case in "--help" "-h"; do
  WT=$(cm_e2e_repo "e2e-${flag_case//-/}")
  HEAD_BEFORE=$(git -C "$WT" rev-parse HEAD)
  echo "x" > "$WT/x.txt"; git -C "$WT" add -A
  cm_out=$(git -C "$WT" commit -q -m "$flag_case" 2>&1); cm_rc=$?
  assert_true "$([ $cm_rc -ne 0 ]; echo $?)" "#262 AK2: 'git commit -m $flag_case' → exit ≠ 0"
  [ "$(git -C "$WT" rev-parse HEAD)" = "$HEAD_BEFORE" ]
  assert_true "$?" "#262 AK2: bei '$flag_case' entsteht kein Commit"
  # Pfadspezifisches Signal: die Ablehnung stammt aus dem Flag-Guard, nicht von git selbst.
  grep_in "$cm_out" -qF 'sieht aus wie ein CLI-Flag'
  assert_true "$?" "#262 AK2: Ablehnung von '$flag_case' stammt aus dem commit-msg-Guard"
done

# Editor-Pfad end-to-end (`git commit` ohne `-m`): der Editor stellt die Flag-Zeile vor das
# Template, dessen Kommentarzeilen Git erst NACH dem Hook entfernt. Ohne eigenes Verwerfen der
# Kommentarzeilen entstünde hier ein Commit mit der Message '--help'.
WT=$(cm_e2e_repo e2e-editor)
HEAD_BEFORE=$(git -C "$WT" rev-parse HEAD)
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "--help" | cat - "$1" > "$1.neu"\nmv "$1.neu" "$1"\n' > "$WT/editor.sh"
chmod +x "$WT/editor.sh"
echo "x" > "$WT/x.txt"; git -C "$WT" add -A
cm_out=$(GIT_EDITOR="$WT/editor.sh" git -C "$WT" commit 2>&1); cm_rc=$?
assert_true "$([ $cm_rc -ne 0 ]; echo $?)" "#262 AK2: 'git commit' über den Editor mit --help → exit ≠ 0"
[ "$(git -C "$WT" rev-parse HEAD)" = "$HEAD_BEFORE" ]
assert_true "$?" "#262 AK2: über den Editor-Pfad entsteht kein '--help'-Commit"
grep_in "$cm_out" -qF 'sieht aus wie ein CLI-Flag'
assert_true "$?" "#262 AK2: Ablehnung auf dem Editor-Pfad stammt aus dem commit-msg-Guard"
# Gegenprobe: eine reguläre Message läuft über denselben Editor-Pfad durch.
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "fix: ueber den editor" | cat - "$1" > "$1.neu"\nmv "$1.neu" "$1"\n' > "$WT/editor.sh"
GIT_EDITOR="$WT/editor.sh" git -C "$WT" commit >/dev/null 2>&1
assert_exit 0 "$?" "#262 AK1: reguläre Message über den Editor-Pfad wird committet (Gegenprobe)"
[ "$(git -C "$WT" log --format=%s -1)" = "fix: ueber den editor" ]
assert_true "$?" "#262 AK1: Editor-Commit trägt die unveränderte Message"

# Verbose-Pfad (`git commit -v`/`--verbose`): Git hängt den Diff unterhalb der Scissors-Zeile
# UNPRÄFIGIERT an – ohne den Abbruch an der Scissors-Zeile bliebe der Diff in der Message
# stehen und der Trim-Vergleich griffe nicht mehr (empirisch mit git 2.50 belegt).
WT=$(cm_e2e_repo e2e-verbose)
HEAD_BEFORE=$(git -C "$WT" rev-parse HEAD)
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "--help" | cat - "$1" > "$1.neu"\nmv "$1.neu" "$1"\n' > "$WT/editor.sh"
chmod +x "$WT/editor.sh"
echo "x" > "$WT/x.txt"; git -C "$WT" add -A
cm_out=$(GIT_EDITOR="$WT/editor.sh" git -C "$WT" commit -v 2>&1); cm_rc=$?
assert_true "$([ $cm_rc -ne 0 ]; echo $?)" "#262: 'git commit -v' mit --help oberhalb des verbose-Diffs → exit ≠ 0"
[ "$(git -C "$WT" rev-parse HEAD)" = "$HEAD_BEFORE" ]
assert_true "$?" "#262: über den verbose-Pfad entsteht kein '--help'-Commit"
grep_in "$cm_out" -qF 'sieht aus wie ein CLI-Flag'
assert_true "$?" "#262: Ablehnung auf dem verbose-Pfad stammt aus dem commit-msg-Guard"

# --cleanup=scissors (ohne -v): die Scissors-Zeile ist selbst kommentar-präfigiert und damit
# schon vor dem Fix unkritisch – Gegenprobe, dass der neue Abbruch diesen Fall nicht bricht.
WT=$(cm_e2e_repo e2e-scissors)
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "fix: mit scissors" | cat - "$1" > "$1.neu"\nmv "$1.neu" "$1"\n' > "$WT/editor.sh"
chmod +x "$WT/editor.sh"
echo "x" > "$WT/x.txt"; git -C "$WT" add -A
GIT_EDITOR="$WT/editor.sh" git -C "$WT" commit --cleanup=scissors >/dev/null 2>&1
assert_exit 0 "$?" "#262: reguläre Message mit --cleanup=scissors wird committet (Gegenprobe)"
[ "$(git -C "$WT" log --format=%s -1)" = "fix: mit scissors" ]
assert_true "$?" "#262: --cleanup=scissors-Commit trägt die unveränderte Message"

WT=$(cm_e2e_repo e2e-dashx)
echo "x" > "$WT/x.txt"; git -C "$WT" add -A
git -C "$WT" commit -q -m "-x" >/dev/null 2>&1
assert_exit 0 "$?" "#262 AK3: '-x' als Message bleibt erlaubt (kein zu breites Matching)"
[ "$(git -C "$WT" log --format=%s -1)" = "-x" ]
assert_true "$?" "#262 AK3: Commit mit Message '-x' entsteht unverändert"

# Der Hook gilt repo-weit, auch auf Branches ohne das Prüfskript (ältere Feature-Branches,
# `git bisect`, vor dem Merge angelegte Worktrees). Dort darf er nicht JEDEN Commit mit
# „No such file or directory" blockieren → bewusste Fail-open-Ausnahme (ADR-042).
WT=$(cm_e2e_repo e2e-nocheck)
rm -f "$WT/scripts/checks/commit-msg-check.sh"
echo "x" > "$WT/x.txt"; git -C "$WT" add -A
# LC_ALL=C: die Abwesenheits-Prüfung unten sucht die englische git/bash-Meldung – unter einer
# deutschen Locale hieße sie „Datei oder Verzeichnis nicht gefunden" und der Grep ginge ins Leere.
cm_out=$(LC_ALL=C git -C "$WT" commit -q -m "fix: branch ohne pruefskript" 2>&1); cm_rc=$?
assert_exit 0 "$cm_rc" "#262: fehlendes commit-msg-check.sh blockiert den Commit nicht (Fail-open-Ausnahme)"
grep_in "$cm_out" -qF 'No such file or directory'
assert_true "$([ $? -ne 0 ]; echo $?)" "#262: kein kryptischer 'No such file'-Fehler auf Branches ohne Prüfskript"
[ "$(git -C "$WT" log --format=%s -1)" = "fix: branch ohne pruefskript" ]
assert_true "$?" "#262: Commit auf einem Branch ohne Prüfskript entsteht regulär"
# Diskriminierung: liegt das Skript wieder vor, greift der Guard unverändert (die Ausnahme
# deckt ausschließlich den Nicht-vorhanden-Fall ab, nicht den Guard selbst).
cp "$CMCHECK" "$WT/scripts/checks/"
echo "y" > "$WT/y.txt"; git -C "$WT" add -A
git -C "$WT" commit -q -m "--help" >/dev/null 2>&1
assert_true "$([ $? -ne 0 ]; echo $?)" "#262: mit wieder vorhandenem Prüfskript lehnt der Hook '--help' weiterhin ab"

rm -rf "$TMP_CM"

# nothra/tch-gastro-services#262 (Hook-Installation delegiert an install-hooks.sh, fail-closed → Exit ≠ 0): seit Factory-Issue #92 am Neuprojekt-Modus
# `factory-sync.sh --init` geprüft – Testgruppe scripts/checks/tests/factory-lock-92-tests.sh (Factory-ADR-063 E57).

# ─── nothra/tch-gastro-services#431 T1a-2 · Gruppe G: Erweiterungspunkte in den Git-Gates (AK-G1…G4, F-5) ─────────────
echo ""
echo "#431 AK-G: pre-commit.d / pre-push.d:"
unset FACTORY_LINT_COMMAND FACTORY_TEST_COMMAND FACTORY_COVERAGE_COMMAND
GATE_LIB_431="$SCRIPTS_DIR/lib/gate-config.sh"

# mk_gate_root_431 <dir> – Wegwerf-Projektwurzel mit Kopie der Gates + Lib + Defaults auf einem Feature-Branch.
mk_gate_root_431() {
  mkdir -p "$1/scripts/checks" "$1/scripts/lib"
  cp "$CHECKS_DIR/pre-commit.sh" "$CHECKS_DIR/pre-push.sh" "$1/scripts/checks/"
  cp "$GATE_LIB_431" "$SCRIPTS_DIR/lib/content-guard.sh" "$1/scripts/lib/"
  cp "$FACTORY_ROOT/factory.defaults.yml" "$1/"
  mk_feature_repo "$1" feature/431-gate-test
}
# run_gate_431 <root> <pre-commit|pre-push> [env…] – Gate mit neutralisierten Kommandos; stdout+stderr, Exit-Code via $RC_431.
run_gate_431() {
  local root="$1" gate="$2"; shift 2
  GATE_OUT_431="$( cd "$root" && env FACTORY_LINT_COMMAND=true FACTORY_TEST_COMMAND=true \
      FACTORY_TYPECHECK_COMMAND=true FACTORY_FORMAT_COMMAND=true "$@" \
      bash "scripts/checks/$gate.sh" 2>&1 )"
  RC_431=$?
}

TMP_G431="$(mktemp -d)"
mk_gate_root_431 "$TMP_G431"
for gate_431 in pre-push pre-commit; do
  d_431="$TMP_G431/scripts/project/checks/$gate_431.d"
  # AK-G2: Verzeichnis fehlt → Gate läuft ohne Fehler weiter; leer → ebenso.
  run_gate_431 "$TMP_G431" "$gate_431"
  assert_exit 0 "$RC_431" "#431 AK-G2: $gate_431 ohne Projekt-Verzeichnis → exit 0"
  mkdir -p "$d_431"
  run_gate_431 "$TMP_G431" "$gate_431"
  assert_exit 0 "$RC_431" "#431 AK-G2: $gate_431 mit leerem $gate_431.d → exit 0"
  : > "$d_431/.gitkeep"
  run_gate_431 "$TMP_G431" "$gate_431"
  assert_exit 0 "$RC_431" "#431 AK-G2: $gate_431: .gitkeep zählt nicht als Projekt-Check"

  # AK-G1: lexikalische Reihenfolge, Fehlschlag → rot mit Skriptname.
  printf '#!/usr/bin/env bash\necho b >> "%s/order.log"\n' "$TMP_G431" > "$d_431/20-zweiter.sh"
  printf '#!/usr/bin/env bash\necho a >> "%s/order.log"\n' "$TMP_G431" > "$d_431/10-erster.sh"
  chmod +x "$d_431/20-zweiter.sh" "$d_431/10-erster.sh"
  rm -f "$TMP_G431/order.log"
  run_gate_431 "$TMP_G431" "$gate_431"
  assert_exit 0 "$RC_431" "#431 AK-G1: $gate_431 führt grüne Projekt-Checks aus → exit 0"
  assert_true "$([ "$(tr -d '\n' < "$TMP_G431/order.log")" = "ab" ]; echo $?)" "#431 AK-G1: $gate_431: Projekt-Checks laufen lexikalisch (10-erster vor 20-zweiter)"
  printf '#!/usr/bin/env bash\necho kaputt-meldung\nexit 3\n' > "$d_431/15-rot.sh"; chmod +x "$d_431/15-rot.sh"
  run_gate_431 "$TMP_G431" "$gate_431"
  assert_exit 1 "$RC_431" "#431 AK-G1/F-5: $gate_431 mit fehlschlagendem Projekt-Check → exit 1"
  assert_contains_286 "$GATE_OUT_431" '15-rot.sh' "#431 AK-G1/F-5: $gate_431 nennt das fehlgeschlagene Skript"
  assert_contains_286 "$GATE_OUT_431" 'kaputt-meldung' "#431 AK-G1: $gate_431 zeigt die Ausgabe des fehlgeschlagenen Checks"
  rm -f "$d_431/15-rot.sh"

  # AK-G3: nicht ausführbar → rot mit Hinweis auf das Ausführbar-Bit.
  printf '#!/usr/bin/env bash\nexit 0\n' > "$d_431/30-nicht-ausfuehrbar.sh"
  run_gate_431 "$TMP_G431" "$gate_431"
  assert_exit 1 "$RC_431" "#431 AK-G3/F-5: $gate_431 mit nicht ausführbarer Datei → exit 1"
  assert_contains_286 "$GATE_OUT_431" '30-nicht-ausfuehrbar.sh' "#431 AK-G3: $gate_431 nennt die nicht ausführbare Datei"
  assert_contains_286 "$GATE_OUT_431" 'Ausführbar-Bit' "#431 AK-G3: $gate_431 weist auf das fehlende Ausführbar-Bit hin"
  rm -f "$d_431/30-nicht-ausfuehrbar.sh"
done
rm -rf "$TMP_G431"

# AK-G4 (Mechanik, neutral): ein Check im Erweiterungspunkt pre-push.d blockiert den Push, solange er rot ist;
# pre-push.sh selbst kennt keinen Projekt-Check namentlich. Die Prüfung am echten Routen-Check steht in der Projekt-Suite.
TMP_G4_431="$(mktemp -d)"
mk_gate_root_431 "$TMP_G4_431"
mkdir -p "$TMP_G4_431/scripts/project/checks/pre-push.d"
printf '#!/usr/bin/env bash\n[ -e "%s/drift" ] && { echo "drift-gefunden"; exit 1; }\nexit 0\n' "$TMP_G4_431" > "$TMP_G4_431/scripts/project/checks/pre-push.d/10-drift-check.sh"
chmod +x "$TMP_G4_431/scripts/project/checks/pre-push.d/10-drift-check.sh"
run_gate_431 "$TMP_G4_431" pre-push
assert_exit 0 "$RC_431" "#432 AK-G4 (neutral): Check im Erweiterungspunkt grün → pre-push exit 0"
: > "$TMP_G4_431/drift"
run_gate_431 "$TMP_G4_431" pre-push
assert_exit 1 "$RC_431" "#432 AK-G4 (neutral): Drift im Erweiterungspunkt-Check blockiert den Push (Verhaltenstest)"
assert_contains_286 "$GATE_OUT_431" '10-drift-check.sh' "#432 AK-G4 (neutral): die Meldung nennt den Projekt-Check"
rm -rf "$TMP_G4_431"

# ─── nothra/tch-gastro-services#431 T1a-2 · Gruppe H: Gate-Kommandos aus der Konfiguration (AK-H1…H6, F-6) ─────────────
echo ""
echo "#431 AK-H: commands.* in factory.config.yml:"
if [ "$HAS_YQ" = 1 ]; then
  for k_431 in lint test typecheck format coverage; do
    d_431="$(yq ".commands.$k_431 // \"\"" "$FACTORY_ROOT/factory.defaults.yml")"
    assert_true "$([ -z "$d_431" ]; echo $?)" "#431 AK-H2: factory.defaults.yml hat keinen Default für commands.$k_431 (Ist: '$d_431')"
  done
  assert_true "$(! grep_in "$(yq '.commands' "$FACTORY_ROOT/factory.defaults.yml")" -q pnpm; echo $?)" "#431 AK-H2: kein pnpm im commands-Block der Defaults"

  # AK-H3: die Gates lesen aus der Konfiguration; Env hat Vorrang.
  TMP_H3="$(mktemp -d)"
  mk_gate_root_431 "$TMP_H3"
  cat > "$TMP_H3/factory.config.yml" <<CFG
commands:
  lint: "touch '$TMP_H3/cfg-lint'"
  test: "touch '$TMP_H3/cfg-test'"
  typecheck: "touch '$TMP_H3/cfg-typecheck'"
  format: "touch '$TMP_H3/cfg-format'"
CFG
  ( cd "$TMP_H3" && env -u FACTORY_LINT_COMMAND -u FACTORY_TEST_COMMAND -u FACTORY_TYPECHECK_COMMAND -u FACTORY_FORMAT_COMMAND \
      bash scripts/checks/pre-push.sh >/dev/null 2>&1 )
  assert_exit 0 "$?" "#431 AK-H3: pre-push läuft allein mit commands.* aus der Config"
  for k_431 in test typecheck format; do
    assert_true "$([ -f "$TMP_H3/cfg-$k_431" ]; echo $?)" "#431 AK-H3: pre-push führt commands.$k_431 aus der Config aus"
  done
  ( cd "$TMP_H3" && env -u FACTORY_LINT_COMMAND bash scripts/checks/pre-commit.sh >/dev/null 2>&1 )
  assert_exit 0 "$?" "#431 AK-H3: pre-commit läuft allein mit commands.lint aus der Config"
  assert_true "$([ -f "$TMP_H3/cfg-lint" ]; echo $?)" "#431 AK-H3: pre-commit führt commands.lint aus der Config aus"
  rm -f "$TMP_H3"/cfg-*
  ( cd "$TMP_H3" && env -u FACTORY_LINT_COMMAND -u FACTORY_TYPECHECK_COMMAND -u FACTORY_FORMAT_COMMAND \
      FACTORY_TEST_COMMAND="touch '$TMP_H3/env-test'" bash scripts/checks/pre-push.sh >/dev/null 2>&1 )
  assert_true "$([ -f "$TMP_H3/env-test" ] && [ ! -f "$TMP_H3/cfg-test" ]; echo $?)" "#431 AK-H3: FACTORY_TEST_COMMAND hat Vorrang vor commands.test"
  # Leerer Format-Wert = übersprungen: per Env (Opt-out, schlägt die Config) und per leerer Config.
  rm -f "$TMP_H3"/cfg-* "$TMP_H3"/env-*
  ( cd "$TMP_H3" && env -u FACTORY_LINT_COMMAND -u FACTORY_TEST_COMMAND -u FACTORY_TYPECHECK_COMMAND \
      FACTORY_FORMAT_COMMAND="" bash scripts/checks/pre-push.sh >/dev/null 2>&1 )
  assert_true "$([ ! -f "$TMP_H3/cfg-format" ]; echo $?)" "#431 AK-H3: leerer FACTORY_FORMAT_COMMAND überspringt das Format-Gate trotz commands.format"
  sed -i.bak 's|^  format: .*|  format: ""|' "$TMP_H3/factory.config.yml"; rm -f "$TMP_H3/factory.config.yml.bak"
  ( cd "$TMP_H3" && env -u FACTORY_LINT_COMMAND -u FACTORY_TEST_COMMAND -u FACTORY_TYPECHECK_COMMAND -u FACTORY_FORMAT_COMMAND \
      bash scripts/checks/pre-push.sh >/dev/null 2>&1 )
  assert_exit 0 "$?" "#431 AK-H3: leeres commands.format überspringt das Format-Gate (kein Fehler)"
  rm -rf "$TMP_H3"

  # AK-H4/F-6: Pflicht-Kommando fehlt in Config und Env → Gate bricht mit Schlüsselnamen ab (kein pnpm-Fallback).
  TMP_H4="$(mktemp -d)"
  mk_gate_root_431 "$TMP_H4"
  for k_431 in test typecheck; do
    args_431=(FACTORY_FORMAT_COMMAND=true)
    [ "$k_431" != test ] && args_431+=(FACTORY_TEST_COMMAND=true)
    [ "$k_431" != typecheck ] && args_431+=(FACTORY_TYPECHECK_COMMAND=true)
    out_431="$( cd "$TMP_H4" && env -u FACTORY_TEST_COMMAND -u FACTORY_TYPECHECK_COMMAND -u FACTORY_FORMAT_COMMAND \
        "${args_431[@]}" bash scripts/checks/pre-push.sh 2>&1 )"; rc_431=$?
    assert_exit 1 "$rc_431" "#431 AK-H4/F-6: pre-push ohne $k_431-Kommando → exit 1"
    assert_contains_286 "$out_431" "commands.$k_431" "#431 AK-H4/F-6: die Meldung nennt den Schlüssel commands.$k_431"
    assert_absent "$out_431" 'pnpm' "#431 AK-H4: kein stiller pnpm-Fallback für $k_431"
  done
  out_431="$( cd "$TMP_H4" && env -u FACTORY_LINT_COMMAND bash scripts/checks/pre-commit.sh 2>&1 )"; rc_431=$?
  assert_exit 1 "$rc_431" "#431 AK-H4/F-6: pre-commit ohne Lint-Kommando → exit 1"
  assert_contains_286 "$out_431" 'commands.lint' "#431 AK-H4/F-6: die Meldung nennt den Schlüssel commands.lint"
  rm -rf "$TMP_H4"

  # AK-H5: config-validation lehnt ungültigen Typ in commands.* ab (Positiv- und Negativtest).
  TMP_H5="$(mktemp -d)"
  CVC_431="$CHECKS_DIR/config-validation-check.sh"
  printf 'commands:\n  lint: "pnpm lint"\n  install: ""\nstart_work:\n  hint: "x"\n' > "$TMP_H5/ok.yml"
  bash "$CVC_431" "$FACTORY_ROOT/factory.defaults.yml" "$TMP_H5/ok.yml" >/dev/null 2>&1
  assert_exit 0 "$?" "#431 AK-H5: commands.* als Strings → gültig (Positivtest)"
  bash "$CVC_431" "$FACTORY_ROOT/factory.defaults.yml" "$FACTORY_ROOT/factory.config.yml" >/dev/null 2>&1
  assert_exit 0 "$?" "#431 AK-H5: die echte factory.config.yml ist gültig"
  for bad_431 in "lint: 5" "lint: true" "lint:" "lint: [a, b]" "lint: {a: b}" "neu: x"; do
    printf 'commands:\n  %s\n' "$bad_431" > "$TMP_H5/bad.yml"
    out_431="$(bash "$CVC_431" "$FACTORY_ROOT/factory.defaults.yml" "$TMP_H5/bad.yml" 2>&1)"; rc_431=$?
    assert_true "$([ "$rc_431" -ne 0 ]; echo $?)" "#431 AK-H5: ungültiges commands.* '$bad_431' → abgelehnt (exit $rc_431)"
  done
  printf 'commands:\n  lint: 5\n' > "$TMP_H5/bad.yml"
  out_431="$(bash "$CVC_431" "$FACTORY_ROOT/factory.defaults.yml" "$TMP_H5/bad.yml" 2>&1)"
  assert_contains_286 "$out_431" 'commands.lint' "#431 AK-H5: die Ablehnung nennt den Schlüssel commands.lint"
  printf 'start_work:\n  hint: 5\n' > "$TMP_H5/bad.yml"
  bash "$CVC_431" "$FACTORY_ROOT/factory.defaults.yml" "$TMP_H5/bad.yml" >/dev/null 2>&1
  assert_true "$([ "$?" -ne 0 ]; echo $?)" "#431 AK-H5: start_work.hint als Zahl → abgelehnt"

  # #47 AK13/AK14: start_work.copy_files (Regel 9). Je Ablehnungsgrund ein eigener Negativtest, der Schlüssel UND
  # Grund in der Meldung nachweist – nur der Exit-Code bewiese nicht, dass Regel 9 (und nicht eine andere) greift.
  printf 'start_work:\n  copy_files: [".env.local", "config/local.yml"]\n' > "$TMP_H5/ok.yml"
  bash "$CVC_431" "$FACTORY_ROOT/factory.defaults.yml" "$TMP_H5/ok.yml" >/dev/null 2>&1
  assert_exit 0 "$?" "#47 AK13: start_work.copy_files mit gültigen Pfaden → gültig"
  printf 'start_work:\n  copy_files: ["mit leerzeichen/datei.conf"]\n' > "$TMP_H5/ok.yml"
  bash "$CVC_431" "$FACTORY_ROOT/factory.defaults.yml" "$TMP_H5/ok.yml" >/dev/null 2>&1
  assert_exit 0 "$?" "#47 AK13: ein Pfad mit Leerzeichen ist gültig"
  while IFS='|' read -r val_47 reason_47; do
    printf 'start_work:\n  copy_files: %s\n' "$val_47" > "$TMP_H5/bad.yml"
    out_431="$(bash "$CVC_431" "$FACTORY_ROOT/factory.defaults.yml" "$TMP_H5/bad.yml" 2>&1)"; rc_431=$?
    assert_true "$([ "$rc_431" -ne 0 ]; echo $?)" "#47 AK14: copy_files $val_47 → abgelehnt (exit $rc_431)"
    assert_contains_286 "$out_431" 'start_work.copy_files' "#47 AK14: copy_files $val_47 – die Meldung nennt den Schlüssel"
    assert_contains_286 "$out_431" "$reason_47" "#47 AK14: copy_files $val_47 – die Meldung nennt den Grund ($reason_47)"
  done <<'BAD47'
["/etc/passwd"]|absoluter Pfad
["../x"]|'..'-Segment
["a/../../x"]|'..'-Segment
[""]|leerer Pfad
[5]|vom Typ !!int
[true]|vom Typ !!bool
[null]|vom Typ !!null
".env.local"|keine Liste
["config/"]|abschließendes '/'
["a\nb"]|Steuerzeichen
BAD47
  rm -rf "$TMP_H5"
else
  skip_yq "#431 AK-H1…H5: commands.* (Config, Gates, Validierung)"
fi

# AK-H6: start-work: Install-Schritt + Seed-Hinweis aus der Config; ohne Eintrag entfällt der Schritt still.
if [ "$HAS_YQ" = 1 ]; then
  TMP_H6="$(mktemp -d)"
  REPO_H6="$(mk_start_work_fixture_431 "$TMP_H6" $'commands:\n  install: "touch install-ran.marker"\nstart_work:\n  hint: "Eigener Hinweis aus der Config"')"
  OUT_H6="$(run_start_work_431 "$TMP_H6" "$REPO_H6" wt 931 hint-test)"
  assert_true "$([ -f "$TMP_H6/wt/feature-931-hint-test/install-ran.marker" ]; echo $?)" "#431 AK-H6: start-work führt commands.install im Worktree aus"
  assert_contains_286 "$OUT_H6" 'Eigener Hinweis aus der Config' "#431 AK-H6: start-work gibt start_work.hint aus (seit #47 unabhängig von einer Kopie)"
  assert_absent "$OUT_H6" 'db:seed' "#431 AK-H6: kein hartkodierter db:seed-Hinweis mehr im Skript"
  # Ohne Eintrag: kein Install-Schritt, kein Hinweis, kein Fehler.
  printf 'schemaVersion: 1\n' > "$REPO_H6/factory.config.yml"
  OUT_H6="$(run_start_work_431 "$TMP_H6" "$REPO_H6" wt2 932 ohne-eintrag)"; rc_431=$?
  assert_exit 0 "$rc_431" "#431 AK-H6: ohne commands.install/start_work.hint läuft start-work fehlerfrei"
  assert_true "$([ ! -f "$TMP_H6/wt2/feature-932-ohne-eintrag/install-ran.marker" ]; echo $?)" "#431 AK-H6: ohne commands.install entfällt der Install-Schritt"
  assert_absent "$OUT_H6" 'im Worktree (FACTORY_WT_SKIP_INSTALL' "#431 AK-H6: ohne commands.install keine Install-Meldung (still)"
  rm -rf "$TMP_H6"
else
  skip_yq "#431 AK-H6: start-work liest Install-Schritt und Hinweis aus der Config"
fi

# ─── nothra/tch-gastro-services#431 /test-Ergänzungen: Fail-closed bei unlesbarer Config, Fail-open beim Install-Schritt ───
echo ""
echo "#431 /test: yq defekt → Gate fail-closed; fehlgeschlagener Install-Schritt → Warnung:"
unset FACTORY_LINT_COMMAND FACTORY_TEST_COMMAND FACTORY_COVERAGE_COMMAND
TMP_T431="$(mktemp -d)"
mk_gate_root_431 "$TMP_T431"
printf 'commands:\n  test: "true"\n  typecheck: "true"\n  format: "true"\n  lint: "true"\n' > "$TMP_T431/factory.config.yml"
mkdir -p "$TMP_T431/bin"
printf '#!/bin/sh\nexit 1\n' > "$TMP_T431/bin/yq"; chmod +x "$TMP_T431/bin/yq"
# Kontrolle: mit funktionierendem yq läuft dasselbe Setup grün (sonst wäre das Rot unten nicht yq-bedingt).
( cd "$TMP_T431" && env -u FACTORY_LINT_COMMAND -u FACTORY_TEST_COMMAND -u FACTORY_TYPECHECK_COMMAND -u FACTORY_FORMAT_COMMAND \
    bash scripts/checks/pre-push.sh >/dev/null 2>&1 )
assert_exit 0 "$?" "#431 /test (Kontrolle): Config mit allen Kommandos und funktionierendem yq → pre-push exit 0"
out_t431="$( cd "$TMP_T431" && PATH="$TMP_T431/bin:$PATH" \
    env -u FACTORY_LINT_COMMAND -u FACTORY_TEST_COMMAND -u FACTORY_TYPECHECK_COMMAND -u FACTORY_FORMAT_COMMAND \
    bash scripts/checks/pre-push.sh 2>&1 )"; rc_t431=$?
assert_exit 1 "$rc_t431" "#431 /test: defektes yq (Config nicht lesbar) → pre-push blockiert fail-closed"
out_t431="$( cd "$TMP_T431" && PATH="$TMP_T431/bin:$PATH" env -u FACTORY_LINT_COMMAND bash scripts/checks/pre-commit.sh 2>&1 )"; rc_t431=$?
assert_exit 1 "$rc_t431" "#431 /test: defektes yq → pre-commit blockiert fail-closed"
# Env-Override braucht die Config nicht: mit allen Env-Kommandos läuft das Gate trotz defektem yq (Opt-out-Weg bleibt).
( cd "$TMP_T431" && PATH="$TMP_T431/bin:$PATH" FACTORY_TEST_COMMAND=true FACTORY_TYPECHECK_COMMAND=true FACTORY_FORMAT_COMMAND=true \
    bash scripts/checks/pre-push.sh >/dev/null 2>&1 )
assert_exit 0 "$?" "#431 /test: gesetzte Env-Kommandos brauchen die Config nicht – defektes yq blockiert dann nicht"
rm -rf "$TMP_T431"

if [ "$HAS_YQ" = 1 ]; then
  TMP_T2_431="$(mktemp -d)"
  REPO_T2_431="$(mk_start_work_fixture_431 "$TMP_T2_431" $'commands:\n  install: "false"')"
  out_t431="$(run_start_work_431 "$TMP_T2_431" "$REPO_T2_431" wt 933 install-fehlt)"; rc_t431=$?
  assert_exit 0 "$rc_t431" "#431 /test AK-H6: fehlgeschlagenes commands.install bricht start-work nicht ab (exit 0)"
  assert_contains_286 "$out_t431" 'false fehlgeschlagen' "#431 /test AK-H6: der fehlgeschlagene Install-Schritt erzeugt eine Warnung mit dem Kommando"
  assert_true "$([ -d "$TMP_T2_431/wt/feature-933-install-fehlt" ]; echo $?)" "#431 /test AK-H6: der Worktree besteht trotz fehlgeschlagenem Install"
  rm -rf "$TMP_T2_431"
else
  skip_yq "#431 /test AK-H6: fehlgeschlagener Install-Schritt"
fi

# ─── Hook-Umgebung: GIT_DIR & Co. schlagen nicht in Wegwerf-Repos durch (Factory-Issue #6) ───────
# Läuft die Suite als commands.test aus dem pre-push-Hook eines Worktrees, exportiert Git GIT_DIR/GIT_WORK_TREE/
# GIT_INDEX_FILE – ohne Neutralisierung ändern die Wegwerf-Repos der Tests den echten Worktree (Branch, Remote, Dateien).
echo ""
echo "Hook-Umgebung (Factory-Issue #6): Suite-Helfer neutralisieren repo-lokale Git-Variablen:"
TMP_ENV_6="$(mktemp -d)"
git init -q "$TMP_ENV_6/decoy"
git init -q "$TMP_ENV_6/probe"
env_toplevel_6="$(GIT_DIR="$TMP_ENV_6/decoy/.git" GIT_WORK_TREE="$TMP_ENV_6/decoy" GIT_INDEX_FILE="$TMP_ENV_6/decoy/.git/index" \
  bash -c 'source "$1/tests/lib/assert-helpers.sh"; cd "$2" && git rev-parse --show-toplevel' _ "$CHECKS_DIR" "$TMP_ENV_6/probe")"
assert_true "$([ "$(cd "$env_toplevel_6" && pwd -P)" = "$(cd "$TMP_ENV_6/probe" && pwd -P)" ]; echo $?)" \
  "Hook-Umgebung: mit gesetztem GIT_DIR löst git nach dem Sourcen der Helfer das Wegwerf-Repo auf, nicht das Original"
for var_env_6 in GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_PREFIX GIT_OBJECT_DIRECTORY; do
  left_env_6="$(env "$var_env_6=/nicht/da" bash -c 'source "$1/tests/lib/assert-helpers.sh"; printf %s "${!2-unset}"' _ "$CHECKS_DIR" "$var_env_6")"
  assert_true "$([ "$left_env_6" = unset ]; echo $?)" "Hook-Umgebung: $var_env_6 ist nach dem Sourcen der Helfer nicht mehr gesetzt"
done
rm -rf "$TMP_ENV_6"

test_group_finish
