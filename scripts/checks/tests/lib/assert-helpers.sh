#!/usr/bin/env bash
# assert-helpers.sh – gemeinsame Prüf-Helfer der Test-Suiten (Factory-Datei, nothra/tch-gastro-services#432 / Q10)
#
# Wird gesourct – nie direkt ausgeführt – von `scripts/checks/tests/run-tests.sh` (Factory-Suite)
# und `scripts/project/tests/run-tests.sh` (Projekt-Suite). Es gibt genau eine Kopie:
# die Helfer gehören der Factory und kommen ab T2 mit Factory-Updates.
#
# Stellt bereit: die Zähler PASS/FAIL, die Farben, assert_exit/assert_true/assert_contains_286/
# assert_absent, grep_in, pipe_grep_q_lines, flat_286, label_drift_431, mk_feature_repo, mk_start_work_fixture_431,
# run_start_work_431, ls_mode_matches, HAS_YQ/skip_yq, ci_job_block, cp_pipeline_libs, _mk_pipe_repo,
# scaffold_310, commit_310, bare_factory_adr_426,
# lessons_index_guard_44, node20_action_refs_43, missing_statements, fund_rule_section, without_paragraph, assert_guarded,
# tracked_after_add, pipeline_skills und print_summary (Ergebnis-Fußzeile samt Exit-Code).
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

# NO_LOCK_FILE: Pfad, den es nie gibt – Tests des Tabellenmodus setzen ihn als FACTORY_LOCK_FILE, damit ein factory.lock im Repo
# (Konsument) sie nicht in den Lock-Modus zieht. Eine Stelle, falls der Env-Name von ownership-check.sh sich je ändert.
NO_LOCK_FILE=/nicht/vorhanden/factory.lock

# Repo-lokale Git-Variablen neutralisieren (Factory-Issue #6): Läuft eine Suite aus einem Git-Hook (z. B. als
# commands.test im pre-push-Hook eines Worktrees), exportiert Git GIT_DIR/GIT_WORK_TREE/GIT_INDEX_FILE. Sie würden
# in jedes Wegwerf-Repo der Tests durchschlagen und den echten Worktree verändern (Branch, Remote, Dateien).
# Bewusst eine feste Liste statt `git rev-parse --local-env-vars`: GIT_CONFIG_* bleibt erhalten (kein Repo-Bezug).
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_PREFIX GIT_IMPLICIT_WORK_TREE \
      GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES


PASS=0
FAIL=0

# assert_exit <erwarteter-code> <tatsächlicher-code> <beschreibung>
assert_exit() {
  local expected="$1" actual="$2" desc="$3"
  if [[ "$expected" -eq "$actual" ]]; then
    PASS=$((PASS + 1))
    echo -e "  ${GREEN}✓${NC} ${desc}"
  else
    FAIL=$((FAIL + 1))
    echo -e "  ${RED}✗${NC} ${desc} (erwartet exit=${expected}, war ${actual})"
  fi
}

# assert_true <bedingung-exit> <beschreibung>  (0 = erfüllt)
assert_true() {
  local cond="$1" desc="$2"
  if [[ "$cond" -eq 0 ]]; then
    PASS=$((PASS + 1))
    echo -e "  ${GREEN}✓${NC} ${desc}"
  else
    FAIL=$((FAIL + 1))
    echo -e "  ${RED}✗${NC} ${desc}"
  fi
}

# flat_286 <datei> – Datei-Inhalt lesen, Zeilenumbrüche durch Leerzeichen ersetzt.
# Mehrwort-Content-Checks gegen Markdown-Prosa prüfen eine Aussage, keine Kommando-/Aufrufzeile –
# ein harmloser Umbruch mitten im Satz macht einen reinen `grep -qF`-Mehrwort-Anker sonst lautlos
# rot (Präsenz-Guard) bzw. lautlos grün (Abwesenheits-Guard). Lesson factory-workflow.md
# ("grep -qF-Fixed-String-Regressionstest gegen Markdown-Prosa", nothra/tch-gastro-services#240/#249/#286): ab zwei
# Mehrwort-Checks gegen dieselbe Datei lohnt der Helper mehr als Zeilen-für-Zeile-Vorsicht.
# Der Namenssuffix stammt aus dem nothra/tch-gastro-services#286-Block, in dem der Helper entstand; er steht hier oben,
# weil ihn inzwischen mehrere Blöcke nutzen (nothra/tch-gastro-services#236, nothra/tch-gastro-services#286).
# Das zweite `tr` fasst Leerzeichen-Folgen zusammen: der dominante Markdown-Stil dieser Doku
# rückt Folgezeilen um zwei Leerzeichen ein, sonst wäre die Umbruch-Toleranz genau bei
# eingerückten Fortsetzungen wieder wirkungslos. Preis: Phrasen mit MEHREREN aufeinander
# folgenden Leerzeichen sind über diesen Lesepfad nicht ankerbar.
flat_286() { tr '\n' ' ' < "$1" | tr -s ' '; }

# missing_statements <text> <aussage>… – je Aussage, die der Text nicht trägt, eine Zeile; leer = vollständig
missing_statements() {
  local text="$1" statement
  shift
  for statement in "$@"; do
    grep_in "$text" -qF -- "$statement" || printf '%s\n' "$statement"
  done
}

# fund_rule_section <git-workflow.md> – der Abschnitt „Fund-Ablage" bis zur nächsten Überschrift; leer, wenn er fehlt
fund_rule_section() { awk '/^###? / { on = ($0 == "### Fund-Ablage: Factory oder Projekt") } on' "$1"; }

# without_paragraph <datei> <absatz-anfang> – Datei ohne den Absatz, der so beginnt
without_paragraph() { head="$2" awk -v RS= -v ORS='\n\n' 'index($0, ENVIRON["head"]) != 1' "$1"; }

# assert_guarded <beschreibung> <datei> <abschnitts-funktion> <entfern-funktion> <anfang> <aussage>…
# Realstand vollständig; ohne den Teil, der so beginnt, fehlt jede Aussage (keine wird anderswo im Abschnitt zufällig erfüllt)
assert_guarded() {
  local desc="$1" file="$2" section="$3" remove="$4" head="$5" missing mutant
  shift 5
  missing="$(missing_statements "$("$section" "$file")" "$@")"
  assert_true "$([ -z "$missing" ]; echo $?)" "$desc vollständig${missing:+ – fehlt: ${missing//$'\n'/ | }}"
  mutant="$(mktemp)"
  "$remove" "$file" "$head" > "$mutant"
  missing="$(missing_statements "$("$section" "$mutant")" "$@")"
  assert_true "$([ -n "$("$section" "$mutant")" ] && [ "$missing" = "$(printf '%s\n' "$@")" ]; echo $?)" \
    "$desc (Mutation): ohne '$head' wird jede Aussage als fehlend gemeldet"
  rm -f "$mutant"
}

# tracked_after_add <ignore-datei> – Dateiliste eines frischen Repos mit logs/vertraulich-1.md nach `git add -A`, wobei nur
# diese Datei als .gitignore gilt (Factory-Issue #157); geteilt, weil beide Suiten eine andere Ignore-Datei prüfen.
tracked_after_add() {
  local repo
  repo="$(mktemp -d)" || return 1
  git -C "$repo" init -q
  cp "$1" "$repo/.gitignore"
  mkdir "$repo/logs"
  echo detail > "$repo/logs/vertraulich-1.md"
  git -C "$repo" -c core.excludesFile=/dev/null add -A
  git -C "$repo" ls-files
  rm -rf "$repo"
}

# pipeline_skills <run-pipeline.sh> – die per run_skill aufgerufenen Skills, je Zeile einer, ohne Duplikate.
# Jede Aufrufform zählt (`if run_skill "x"`, `… || run_skill "x"`), nicht nur der Zeilenanfang; Kommentarzeilen nicht.
pipeline_skills() {
  grep -vE '^[[:space:]]*#' "$1" 2>/dev/null | grep -oE 'run_skill "[a-z][a-z-]*"' | sed -E 's/^run_skill "(.*)"$/\1/' | sort -u
}

# md_section <datei> <überschrift> – der Abschnitt ab der exakten `## `-Überschrift bis vor die nächste; leer, wenn sie fehlt.
md_section() { heading="$2" awk '/^## / { on = ($0 == ENVIRON["heading"]) } on' "$1"; }

# label_drift_431 <defaults> <config> <git-workflow.md> <PROJECT-CONTEXT.md> → Liste der Abweichungen (leer = ok); braucht yq.
# Generische Labels stehen als Tabellenzeile in git-workflow.md, projekteigene (labels.aspects_extra) als Tabellenzeile in
# PROJECT-CONTEXT.md – und nicht umgekehrt. Hier statt in einer Suite, weil die ausgelieferte Suite den Guard gegen eine
# Fixture-PROJECT-CONTEXT.md fährt und die Projekt-Suite gegen die echte (Factory-Issue #28).
label_drift_431() {
  local eff g l out="" gw pc
  eff="$(yq eval-all '. as $i ireduce ({}; . * $i)' "$1" "$2")"
  gw="$(flat_286 "$3")"; pc="$(flat_286 "$4")"
  for g in $(printf '%s' "$eff" | yq '.labels.kinds[], .labels.aspects[]' -); do
    grep -qF -- "| \`$g\` |" <<< "$gw" || out="$out generisch-fehlt-in-git-workflow:$g"
  done
  for l in $(printf '%s' "$eff" | yq '.labels.aspects_extra[]' -); do
    grep -qF -- "| \`$l\` |" <<< "$pc" || out="$out projekt-fehlt-in-PROJECT-CONTEXT:$l"
    grep -qF -- "| \`$l\` |" <<< "$gw" && out="$out projekt-steht-in-git-workflow:$l"
  done
  printf '%s' "$out"
}

# assert_contains_286 <geflachter-inhalt> <phrase> <beschreibung>
#
# Das `--` vor dem Pattern (seit nothra/tch-gastro-services#334) ist nicht kosmetisch: ohne es liest grep eine Phrase,
# die mit `-` beginnt (`--no-telemetry`, `-v`, …), als OPTION und bricht mit einem
# Usage-Fehler ab – der Test wird rot bzw. der Abwesenheits-Spiegel grün, ohne dass die
# Phrase je gesucht wurde. Genau diese Falle traf nothra/tch-gastro-services#319 dreimal im selben PR und nothra/tch-gastro-services#334 erneut;
# bash-gotchas.md § 20 („Config-/nutzerkontrollierte Werte als Daten behandeln") verlangt das `--`
# ohnehin. Die Kontroll-Assertion dazu steht im nothra/tch-gastro-services#334-Block.
# Verdichtet das wiederkehrende "enthält der geflachte Inhalt die Phrase?" auf einen Aufruf.
# Der Haystack geht per Here-String an grep, nie per Pipe (Factory-Issue #61): siehe grep_in.
assert_contains_286() {
  grep_in "$1" -qF -- "$2"
  assert_true "$?" "$3"
}

# assert_absent <haystack> <phrase> <beschreibung>
# Spiegel zu assert_contains_286: die Phrase darf NICHT vorkommen. Kapselt die Subtilität, dass
# `$?` beim Expandieren der Command Substitution aus dem Elternkontext geerbt wird – ausgeschrieben
# (`assert_true "$([ $? -ne 0 ]; echo $?)"`) ist das korrekt, aber an jeder Aufrufstelle neu zu
# entziffern. Über die Pipe war hier die Race-Folge Falsch-GRÜN (Factory-Issue #61).
assert_absent() {
  grep_in "$1" -qF -- "$2"
  assert_true "$([ $? -ne 0 ]; echo $?)" "$3"
}

# grep_in <haystack> <grep-argumente…> – grep über den Inhalt einer Variable, ohne Pipe.
# `printf '%s' "$x" | grep -q …` ist unter `set -o pipefail` ein Race (Factory-Issue #61, #15): `grep -q` endet beim
# ersten Treffer, printf schreibt weiter, bekommt SIGPIPE, und die Pipeline meldet ≠ 0 trotz Treffer – je nach Timing
# und Haystack-Größe (ab wenigen KB). Der Here-String hat keinen Produzenten-Prozess, der sterben könnte. Er hängt ein
# `\n` an; für grep ist das dieselbe letzte Zeile, ein leerer Haystack bleibt ohne Treffer für jede nicht-leere Phrase.
grep_in() {
  local haystack="$1"
  shift
  grep "$@" <<< "$haystack"
}

# pipe_grep_q_lines <datei>… – Guard (Factory-Issue #61): gibt je Zeile, die eine Pipe in ein vorzeitig endendes grep
# (`-q` allein oder kombiniert, `--quiet`, `--silent`) enthält, `<datei>:<zeile>:<text>` aus; Exit 1 bei Fund.
# Jeder Produzent zählt, nicht nur printf/echo – SIGPIPE trifft jeden, der nach dem Treffer noch schreibt. Erkannt werden
# auch `|&`, Env-Präfixe (`LC_ALL=C grep`), `command grep` und beliebige Wörter vor dem `-q` (`-m1`, `-e x`); das Pipe-Ziel
# endet an `|`, `;`, `&` oder `)`. Kommentarzeilen (erstes Nicht-Leerzeichen `#`) zählen nicht, `||` ist keine Pipe.
# Nicht erkannt: Zeilenfortsetzung (`\` vor dem grep), Aufrufe über Variablen/Funktionen statt `grep`, ein Muster-Wort
# mit `|` vor dem `-q` (`grep -E 'a|b' -q`) und ein Befehlswort vor `grep` (`xargs grep -q`, `sudo grep -q`).
# Fail-closed: fehlt eine Eingabe oder ist keine angegeben, ist das ein Fund (Exit 1), nicht still grün.
# Abhilfe: grep_in, Here-String oder grep auf die Datei.
pipe_grep_q_lines() {
  [ "$#" -gt 0 ] || { echo "pipe_grep_q_lines: keine Eingabedatei"; return 1; }
  local quiet_opt='(-[A-Za-z0-9]*q[A-Za-z0-9]*|--quiet|--silent)'
  local env_prefix='([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*(command[[:space:]]+)?'
  local pipe_into_grep_q="(^|[^|])[|]&?[[:space:]]*${env_prefix}grep([[:space:]]+[^|;&)[:space:]]+)*[[:space:]]+${quiet_opt}([[:space:]]|\$)"
  local hits rc
  hits="$(grep -nHE -- "$pipe_into_grep_q" "$@")"
  rc=$?
  [ "$rc" -le 1 ] || { echo "pipe_grep_q_lines: Eingabe nicht lesbar (grep-Exit $rc): $*"; return 1; }
  [ -n "$hits" ] || return 0
  ! grep_in "$hits" -vE '^[^:]+:[0-9]+:[[:space:]]*#'
}

# mk_feature_repo <verzeichnis> <branch> – leeres git-Repo auf einem Feature-Branch, bereit für
# einen echten pre-push.sh-Lauf. Die lokale Git-Identität wird explizit gesetzt: ohne sie
# scheitert der Commit in einer identitätslosen Umgebung (CI), wo kein globaler Fallback
# existiert (Lesson aus nothra/tch-gastro-services#265). Genutzt von den pre-push-Verhaltenstests in nothra/tch-gastro-services#149 und nothra/tch-gastro-services#319.
mk_feature_repo() {
  git -C "$1" init -q
  git -C "$1" checkout -q -b "$2"
  git -C "$1" -c user.email=t@t.com -c user.name=t commit -q --allow-empty -m init
}

# mk_spec_fixture <repo-root> <task_id> [ak_zahl=3] – legt docs/specs/spec-<id>-fixture.md mit
# <ak_zahl> offenen AK-Checkboxen im Abschnitt "## Akzeptanzkriterien" an. run-pipeline.sh stoppt im
# Preflight ohne Spec mit AK (Factory-ADR-065 §3); jedes Wegwerf-Repo, das die Pipeline startet, braucht
# darum eine. 3 AK = unterste Turn-Stufe (20) und Modell-Tier light. Einziger Ort für den Fixture-Aufbau
# (Lesson testing.md: kein paralleler Scaffold-Zweitaufbau).
mk_spec_fixture() {
  local root="$1" task_id="$2" count="${3:-3}" i=1
  mkdir -p "$root/docs/specs"
  {
    printf '# Spec %s (Fixture)\n\n## Akzeptanzkriterien\n\n' "$task_id"
    while [ "$i" -le "$count" ]; do
      printf -- '- [ ] AK%s\n' "$i"
      i=$((i + 1))
    done
    printf '\n## Fehlerszenarien\n\n- [ ] F1: nicht als AK zaehlen\n'
  } > "$root/docs/specs/spec-${task_id}-fixture.md"
}

# mk_start_work_fixture_431 <tmp-dir> <factory.config.yml-Inhalt> – Wegwerf-Repo mit Defaults + Config + .env.local und
# gh-Stub (<tmp>/bin/gh); gibt den Repo-Pfad aus. Setzt FACTORY_ROOT des Aufrufers voraus. Geteilt zwischen der Suite (#55 Gruppe F)
# und der Konsumenten-Teilmenge (#431 Gruppe H, Install-Schritt und Hinweis; Factory-ADR-068 E-B2).
mk_start_work_fixture_431() {
  local tmp="$1" repo="$1/repo"
  mkdir -p "$tmp/bin" "$repo"
  printf '#!/bin/sh\ncase "$1 $2" in "issue create") echo "https://github.com/acme/demo/issues/901";; *) exit 0;; esac\n' > "$tmp/bin/gh"
  chmod +x "$tmp/bin/gh"
  git -C "$repo" init -q -b main; git -C "$repo" config user.email t@t; git -C "$repo" config user.name t
  cp "$FACTORY_ROOT/factory.defaults.yml" "$repo/"
  printf '%s\n' "$2" > "$repo/factory.config.yml"
  printf 'X=1\n' > "$repo/.env.local"
  git -C "$repo" add factory.defaults.yml factory.config.yml; git -C "$repo" commit -q -m init
  printf '%s' "$repo"
}
# run_start_work_431 <tmp-dir> <repo> <worktree-unterordner> <task-id> <beschreibung> – stdout+stderr; Exit-Code des Skripts.
# Setzt SW (Pfad zu scripts/start-work.sh) des Aufrufers voraus.
run_start_work_431() {
  ( cd "$2" && PATH="$1/bin:$PATH" FACTORY_DIR="$2" FACTORY_REPO=acme/demo \
      FACTORY_WORKTREE_BASE="$1/$3" bash "$SW" "$4" "$5" 2>&1 )
}

# ls_mode_matches <datei> <modus-präfix, z. B. '-rw-------'>
# Modus-Vergleich über `ls -l` (die `stat`-Flags sind zwischen BSD und GNU unvereinbar).
# Präfix-Match, weil macOS bei ACLs/xattrs ein '+'/'@' an die Modus-Spalte anhängt.
ls_mode_matches() {
  case "$(ls -l "$1" 2>/dev/null)" in "$2"*) return 0 ;; *) return 1 ;; esac
}

# yq ist Prerequisite für run-pipeline.sh (ADR-009 A: verbindlich, kein Fallback) –
# ABER die Test-Suite bleibt yq-frei lauffähig: Struktur-Checks (grep) laufen immer,
# yq-abhängige Resolution-/Config-Wert-Checks (und Tests, die run-pipeline.sh starten)
# nur, wenn yq vorhanden ist. Sonst lautes Skip statt rot – so läuft die Suite auch in
# Test-Images adoptierter Projekte ohne yq grün; die echte Resolution wird dort getestet,
# wo yq da ist (Template-CI, Runtime-Image, Devs mit yq).
command -v yq >/dev/null 2>&1 && HAS_YQ=1 || HAS_YQ=0
skip_yq() { echo "  • ${1} – übersprungen (yq fehlt, ADR-009)"; }

# ci_job_block <job-name> <workflow-datei> – gibt den Block genau EINES Workflow-Jobs aus.
# Nötig, weil eine Prüfung über das ganze File an einem Fremd-Job vorbeirutschen kann (ein
# anderer Job nutzt pnpm/yq durchaus). Bricht sowohl am nächsten Job-Key als auch am nächsten
# Job-Trennkommentar ("  # ─── …") ab – reine Key-Erkennung würde den führenden Kommentarkopf
# des Folge-Jobs (kein "wort:"-Muster) fälschlich mit einschließen (Lesson nothra/tch-gastro-services#255).
ci_job_block() {
  awk -v j="$1" '$0 ~ "^  " j ":" {f=1; next} /^  ([A-Za-z0-9_-]+:|# ───)/{if (f) exit} f' "$2"
}

# cp_pipeline_libs <repo-root> – legt ALLE von run-pipeline.sh gesourcten scripts/lib/-Dateien
# in eine Temp-Repo-Kopie. Einziger Ort, an dem eine neu gesourcte Lib nachzutragen ist: fehlt
# sie, bricht run-pipeline.sh unter `set -euo pipefail` schon am `source` ab und der Test wird
# rot aus dem falschen Grund (bash-gotchas.md §5; Vorfälle nothra/tch-gastro-services#91, nothra/tch-gastro-services#197). Vor nothra/tch-gastro-services#334 stand dieselbe
# cp-Gruppe achtmal kopiert in der Suite – jede Kopie eine Stelle, die man beim nächsten Seam
# vergessen kann.
cp_pipeline_libs() {
  mkdir -p "$1/scripts/lib"
  cp "$SCRIPTS_DIR/lib/report-verdict.sh" \
     "$SCRIPTS_DIR/lib/tier-select.sh" \
     "$SCRIPTS_DIR/lib/verify-final-state.sh" \
     "$SCRIPTS_DIR/lib/telemetry-harvest.sh" \
     "$SCRIPTS_DIR/lib/gate-config.sh" \
     "$1/scripts/lib/"
}

# _mk_pipe_repo <dir> – minimale Repo-Kopie, in der run-pipeline.sh startet; kanonische Liste der dafür nötigen Dateien.
# Setzt PIPELINE, SCRIPTS_DIR, CHECKS_DIR und DEFAULTS (factory.defaults.yml) des Aufrufers voraus.
_mk_pipe_repo() {
  mkdir -p "$1/scripts/checks" "$1/scripts/lib" "$1/tasks" "$1/docs/factory" "$1/docs/specs"
  cp "$PIPELINE" "$1/scripts/"
  cp "$SCRIPTS_DIR/metrics.sh" "$1/scripts/"  # run-pipeline ruft metrics.sh im EXIT-Trap (ADR-045)
  cp "$CHECKS_DIR/config-validation-check.sh" "$1/scripts/checks/"
  cp_pipeline_libs "$1"
  cp "$DEFAULTS" "$1/"
  echo "# ctx" > "$1/docs/factory/PROJECT-CONTEXT.md"
}

# scaffold_310 <dir> <task_id> – Wegwerf-Repo mit der ECHTEN run-pipeline.sh, Skill-Mocks und
# no-op-`sleep` (der Retry-Backoff aus run_skill würde die Suite sonst 30 s pro Fehl-Lauf
# blockieren). Die Skill-Dateien tragen einen SKILL-<name>-Marker: daran erkennt der
# `claude`-Stub im Prompt, welches Skill gerade läuft ('SKILL-review' ist kein Teilstring von
# 'SKILL-security-review'). Der Aufrufer legt danach Report-Dateien + Stub an und committet.
#
# Die Repo-Kopie selbst kommt aus `_mk_pipe_repo`; hier wird nur die Differenz ergänzt (Interrupt-Pfad, Skill-Mocks,
# Task-Datei, sleep-Stub). Kein paralleler Zweitaufbau derselben Struktur (Lesson testing.md,
# nothra/tch-gastro-services#240/#267).
scaffold_310() {
  local dir="$1" task_id="$2" s
  _mk_pipe_repo "$dir"
  mkdir -p "$dir/.claude/commands" "$dir/bin"
  cp "$CHECKS_DIR/interrupt-check.sh" "$dir/scripts/checks/"
  cp "$SCRIPTS_DIR/raise-interrupt.sh" "$dir/scripts/"
  for s in implement review test refactor security-review codify; do
    printf '# SKILL-%s mock\n' "$s" > "$dir/.claude/commands/$s.md"
  done
  printf '# Task %s: report-guard\n' "$task_id" > "$dir/tasks/task-${task_id}-guard.md"
  mk_spec_fixture "$dir" "$task_id"
  printf '#!/bin/sh\nexit 0\n' > "$dir/bin/sleep"; chmod +x "$dir/bin/sleep"
  # gh immer fehlschlagen lassen (nothra/tch-gastro-services#314-Nitpick, Review-Runde-1-Finding): der Aufrufer setzt
  # "$dir/bin" vor den Rest von PATH, damit reicht ein Stub, um den ambienten System-`gh`
  # zu überschatten. Ohne ihn hinge der EXIT-Trap-Aufruf von `metrics.sh --quiet --publish`
  # (ADR-045) an der lokalen gh-Installation/-Authentifizierung – heute folgenlos, weil der
  # Bare-Remote dieser Wegwerf-Repos keinen bekannten GitHub-Host hat (gh scheitert sofort),
  # aber eine unausgesprochene Umgebungsannahme statt einer deterministischen Fixture.
  printf '#!/bin/sh\nexit 1\n' > "$dir/bin/gh"; chmod +x "$dir/bin/gh"
}

# commit_310 <dir> – Wegwerf-Repo committen (preflight_checks verlangt einen sauberen Baum).
# Explizite git-Identität: ohne sie schlägt der Commit in einer identitätslosen Umgebung
# fehl (Lesson testing.md, nothra/tch-gastro-services#265).
commit_310() {
  git -C "$1" init -q
  git -C "$1" -c user.email=t@t -c user.name=t add . >/dev/null 2>&1
  git -C "$1" -c user.email=t@t -c user.name=t commit -q -m init
}

# bare_factory_adr_426 <datei> <nummernliste> – Treffer `ADR-NNN` ohne Präfix (Spec nothra/tch-gastro-services#426 AK-B5); geteilt zwischen
# der ausgelieferten Suite (Kontrollen) und der Projekt-Suite (Prüfung der Projekt-Dateien).
bare_factory_adr_426() { # $1 = Datei, $2 = Nummernliste (Leerzeichen) → Treffer `ADR-NNN` ohne Präfix
  local alt; alt="$(printf '%s' "$2" | tr ' ' '|')"
  grep -noE "(^|[^A-Za-z-])ADR-($alt)([^0-9]|$)" "$1"
}

# lessons_index_guard_44 <factory_md> <index_md> <lessons_dir> <customization_txt> – Guard „Lessons-Index ausgeliefert" (Factory-Issue #44);
# geteilt zwischen der ausgelieferten Suite und factory-lock-44-tests.sh, konsumenten-neutral (liest nur Dateien der Seite `factory`
# und die Anpassungsstellen-Liste). Gibt je Verstoß eine Zeile aus, Exit 1 bei Fund:
#   UNLESBAR:<pfad> | keine-lessons:<dir> | fehlt-uebersicht:<datei> | fehlt-gruppe:<datei> | toter-link:<datei> | anpassungsstelle:<pfad>
#   | fehlt-index-link | importiert-index
lessons_index_guard_44() {
  local fmd="$1" idx="$2" dir="$3" cust="$4" lesson name hdr tgt shipped_path bad=0 found=0 src
  for src in "$fmd" "$idx" "$cust"; do
    [ -r "$src" ] || { echo "UNLESBAR:$src"; bad=1; }
  done
  [ -d "$dir" ] || { echo "UNLESBAR:$dir"; bad=1; }
  [ "$bad" -eq 0 ] || return 1
  for lesson in "$dir"/*.md; do
    [ -f "$lesson" ] || continue   # ohne nullglob bleibt das Glob-Literal stehen
    name="$(basename "$lesson")"; [ "$name" = INDEX.md ] && continue
    found=1
    grep_in "$(grep -F -- "](lessons/$name)" "$fmd")" -qF -- '**Laden bei:**' || { echo "fehlt-uebersicht:$name"; bad=1; }
    hdr="$(grep -F -- "**[\`lessons/$name\`](" "$idx" | head -1)"
    if [ -z "$hdr" ]; then
      echo "fehlt-gruppe:$name"; bad=1
    else
      tgt="$(printf '%s' "$hdr" | sed -E 's/^\*\*\[`[^`]*`\]\(([^)]*)\).*/\1/')"
      # Das Ziel muss die eigene Lesson-Datei sein – ein Link auf eine andere, existierende Datei ist ebenso tot.
      { [ "$tgt" = "$name" ] && [ -f "$dir/$tgt" ]; } || { echo "toter-link:$name"; bad=1; }
    fi
  done
  [ "$found" -eq 1 ] || { echo "keine-lessons:$dir"; bad=1; }
  for shipped_path in docs/factory/FACTORY.md docs/factory/lessons/INDEX.md; do
    grep -qxF -- "$shipped_path" "$cust" && { echo "anpassungsstelle:$shipped_path"; bad=1; }
  done
  grep -qF -- '](lessons/INDEX.md)' "$fmd" || { echo "fehlt-index-link"; bad=1; }
  grep -qF -- '@docs/factory/lessons/INDEX.md' "$fmd" && { echo "importiert-index"; bad=1; }
  [ "$bad" -eq 0 ]
}

# node20_action_refs_43 <workflow>… – Guard (Factory-Issue #43): gibt je `uses:` einer der drei JavaScript-Actions
# (`actions/checkout`, `actions/upload-artifact`, `actions/download-artifact`) mit Major < 5 – das sind die Majors mit
# Laufzeit `node20` – eine Zeile `<datei>:<zeile>:<text>` aus; Exit 1 bei Fund. Verglichen wird der Major als Zahl, nicht
# der Text `@v7`: eine spätere Hebung (`@v8`, `@v10`) bleibt grün. Ein Verweis per SHA oder Branch ist kein Major und zählt
# nicht (SHA-Pinning ist ein eigenes Thema). Fail-closed: fehlt eine Eingabe, ist sie keine lesbare Datei, ist keine
# angegeben oder scheitert awk, ist das ein Fund. Bewusst nicht erkannt: Großschreibung (`Actions/Checkout@v4`), ein
# zweites `uses:` in derselben Zeile (Flow-Stil) und weitere node20-Actions (`setup-node`, `cache` …) – geprüft werden
# genau die drei Actions, die die Workflows der Factory nutzen.
node20_action_refs_43() {
  local f hits found=0
  [ "$#" -gt 0 ] || { echo "keine-eingabe"; return 1; }
  for f in "$@"; do
    [ -f "$f" ] && [ -r "$f" ] || { echo "UNLESBAR:$f"; found=1; continue; }
    hits="$(awk -v f="$f" -v first_node24_major=5 '
      match($0, /uses:[[:space:]]*["\047]?actions\/(checkout|upload-artifact|download-artifact)@v[0-9]+/) {
        ref = substr($0, RSTART, RLENGTH); sub(/.*@v/, "", ref)
        if (ref + 0 < first_node24_major) print f ":" NR ":" $0
      }' "$f")" || { echo "awk-fehler:$f"; found=1; continue; }
    [ -z "$hits" ] || { printf '%s\n' "$hits"; found=1; }
  done
  [ "$found" -eq 0 ]
}

# print_summary – Ergebnis-Fußzeile; der Rückgabewert (0 nur ohne Rot) ist der Exit-Code der Suite.
print_summary() {
  echo ""
  echo -e "Ergebnis: ${GREEN}${PASS} grün${NC}, ${RED}${FAIL} rot${NC}"
  [[ "$FAIL" -eq 0 ]]
}
