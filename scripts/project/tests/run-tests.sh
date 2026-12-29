#!/usr/bin/env bash
# run-tests.sh (Projekt-Suite) – Prüfungen, die den Zustand des Factory-Repos selbst voraussetzen
#
# Verwendung: bash scripts/project/tests/run-tests.sh
# Exit-Code 0 = alle Tests grün, 1 = mindestens ein Test rot.
#
# Diese Suite gehört dem Repo (Seite `project` in docs/factory/OWNERSHIP.md) und wird nicht ausgeliefert. Die
# ausgelieferte Suite `scripts/checks/tests/run-tests.sh` ist konsumenten-neutral (Factory-ADR-064 D6); alles, was
# `ci.yml`, `release.yml`, `OWNERSHIP.md` oder den Release-Stand dieses Repos liest, läuft nur hier.
# Aufruf im Repo: lokal über scripts/project/checks/pre-push.d/, in CI über einen Job in ci.yml.

set -uo pipefail

PROJECT_TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FACTORY_ROOT="$(cd "$PROJECT_TESTS_DIR/../../.." && pwd)"
CHECKS_DIR="$FACTORY_ROOT/scripts/checks"

# Geteilte Helfer (Zähler, assert_*, print_summary) – relativ zum Skript gesourct, nicht zu FACTORY_DIR (nothra/tch-gastro-services#431)
source "$CHECKS_DIR/tests/lib/assert-helpers.sh" || {
  echo "run-tests: geteilte Helfer-Lib nicht ladbar: $CHECKS_DIR/tests/lib/assert-helpers.sh (fail-closed, Factory-Issue #22 F-22.5)" >&2
  exit 2
}

SCRIPTS_DIR="$(cd "$CHECKS_DIR/.." && pwd)"
IMPORT_CHECK="$CHECKS_DIR/import-context-limit-check.sh"
IC_LIMIT_319="$(sed -n 's/^MAX_IMPORT_LINES=\([0-9]*\).*/\1/p' "$IMPORT_CHECK" | head -1)"
OWN_CHECK_426="$CHECKS_DIR/ownership-check.sh"
FACTORY_MD_431="$FACTORY_ROOT/docs/factory/FACTORY.md"
CLAUDE_MD_431="$FACTORY_ROOT/CLAUDE.md"
FCI_431="$FACTORY_ROOT/.github/workflows/factory-ci.yml"
PCI_431="$FACTORY_ROOT/.github/workflows/ci.yml"
own_side_426() { local l; l="$(OWNERSHIP_FILE="$FACTORY_ROOT/docs/factory/OWNERSHIP.md" FACTORY_LOCK_FILE="$NO_LOCK_FILE" bash "$OWN_CHECK_426" --list "$1" 2>/dev/null)"; grep -qxF -- "$2" <<< "$l"; }
jobs_of_431() { awk '/^jobs:/{j=1;next} j && /^  [A-Za-z0-9_-]+:[[:space:]]*$/{sub(/^  /,"");sub(/:.*/,"");print}' "$1" | sort | tr '\n' ' '; }
# Nummern der Factory-ADRs: die Verzeichnisliste selbst (die ausgelieferte Suite belegt sie in AK-B1 gegen eine feste Liste)
FACTORY_ADR_NUMS_426="$(for f in "$FACTORY_ROOT"/docs/factory/adr/[0-9][0-9][0-9]-*.md; do [ -e "$f" ] && basename "$f" | cut -c1-3; done | sort -u | tr '\n' ' ' | sed 's/ $//')"

# ─── Factory-Issue #22 · Anpassungsstellen-Liste gegen OWNERSHIP.md und PROJECT-CONTEXT.md (AK2.15b-2, AK2.15d-0) ───
# Die Liste (scripts/checks/customization-points.txt, Seite `factory`) ist eine TEILMENGE der `project`-Zeilen der
# Tabelle (ADR-064 D4): `tasks/**`, `docs/specs/**` sind `project`, aber keine Anpassungsstellen. Der Guard prüft darum
# beide Richtungen einzeln: (1) jeder Eintrag steht laut Tabelle auf Seite `project`, (2) jede in PROJECT-CONTEXT.md
# unter „Eigene Anpassungsstellen" genannte Datei steht in der Liste.
echo "Anpassungsstellen-Liste (Drift-Guard):"

# points_drift_22 <liste> <tabelle> <kontext> → gibt je Verstoß eine Zeile `✗ <pfad>: …` aus, Exit 1 bei Verstoß,
# Exit 2 bei nicht lesbarer Quelle (fail-closed, nie „kein Verstoß" aus einer fehlenden Datei).
points_drift_22() {
  local points="$1" table="$2" context="$3" f wrong=0 work entry named
  for f in "$points" "$table" "$context"; do
    [ -r "$f" ] || { echo "✗ Quelle nicht lesbar: $f"; return 2; }
  done
  work="$(mktemp -d)"
  grep -vE '^[[:space:]]*(#|$)' "$points" > "$work/entries.txt"
  [ -s "$work/entries.txt" ] || { echo "✗ Liste ohne Einträge: $points"; rm -rf "$work"; return 2; }
  # Richtung 1: Seite `project` laut Tabelle (Tabellenmodus erzwingen: kein Lock)
  FACTORY_LOCK_FILE="$NO_LOCK_FILE" OWNERSHIP_FILE="$table" OWNERSHIP_FILE_LIST="$work/entries.txt" \
    bash "$CHECKS_DIR/ownership-check.sh" --list project > "$work/project-side.txt" 2>/dev/null || true
  while IFS= read -r entry; do
    grep -qxF -- "$entry" "$work/project-side.txt" || { echo "✗ $entry: Anpassungsstelle steht in OWNERSHIP.md nicht auf Seite project"; wrong=1; }
  done < "$work/entries.txt"
  # Richtung 2: jede in PROJECT-CONTEXT.md genannte Anpassungsstelle (Backtick-Pfade des Aufzählungspunkts) steht in der Liste
  named="$(awk '/^- \*\*Eigene Anpassungsstellen\*\*/ {on = 1; print; next} on && /^- \*\*/ {exit} on {print}' "$context" \
    | grep -o '`[^`]*`' | tr -d '`' | grep -vx 'project' || true)"
  [ -n "$named" ] || { echo "✗ keine Anpassungsstellen in $context gefunden"; rm -rf "$work"; return 2; }
  while IFS= read -r entry; do
    grep -qxF -- "$entry" "$work/entries.txt" || { echo "✗ $entry: in PROJECT-CONTEXT.md genannt, fehlt in customization-points.txt"; wrong=1; }
  done <<< "$named"
  rm -rf "$work"
  return "$wrong"
}

POINTS_22="$CHECKS_DIR/customization-points.txt"
TABLE_22="$FACTORY_ROOT/docs/factory/OWNERSHIP.md"
CONTEXT_22="$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md"

# AK2.15b-2: gegen die ECHTEN Dateien (kein Fixture)
out_22="$(points_drift_22 "$POINTS_22" "$TABLE_22" "$CONTEXT_22")"
assert_exit 0 $? "#22 AK2.15b-2: Liste, OWNERSHIP.md und PROJECT-CONTEXT.md sind in beiden Richtungen deckungsgleich"
[ -z "$out_22" ] || echo "$out_22" | head -10 | sed 's/^/      /'

# AK2.15b-2: Mindestinhalt der Liste (Stand PROJECT-CONTEXT „Eigene Anpassungsstellen")
for p_22 in CLAUDE.md factory.config.yml docs/factory/PROJECT-CONTEXT.md README.md CHANGELOG.md \
    .claude/settings.project.json .gitignore.project .github/workflows/ci.yml .github/workflows/release.yml; do
  grep -qxF -- "$p_22" "$POINTS_22"
  assert_exit 0 $? "#22 AK2.15b-2: $p_22 steht in der Anpassungsstellen-Liste"
done
# Kontrolle: die Liste ist eine Teilmenge – project-Zeilen wie tasks/** sind KEINE Anpassungsstellen
assert_true "$(! grep -qE '^(tasks|docs/specs)/' "$POINTS_22"; echo $?)" \
  "#22 AK2.15b-2 (Kontrolle): tasks/** und docs/specs/** stehen nicht in der Liste (Teilmenge, nicht Gesamtheit)"

# Richtung 1 gebrochen: Eintrag in der Tabelle auf `factory` gesetzt → Guard nennt genau diesen Pfad
dir_22="$(mktemp -d)"
sed 's#^| project | `README.md` |#| factory | `README.md` |#' "$TABLE_22" > "$dir_22/OWNERSHIP.md"
assert_true "$(! cmp -s "$TABLE_22" "$dir_22/OWNERSHIP.md"; echo $?)" "#22 AK2.15b-2 (Kontrolle): die Mutation der Tabelle hat gewirkt"
out_22="$(points_drift_22 "$POINTS_22" "$dir_22/OWNERSHIP.md" "$CONTEXT_22")"
assert_exit 1 $? "#22 AK2.15b-2: Eintrag der Liste auf factory gesetzt → Guard rot"
assert_contains_286 "$out_22" 'README.md: Anpassungsstelle steht in OWNERSHIP.md nicht auf Seite project' \
  "#22 AK2.15b-2: Richtung 1 nennt den betroffenen Pfad"
assert_absent "$out_22" 'fehlt in customization-points.txt' "#22 AK2.15b-2: Richtung 1 löst nicht das Signal von Richtung 2 aus"

# Richtung 2 gebrochen: Anpassungsstelle aus der Liste gestrichen → Guard nennt genau diesen Pfad
grep -vxF 'CHANGELOG.md' "$POINTS_22" > "$dir_22/points.txt"
out_22="$(points_drift_22 "$dir_22/points.txt" "$TABLE_22" "$CONTEXT_22")"
assert_exit 1 $? "#22 AK2.15b-2: Anpassungsstelle aus der Liste gestrichen → Guard rot"
assert_contains_286 "$out_22" 'CHANGELOG.md: in PROJECT-CONTEXT.md genannt, fehlt in customization-points.txt' \
  "#22 AK2.15b-2: Richtung 2 nennt den betroffenen Pfad"
assert_absent "$out_22" 'nicht auf Seite project' "#22 AK2.15b-2: Richtung 2 löst nicht das Signal von Richtung 1 aus"

# Fail-closed: fehlende Quelle → Exit 2, nicht „kein Verstoß"
points_drift_22 "$dir_22/fehlt.txt" "$TABLE_22" "$CONTEXT_22" > /dev/null
assert_exit 2 $? "#22 AK2.15b-2: fehlende Liste → Exit 2"
points_drift_22 "$POINTS_22" "$dir_22/fehlt.md" "$CONTEXT_22" > /dev/null
assert_exit 2 $? "#22 AK2.15b-2: fehlende Tabelle → Exit 2"
points_drift_22 "$POINTS_22" "$TABLE_22" "$dir_22/fehlt.md" > /dev/null
assert_exit 2 $? "#22 AK2.15b-2: fehlender Projekt-Kontext → Exit 2"
rm -rf "$dir_22"

# AK2.15d-0: OWNERSHIP.md gehört dem Repo – nicht Teil des Release-Manifests (Seite `factory`)
own_side_426 project docs/factory/OWNERSHIP.md
assert_exit 0 $? "#22 AK2.15d-0: docs/factory/OWNERSHIP.md steht auf Seite project"
own_side_426 factory docs/factory/OWNERSHIP.md
assert_exit 1 $? "#22 AK2.15d-0: docs/factory/OWNERSHIP.md steht nicht auf Seite factory (nicht im Release-Manifest)"
# Security-Review (Task 22): Im Factory-Repo gilt die Tabelle. Ein committetes `factory.lock` würde ownership-check.sh dort still in den
# Lock-Modus schalten und die Vollständigkeitsprüfung der Tabelle abschalten – darum darf es im Factory-Repo keins geben.
# (Gehört in die Projekt-Suite: ein Konsument HAT einen Lock; die ausgelieferte Suite bleibt neutral.)
repo_without_lock_22() { [ ! -e "$1/factory.lock" ] && [ ! -L "$1/factory.lock" ]; }
repo_without_lock_22 "$FACTORY_ROOT"
assert_exit 0 $? "#22 Security: das Factory-Repo trägt kein factory.lock (sonst wäre die Tabellenprüfung abgeschaltet)"
dir_22="$(mktemp -d)"; : > "$dir_22/factory.lock"
repo_without_lock_22 "$dir_22"
assert_exit 1 $? "#22 Security (Kontrolle): ein factory.lock im Verzeichnis wird vom Guard erkannt"
rm -rf "$dir_22"

# AK2.16b-3: der Projekt-Test-Ordner trägt keine factory-Zeile
own_side_426 factory scripts/project/tests/run-tests.sh
assert_exit 1 $? "#22 AK2.16b-3: scripts/project/tests/run-tests.sh steht nicht auf Seite factory"
own_side_426 project scripts/project/tests/run-tests.sh
assert_exit 0 $? "#22 AK2.16b-3: scripts/project/tests/run-tests.sh steht auf Seite project"

# ─── Aus der ausgelieferten Suite verschoben (Factory-ADR-064 D6): Prüfungen, die dieses Repo voraussetzen ───
# ── verschoben aus der ausgelieferten Suite: CI-Lint-Job führt commands.lint aus (ci.yml + factory.config.yml dieses Repos) ──
# CI-Lint des Factory-Repos: der Job `lint` in ci.yml führt exakt commands.lint aus factory.config.yml aus
# (eine Quelle – ändert eine Seite ihren Wortlaut allein, schlägt dieser Guard an).
if [ "$HAS_YQ" = 1 ]; then
  ci_lint_cmd="$(yq '.commands.lint' "$FACTORY_ROOT/factory.config.yml")"
  { [ -n "$ci_lint_cmd" ] && grep -qF -- "run: $ci_lint_cmd" "$PCI_431"; }
  assert_true "$?" "CI-Lint-Job führt commands.lint aus factory.config.yml aus (eine Quelle)"
else
  skip_yq "CI-Lint-Job führt commands.lint aus factory.config.yml aus"
fi

# ── verschoben aus der ausgelieferten Suite: Phase 1b: realer Override dieses Repos löst implement auf den Default auf (#348) ──
if [ "$HAS_YQ" = 1 ]; then
  DEFAULTS="$FACTORY_ROOT/factory.defaults.yml"; PIPELINE="$FACTORY_ROOT/scripts/run-pipeline.sh"
  TMP_CFG="$(mktemp -d)"; mkdir -p "$TMP_CFG/scripts/checks" "$TMP_CFG/scripts/lib" "$TMP_CFG/tasks" "$TMP_CFG/docs/factory"
  cp "$PIPELINE" "$TMP_CFG/scripts/"; cp "$CHECKS_DIR/config-validation-check.sh" "$TMP_CFG/scripts/checks/"; cp "$DEFAULTS" "$TMP_CFG/"
  cp_pipeline_libs "$TMP_CFG"
  echo "# ctx" > "$TMP_CFG/docs/factory/PROJECT-CONTEXT.md"; echo "# Task 1: x" > "$TMP_CFG/tasks/task-1-x.md"
  # 18 AK (Größe Task 47) → oberste Turn-Stufe der Defaults (#49, Factory-ADR-065).
  mk_spec_fixture "$TMP_CFG" 1 18
  git -C "$TMP_CFG" init -q; git -C "$TMP_CFG" add .
  git -C "$TMP_CFG" -c user.email="t@t.com" -c user.name="t" commit -q -m init
  # Der REALE Team-Override des Factory-Repos setzt keine skills.*-Knöpfe: die effektive Config löst
  # /implement end-to-end auf den Default aus factory.defaults.yml auf (kein stiller Fallback, kein
  # fremder Wert aus einem adoptierenden Projekt).
  cp "$FACTORY_ROOT/factory.config.yml" "$TMP_CFG/factory.config.yml"
  git -C "$TMP_CFG" add .; git -C "$TMP_CFG" -c user.email="t@t.com" -c user.name="t" commit -q -m real-override
  real_out=$(bash "$TMP_CFG/scripts/run-pipeline.sh" 1 --dry-run 2>&1 || true)
  def_turns_348="$(yq '.skills.implement.max_turns_by_size.high.max_turns' "$DEFAULTS")"
  grep_in "$real_out" -qE "Starte: /implement 1 \(model: [^,]+, max ${def_turns_348} turns\)"
  assert_true "$?" "#348/#49 AK19: realer Repo-Override löst implement (18 AK) end-to-end auf die Default-Staffelung (max ${def_turns_348} turns) auf"
  assert_true "$([ "$(yq 'has("skills")' "$FACTORY_ROOT/factory.config.yml")" = "false" ]; echo $?)" \
    "#348/#49 AK19: factory.config.yml dieses Repos setzt keine skills.*-Werte (Dogfooding-Garantie)"
  rm -rf "$TMP_CFG"
else
  skip_yq "#348 realer Repo-Override"
fi

# ── verschoben aus der ausgelieferten Suite: #197 AK12: factory.config.yml dieses Repos führt kein statisches implement.tier ──
if [ "$HAS_YQ" = 1 ]; then
  # AK12: der provisorische implement-Tier-Override ist aufgelöst (kein .skills.implement.tier mehr).
  if [ -f "$FACTORY_ROOT/factory.config.yml" ]; then
    [ "$(yq '.skills.implement | has("tier")' "$FACTORY_ROOT/factory.config.yml")" = "false" ]
    assert_true "$?" "#197 AK12: factory.config.yml führt kein statisches implement.tier mehr (Override aufgelöst)"
  fi
else
  skip_yq "#197 AK12"
fi

# ── verschoben aus der ausgelieferten Suite: #264: Index-Zeilen, seit #44 in lessons/INDEX.md ──
IDX264="$FACTORY_ROOT/docs/factory/lessons/INDEX.md"
assert_true "$(! grep -qF 'Härtung ausgelagert: nothra/tch-gastro-services#264' "$IDX264"; echo $?)" \
  "#264: Index-Zeile in lessons/INDEX.md nennt die Härtung nicht mehr als ausgelagert"
grep -qF 'Härtung umgesetzt in nothra/tch-gastro-services#264' "$IDX264"
assert_true "$?" "#264: Index-Zeile in lessons/INDEX.md nennt den Erledigt-Stand"

# ── verschoben aus der ausgelieferten Suite: #262: CONTRIBUTING.md nennt die Hook-Installation (Einstieg für Menschen in diesem Repo) ──
# Die Schleife der ausgelieferten Suite prüft FACTORY.md, git-workflow.md und OPERATING.md; CONTRIBUTING.md gehört dem Projekt.
CONTRIBUTING_MD="$FACTORY_ROOT/CONTRIBUTING.md"
doc_file="$CONTRIBUTING_MD"
[ -r "$doc_file" ]
assert_true "$?" "#262: $(basename "$doc_file") ist lesbar (Vorbedingung der Doku-Checks)"
grep -qF 'scripts/install-hooks.sh' "$doc_file"
assert_true "$?" "#262: $(basename "$doc_file") nennt scripts/install-hooks.sh als Installationsweg"
grep -qF '`commit-msg`-Hook' "$doc_file"
assert_true "$?" "#262: $(basename "$doc_file") nennt den commit-msg-Hook als Hook"

# ── verschoben aus der ausgelieferten Suite: #262: README.md nennt die Hook-Installation (Setup-Anleitung dieses Repos) ──
# Setup-Anleitung für einen frischen Clone: die Hook-Installation gehört in den Ablauf, sonst
# folgt ihr jemand vollständig und hat danach keinen einzigen lokalen Hook.
README_MD="$FACTORY_ROOT/README.md"
[ -r "$README_MD" ]
assert_true "$?" "#262: README.md ist lesbar (Vorbedingung des Setup-Checks)"
grep -qF 'bash scripts/install-hooks.sh' "$README_MD"
assert_true "$?" "#262: README.md nennt 'bash scripts/install-hooks.sh' im lokalen Setup"

# ── verschoben aus der ausgelieferten Suite: #319 AC4: PROJECT-CONTEXT.md ist Teil des gedeckelten @import-Sets (CLAUDE.md dieses Repos) ──
# AC4 – „Index-Wachstum mitentschieden" hängt allein daran, dass PROJECT-CONTEXT.md (das
# Projekt-Gedächtnis samt Index der Projekt-Lessons; der Factory-Index steht seit #44 in lessons/INDEX.md) Teil der gedeckelten
# Summe IST. Verschwände die @import-Zeile, liefe der Index wieder unbegrenzt – und alle
# übrigen Deckel-Tests blieben grün, weil sie nur die Guidelines betrachten.
grep -qE '^@docs/factory/PROJECT-CONTEXT\.md$' "$FACTORY_ROOT/CLAUDE.md"
assert_true "$?" "#319 AC4: PROJECT-CONTEXT.md ist Teil des gedeckelten @import-Sets"
# Mutationsbeleg mit demselben Assert-Ausdruck: ohne die Zeile wird der Guard rot.
IC_AC4_MUT_319="$(mktemp)"
grep -vE '^@docs/factory/PROJECT-CONTEXT\.md$' "$FACTORY_ROOT/CLAUDE.md" > "$IC_AC4_MUT_319"
grep -qE '^@docs/factory/PROJECT-CONTEXT\.md$' "$IC_AC4_MUT_319"
assert_true "$([ $? -ne 0 ]; echo $?)" "#319 AC4 (Mutation): ohne die Import-Zeile wird derselbe Guard rot"
rm -f "$IC_AC4_MUT_319"

# ── verschoben aus der ausgelieferten Suite: #319 AC8: kein toter relativer Link in den Dateien dieses Tasks (inkl. CLAUDE.md, CONTRIBUTING.md, PROJECT-CONTEXT.md) ──
ic_dead_links_319() {  # $1 = Markdown-Datei → gibt "datei → ziel" je totem relativen Link aus
  local f="$1" d ziel
  d="$(dirname "$f")"
  grep -oE '\]\([^)#][^)]*\)' "$f" 2>/dev/null | sed 's/^](//; s/)$//; s/#.*//' | while read -r ziel; do
    case "$ziel" in http*|"") continue ;; esac
    [ -e "$d/$ziel" ] || printf '%s → %s\n' "$f" "$ziel"
  done
}
# Positiv-/Negativ-Kontrolle des Helfers gegen ein eigenes Fixture (bash-gotchas.md § 20: ein
# Gate-Regex braucht beide Richtungen) – unabhängig vom Repo-Inhalt.
TMP_LNK_319="$(mktemp -d)"
printf 'Ziel\n' > "$TMP_LNK_319/ziel.md"
printf 'Ein [guter Link](ziel.md) und sonst nichts.\n' > "$TMP_LNK_319/doc.md"
assert_true "$([ -z "$(ic_dead_links_319 "$TMP_LNK_319/doc.md")" ]; echo $?)" \
  "#319 AC8 (Kontrolle): ein auflösender Link wird nicht gemeldet"
printf 'Ein [toter Link](gibt-es-nicht.md).\n' >> "$TMP_LNK_319/doc.md"
assert_true "$([ -n "$(ic_dead_links_319 "$TMP_LNK_319/doc.md")" ]; echo $?)" \
  "#319 AC8 (Kontrolle): ein toter Link wird gemeldet"
rm -rf "$TMP_LNK_319"
# Der eigentliche Guard über die Dateien dieses Tasks.
ic_dead_links_found_319=""
for f in CLAUDE.md CONTRIBUTING.md docs/factory/PROJECT-CONTEXT.md docs/factory/OPERATING.md \
         docs/factory/FACTORY.md docs/factory/guidelines/clean-code.md \
         docs/factory/kleinfunde.md docs/factory/lessons/testing.md docs/factory/lessons/code-style.md \
         docs/factory/adr/047-import-kontext-guidelines-nach-erzwungenheit.md \
         docs/factory/guidelines/tdd-principles.md docs/factory/guidelines/testing-standards.md \
         docs/factory/guidelines/token-efficiency.md docs/factory/lessons/INDEX.md \
         docs/factory/adr/037-lessons-auslagern-aus-import-kontext.md; do
  ic_dead_links_found_319="$ic_dead_links_found_319$(ic_dead_links_319 "$FACTORY_ROOT/$f")"
done
assert_true "$([ -z "$ic_dead_links_found_319" ]; echo $?)" \
  "#319 AC8: kein toter relativer Link in den Dateien dieses Tasks"
[ -z "$ic_dead_links_found_319" ] || printf '%s\n' "$ic_dead_links_found_319" | sed 's/^/      /'

# ── verschoben aus der ausgelieferten Suite: #426 AK-A4: Anpassungsstellen sind laut echter Tabelle 'project' zugeordnet ──
for f_426 in CLAUDE.md factory.config.yml docs/factory/PROJECT-CONTEXT.md .gitignore \
    .claude/settings.json README.md CONTRIBUTING.md CHANGELOG.md; do
  own_side_426 project "$f_426"
  assert_exit 0 $? "#426 AK-A4: $f_426 ist 'project' zugeordnet"
done

# ── verschoben aus der ausgelieferten Suite: #426 AK-B1: git log --follow zeigt die Historie vor dem Umzug (Historie dieses Repos) ──
# `git mv` statt Kopie: die Historie vor dem Umzug ist über --follow erreichbar. Ein flacher
# Klon hat nur einen Commit – dort bleibt der Beleg lokal, der Rest oben gilt überall. Ebenso der Snapshot im
# Self-Test-Container (Factory-Issue #55): kein flacher Klon im Sinne von git, aber ohne Vorgänger-Commit.
if [ "$(git -C "$FACTORY_ROOT" rev-parse --is-shallow-repository 2>/dev/null)" = "false" ] \
    && git -C "$FACTORY_ROOT" rev-parse -q --verify HEAD~1 > /dev/null; then
  follow_n_426="$(git -C "$FACTORY_ROOT" log --follow --oneline -- docs/factory/adr/018-central-issue-seam.md | wc -l | tr -d ' ')"
  assert_true "$([ "$follow_n_426" -ge 2 ]; echo $?)" \
    "#426 AK-B1: git log --follow zeigt die Historie vor dem Umzug (ADR-018: $follow_n_426 Commits)"
else
  echo "  • #426 AK-B1: --follow-Beleg übersprungen (flacher Klon oder keine Historie, z. B. Self-Test-Container)"
fi

# ── verschoben aus der ausgelieferten Suite: #426 AK-B5: aktive Projekt-Dateien schreiben Factory-ADR-NNN statt ADR-NNN ──
bare_426=""
for f_426 in CLAUDE.md docs/factory/PROJECT-CONTEXT.md README.md CONTRIBUTING.md; do
  hits_426="$(bare_factory_adr_426 "$FACTORY_ROOT/$f_426" "$FACTORY_ADR_NUMS_426" | head -3)"
  [ -z "$hits_426" ] || bare_426="$bare_426
$f_426: $hits_426"
done
assert_true "$([ -z "$bare_426" ]; echo $?)" \
  "#426 AK-B5: aktive Projekt-Dateien schreiben Factory-ADR-NNN statt ADR-NNN für Factory-ADRs"
[ -z "$bare_426" ] || echo "$bare_426" | head -12 | sed 's/^/      /'

# ── #44 AK5: PROJECT-CONTEXT.md trägt keinen Factory-Index mehr (er steht ausgeliefert in lessons/INDEX.md; Guard: ausgelieferte Suite, #44 AK6) ──
# Datei-grep statt assert_absent: der Haystack ist groß (SIGPIPE-Lesson #426)
! grep -qF -- '#### Factory-Lessons' "$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md"
assert_true "$?" "#44 AK5: PROJECT-CONTEXT.md enthält keinen Abschnitt „#### Factory-Lessons“ mehr"
grep -qF -- '](lessons/INDEX.md)' "$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md"
assert_true "$?" "#44 AK5: „Bekannte Stolpersteine“ verweist auf lessons/INDEX.md"

# ── verschoben aus der ausgelieferten Suite: #431 AK-D2: CLAUDE.md importiert genau FACTORY.md und PROJECT-CONTEXT.md; Projekt-Regel, dünn ──
imports_431="$(grep -E '^@' "$CLAUDE_MD_431" | sort | tr '\n' ' ')"
assert_true "$([ "$imports_431" = "@docs/factory/FACTORY.md @docs/factory/PROJECT-CONTEXT.md " ]; echo $?)" \
  "#431 AK-D2: CLAUDE.md importiert genau FACTORY.md und PROJECT-CONTEXT.md (Ist: $imports_431)"
claude_flat_431="$(flat_286 "$CLAUDE_MD_431")"
assert_contains_286 "$claude_flat_431" 'Ownership pflegen' "#431 AK-D2: CLAUDE.md trägt die Projekt-Regel des Factory-Repos (Ownership pflegen)"
for gen_431 in '## Kernprinzip' '## Guardrails' '## Pipeline-Übersicht' '## Agent-Rollen'; do
  assert_absent "$claude_flat_431" "$gen_431" "#431 AK-D2: CLAUDE.md enthält den generischen Abschnitt '$gen_431' nicht mehr"
done
assert_true "$([ "$(awk 'END{print NR}' "$CLAUDE_MD_431")" -le 60 ]; echo $?)" "#431 AK-D2: CLAUDE.md bleibt dünn (≤ 60 Zeilen)"

# ── #145 AK9/AK10: je Regel ein Ort – Ownership in CLAUDE.md, Referenzen und Herkunftsbegriffe in PROJECT-CONTEXT.md ──
context_flat_145="$(flat_286 "$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md")"
assert_contains_286 "$claude_flat_431" 'Jede neue getrackte Datei braucht im selben PR eine Zeile' "#145 AK9: CLAUDE.md formuliert die Ownership-Regel aus"
assert_absent "$context_flat_145" 'neue getrackte Datei' "#145 AK9: PROJECT-CONTEXT.md wiederholt die Ownership-Regel nicht"
for rule_145 in 'unqualifiziertes `#<nr>`' 'Keine projektspezifischen Begriffe' 'Erlaubte Stellen für Herkunftsbegriffe'; do
  assert_contains_286 "$context_flat_145" "$rule_145" "#145 AK9: PROJECT-CONTEXT.md formuliert die Regel „${rule_145}“ aus"
  assert_absent "$claude_flat_431" "$rule_145" "#145 AK9: CLAUDE.md wiederholt die Regel „${rule_145}“ nicht"
done
assert_contains_286 "$claude_flat_431" '`docs/factory/PROJECT-CONTEXT.md` → „Konventionen"' "#145 AK9: CLAUDE.md verweist auf den Ort der Referenz- und Begriffsregel"
build_145="$(md_section "$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md" '## Build, Test, Lint')"
for phrase_145 in colima FACTORY_FORCE_FULL_SUITE=1 'Kommentar in `factory.config.yml`'; do
  assert_contains_286 "$build_145" "$phrase_145" "#145 AK10: „Build, Test, Lint“ nennt $phrase_145"
done
assert_true "$(! grep_in "$build_145" -qE '[0-9]+ ?(min|Min)'; echo $?)" "#145 AK10: „Build, Test, Lint“ nennt keine Laufzeiten in Minuten (sie stehen in factory.config.yml)"

# #145 AK11: die Vorlage verweist für die Anpassungsstellen auf die ausgelieferte Liste, und beide Vorlagen behalten ihre Platzhalter.
TPL_CONTEXT_145="$FACTORY_ROOT/templates/docs/factory/PROJECT-CONTEXT.md"
assert_true "$([ -f "$CHECKS_DIR/customization-points.txt" ] && grep -qF '`scripts/checks/customization-points.txt`' "$TPL_CONTEXT_145"; echo $?)" \
  "#145 AK11: die Vorlage PROJECT-CONTEXT.md verweist auf die Liste der Anpassungsstellen"
# placeholders_145 <vorlage> – Platzhalternamen, eindeutig und sortiert, in einer Zeile
placeholders_145() { grep -oE '\{\{[A-Z0-9_]+\}\}' "$1" | tr -d '{}' | LC_ALL=C sort -u | tr '\n' ' '; }
assert_true "$([ "$(placeholders_145 "$FACTORY_ROOT/templates/CLAUDE.md")" = "PROJECT_NAME PROJECT_RULES " ]; echo $?)" \
  "#145 AK11: die Vorlage CLAUDE.md behält alle Platzhalter"
context_placeholders_145="ARCHITECTURE BUILD_TEST_LINT_COMMANDS CONVENTIONS COVERAGE_THRESHOLD DATABASE FRAMEWORK LOCAL_ENVIRONMENT"
context_placeholders_145="$context_placeholders_145 PRIMARY_LANGUAGE PROJECT_DESCRIPTION PROJECT_NAME PROJECT_TYPE REPOSITORY_URL START_DATE TEAM_NAME TEST_FRAMEWORK "
assert_true "$([ "$(placeholders_145 "$TPL_CONTEXT_145")" = "$context_placeholders_145" ]; echo $?)" \
  "#145 AK11: die Vorlage PROJECT-CONTEXT.md behält alle Platzhalter"

# ── verschoben aus der ausgelieferten Suite: #431 AK-D4: verschachtelte Imports zählen vollständig (echte CLAUDE.md dieses Repos) ──
# AK-D4: verschachtelte Imports (CLAUDE.md → FACTORY.md → Guideline) zählen vollständig.
# Fixture nutzt die ECHTEN Dateien; nur eine nur über FACTORY.md eingebundene Guideline wird aufgebläht.
TMP_D4_431="$(mktemp -d)"
mkdir -p "$TMP_D4_431/docs/factory/guidelines"
cp "$CLAUDE_MD_431" "$TMP_D4_431/CLAUDE.md"
cp "$FACTORY_MD_431" "$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md" "$TMP_D4_431/docs/factory/"
cp "$FACTORY_ROOT"/docs/factory/guidelines/{clean-code,tdd-principles,testing-standards}.md "$TMP_D4_431/docs/factory/guidelines/"
FACTORY_DIR="$TMP_D4_431" bash "$IMPORT_CHECK" >/dev/null 2>&1
assert_exit 0 "$?" "#431 AK-D4 (Kontrolle): die kopierte echte Import-Kette ist unter der Grenze"
seq 1 "$IC_LIMIT_319" >> "$TMP_D4_431/docs/factory/guidelines/tdd-principles.md"
d4_out_431="$(FACTORY_DIR="$TMP_D4_431" bash "$IMPORT_CHECK" 2>&1)"; d4_rc_431=$?
assert_exit 1 "$d4_rc_431" "#431 AK-D4: Import nur über FACTORY.md reißt die Grenze → exit 1"
assert_contains_286 "$d4_out_431" 'tdd-principles.md' "#431 AK-D4: die Beitragsliste nennt die nur über FACTORY.md eingebundene Datei"
rm -rf "$TMP_D4_431"

# ── verschoben aus der ausgelieferten Suite: #431 AK-D5: Dauerkontext dieses Repos liegt unter dem Deckel; PROJECT-CONTEXT.md bleibt im Import ──
ctx_431="$(FACTORY_DIR="$FACTORY_ROOT" bash "$IMPORT_CHECK" 2>&1)"; ctx_rc_431=$?
assert_exit 0 "$ctx_rc_431" "#431 AK-D5 / #44 AK16: Dauerkontext liegt unter beiden Grenzen, Zeilen und Bytes ($ctx_431)"
# Factory-Issue #32: der Realstand-Test lebt nur hier (Projekt-QS); bei Rot ist die Breakdown-Liste die einzige Information.
[ "$ctx_rc_431" -eq 0 ] || printf '%s\n' "$ctx_431" | sed 's/^/      /'

# ── verschoben aus der ausgelieferten Suite: #431 AK-D5: PROJECT-CONTEXT.md bleibt im Dauerkontext (Import in CLAUDE.md) ──
grep -qxF '@docs/factory/PROJECT-CONTEXT.md' "$CLAUDE_MD_431"
assert_exit 0 "$?" "#431 AK-D5: PROJECT-CONTEXT.md bleibt im Dauerkontext (Import in CLAUDE.md)"

# ── verschoben aus der ausgelieferten Suite: #431 AK-E2: ignorierte Pfade bleiben unverändert (zusammengesetzte .gitignore dieses Repos) ──
# AK-E2: ignorierte Pfade unverändert – feste Probenliste gegen die committete .gitignore (Temp-Repo, --no-index).
TMP_GI_431="$(mktemp -d)"; git -C "$TMP_GI_431" init -q; cp "$FACTORY_ROOT/.gitignore" "$TMP_GI_431/"
ign_431="coverage/x .coverage-tmp431/x .env.local .DS_Store logs/a.log tasks/metrics-1.md foo.tmp.sh foo.tmp.config.ts .verify-x/a"
keep_431=".env.example tasks/interrupt-log.jsonl scripts/start-work.sh README.md"
for pr_431 in $ign_431; do
  git -C "$TMP_GI_431" check-ignore -q --no-index -- "$pr_431"
  assert_exit 0 "$?" "#431 AK-E2: $pr_431 bleibt ignoriert"
done
for pr_431 in $keep_431; do
  git -C "$TMP_GI_431" check-ignore -q --no-index -- "$pr_431"
  assert_exit 1 "$?" "#431 AK-E2: $pr_431 bleibt nicht ignoriert"
done
rm -rf "$TMP_GI_431"

# ── #122 AK2/AK3: zusammengesetzte .gitignore dieses Repos ignoriert das Interrupt-Sentinel, nicht seine Nachbarn ──
# (Drift-Freiheit gegen die Fragmente belegt der --check-Test in #23 AK-28b unten.)
TMP_GI_122="$(mktemp -d)"; git -C "$TMP_GI_122" init -q; cp "$FACTORY_ROOT/.gitignore" "$TMP_GI_122/"
git -C "$TMP_GI_122" config core.ignorecase false  # macOS: sonst träfe das Muster auch tasks/interrupt-122.md (AK3)
for pr_122 in tasks/INTERRUPT-122.md tasks/INTERRUPT-1.md; do
  git -C "$TMP_GI_122" check-ignore -q --no-index -- "$pr_122"
  assert_exit 0 "$?" "#122 AK2: zusammengesetzte .gitignore ignoriert $pr_122"
done
for pr_122 in tasks/interrupt-log.jsonl tasks/task-122-interrupt-sentinel-gitignoren.md tasks/interrupt-122.md; do
  git -C "$TMP_GI_122" check-ignore -q --no-index -- "$pr_122"
  assert_exit 1 "$?" "#122 AK3: zusammengesetzte .gitignore ignoriert $pr_122 nicht"
done
rm -rf "$TMP_GI_122"

# ── verschoben aus der ausgelieferten Suite: #431 AK-F2: .github/workflows/ci.yml existiert ──
assert_true "$([[ -f "$PCI_431" ]]; echo $?)" "#431 AK-F2: .github/workflows/ci.yml existiert"

# ── verschoben aus der ausgelieferten Suite: #431 AK-F2: ci.yml: genau der Job lint, Trigger push main + pull_request, valides YAML ──
# Factory-Issue #55 (AK-H1): dazu der macOS-Hinweis-Job; der Vorab-Job shell-changes entfiel mit Factory-Issue #164
assert_true "$([ "$(jobs_of_431 "$PCI_431")" = "factory-self-test-macos lint project-self-test " ]; echo $?)" \
  "#431 AK-F2: ci.yml enthält genau die Jobs factory-self-test-macos, lint, project-self-test (Ist: $(jobs_of_431 "$PCI_431"))"
{ grep -q '^  push:' "$PCI_431" && grep -q 'branches: \[main\]' "$PCI_431" && grep -q '^  pull_request:' "$PCI_431"; }
assert_exit 0 "$?" "#431 AK-F2: ci.yml startet weiter bei push auf main und bei pull_request"
# (Die Quelle des Lint-Kommandos prüft der Guard „CI-Lint-Job führt commands.lint aus" weiter oben.)
if command -v yq >/dev/null 2>&1; then
  yq '.' "$PCI_431" >/dev/null 2>&1
  assert_exit 0 "$?" "#431 AK-F2: ci.yml ist valides YAML"
else
  skip_yq "#431 AK-F2: ci.yml ist valides YAML"
fi

# ── verschoben aus der ausgelieferten Suite: #431 AK-F3: Required Check lint wird von der ci.yml dieses Repos gemeldet ──
all_jobs_431="$(jobs_of_431 "$FCI_431") $(jobs_of_431 "$PCI_431")"
chk_431=lint
assert_contains_286 "$all_jobs_431" "$chk_431 " "#431 AK-F3: Required Check '$chk_431' wird von einem Workflow gemeldet"

# ── verschoben aus der ausgelieferten Suite: #431 AK-F4: Workflows sind in OWNERSHIP.md geführt ──
# AK-F4: Workflows in OWNERSHIP.md zugeordnet, Skriptpfade existieren.
own_f_431="$FACTORY_ROOT/docs/factory/OWNERSHIP.md"
for wf_431 in "project|.github/workflows/ci.yml" "factory|.github/workflows/factory-ci.yml"; do
  grep -qF "| ${wf_431%%|*} | \`${wf_431#*|}\`" "$own_f_431"
  assert_exit 0 "$?" "#431 AK-F4: ${wf_431#*|} ist als ${wf_431%%|*} in OWNERSHIP.md geführt"
done

# ── verschoben aus der ausgelieferten Suite: #431 AK-F4: alle in den Projekt-Workflows (ci.yml, release.yml) genannten Skriptpfade existieren ──
miss_431=""
for wfp_431 in "$PCI_431" "$FACTORY_ROOT/.github/workflows/release.yml"; do
  [ -f "$wfp_431" ] || continue
  for sp_431 in $(grep -oE 'scripts/[A-Za-z0-9_./-]+\.sh' "$wfp_431" | sort -u); do
    [[ -f "$FACTORY_ROOT/$sp_431" ]] || miss_431="$miss_431 $(basename "$wfp_431"):$sp_431"
  done
done
assert_true "$([ -z "$miss_431" ]; echo $?)" "#431 AK-F4: alle in den Projekt-Workflows genannten Skriptpfade existieren (fehlt:${miss_431:- nichts})"

# ── verschoben aus der ausgelieferten Suite: #431 AK-H1: factory.config.yml dieses Repos trägt commands.* (format bewusst leer) ──
if [ "$HAS_YQ" = 1 ]; then
  for k_431 in lint test typecheck format coverage; do
    v_431="$(yq ".commands.$k_431" "$FACTORY_ROOT/factory.config.yml")"
    # format ist im Factory-Repo bewusst leer (Format-Gate deaktiviert); alle anderen tragen ein Kommando.
    if [ "$k_431" = format ]; then
      assert_true "$([ -z "$(yq '.commands.format // ""' "$FACTORY_ROOT/factory.config.yml")" ]; echo $?)" "#431 AK-H1: factory.config.yml hält commands.format bewusst leer"
    else
      assert_true "$([ -n "$v_431" ] && [ "$v_431" != null ]; echo $?)" "#431 AK-H1: factory.config.yml trägt commands.$k_431 (Ist: $v_431)"
    fi
  done
else
  skip_yq "#431 AK-H1"
fi

# ── verschoben aus der ausgelieferten Suite: #431 AK-H1: commands.* tragen die Werte des Factory-Repos ──
if [ "$HAS_YQ" = 1 ]; then
  # Die Werte des Factory-Repos (ADR-063 D9): Syntaxprüfung per `bash -n`, Self-Test-Suite, kein install, kein pnpm.
  cfg_431="$FACTORY_ROOT/factory.config.yml"
  # commands.test ist seit Factory-Issue #51 der Suite-Gate-Wrapper (überspringt die Suite bei reinem Spec-/Task-Diff).
  assert_true "$([ "$(yq '.commands.lint' "$cfg_431")" = "git ls-files -z '*.sh' | xargs -0 -n1 bash -n" ] && [ "$(yq '.commands.test' "$cfg_431")" = "bash scripts/project/checks/factory-suite-gate.sh" ] && [ -z "$(yq '.commands.install // ""' "$cfg_431")" ] && ! grep_in "$(grep -v '^[[:space:]]*#' "$cfg_431")" -q pnpm; echo $?)" \
    "#431 AK-H1: commands.* tragen die Werte des Factory-Repos (bash -n, Suite-Gate-Wrapper, kein install, kein pnpm)"
else
  skip_yq "#431 AK-H1 Werte"
fi

# ── verschoben aus der ausgelieferten Suite: #431 AK-I1: das Factory-Repo trägt keine projekteigenen Aspekt-Labels ──
if [ "$HAS_YQ" = 1 ]; then
  CFG_431="$FACTORY_ROOT/factory.config.yml"
  assert_true "$([ "$(yq '.labels.aspects_extra // []' -o=json -I=0 "$CFG_431")" = '[]' ]; echo $?)" "#431 AK-I1: das Factory-Repo trägt keine projekteigenen Aspekt-Labels (labels.aspects_extra leer)"
else
  skip_yq "#431 AK-I1 aspects_extra"
fi

# ── verschoben aus der ausgelieferten Suite: #431 AK-I2: Label-Doku und Konfiguration dieses Repos stimmen überein ──
if [ "$HAS_YQ" = 1 ]; then
  DEF_431="$FACTORY_ROOT/factory.defaults.yml"; CFG_431="$FACTORY_ROOT/factory.config.yml"
  GW_431="$FACTORY_ROOT/docs/factory/guidelines/git-workflow.md"; PCX_431="$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md"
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
  drift_431="$(label_drift_431 "$DEF_431" "$CFG_431" "$GW_431" "$PCX_431")"
  assert_true "$([ -z "$drift_431" ]; echo $?)" "#431 AK-I2: Label-Doku und Konfiguration stimmen überein (Abweichung:${drift_431:- keine})"
else
  skip_yq "#431 AK-I2 Label-Drift"
fi

# ── verschoben aus der ausgelieferten Suite: release.yml dieses Repos: Tag-Trigger, Rechte, Reihenfolge Prüfung → Release, valides YAML ──
RELEASE_YML_10="$FACTORY_ROOT/.github/workflows/release.yml"
assert_true "$([ -f "$RELEASE_YML_10" ]; echo $?)" "release.yml vorhanden"
if [ -f "$RELEASE_YML_10" ]; then
  grep -qE "^\s+tags: \['v\*'\]|^\s+- 'v\*'|^\s+tags:\s*$" "$RELEASE_YML_10"
  assert_exit 0 "$?" "release.yml: läuft auf Tag-Push (v*)"
  grep -q '^  push:' "$RELEASE_YML_10" && ! grep -q 'pull_request' "$RELEASE_YML_10"
  assert_exit 0 "$?" "release.yml: nur push, kein pull_request"
  grep -qE 'contents: write' "$RELEASE_YML_10"
  assert_exit 0 "$?" "release.yml: contents: write für das Release"
  grep -qF 'bash scripts/factory-release-check.sh' "$RELEASE_YML_10"
  assert_exit 0 "$?" "release.yml: ruft die Release-Prüfung auf"
  grep -qF 'bash scripts/factory-release-manifest.sh' "$RELEASE_YML_10"
  assert_exit 0 "$?" "release.yml: erzeugt das Manifest"
  grep -qF 'gh release create' "$RELEASE_YML_10" && grep -qF 'factory-release.json' "$RELEASE_YML_10"
  assert_exit 0 "$?" "release.yml: legt das Release mit dem Manifest als Asset an"
  # Anker ist die exakte `run:`-Zeile, nie ein Fragment: der Kopfkommentar nennt beide Schritte ebenfalls.
  ln_check_10="$(grep -nF 'run: bash scripts/factory-release-check.sh "$TAG"' "$RELEASE_YML_10" | head -1 | cut -d: -f1)"
  ln_create_10="$(grep -nF 'run: gh release create' "$RELEASE_YML_10" | head -1 | cut -d: -f1)"
  { [ -n "$ln_check_10" ] && [ -n "$ln_create_10" ] && [ "$ln_check_10" -lt "$ln_create_10" ]; }
  assert_true "$?" "release.yml: die Prüfung läuft vor dem Anlegen des Release (kein Release bei Abweichung)"
  # Factory-Issue #110 AK11 (Factory-ADR-068 E-B4): die Wartestufe auf factory-self-test läuft vor Manifest und Release und darf
  # Check-Runs lesen; ohne `checks: read` scheitert jede Abfrage, und der Release liefe bis zum Timeout ins Leere.
  ln_wait_110="$(grep -nF 'run: bash scripts/factory-release-check.sh --self-test "$TAG"' "$RELEASE_YML_10" | head -1 | cut -d: -f1)"
  ln_manifest_110="$(grep -nF 'run: bash scripts/factory-release-manifest.sh' "$RELEASE_YML_10" | head -1 | cut -d: -f1)"
  { [ -n "$ln_wait_110" ] && [ -n "$ln_manifest_110" ] && [ "$ln_wait_110" -lt "$ln_manifest_110" ] && [ "$ln_wait_110" -lt "$ln_create_10" ]; }
  assert_true "$?" "#110 AK11: release.yml wartet auf factory-self-test des Tag-Commits vor Manifest und Release"
  if [ "$HAS_YQ" = 1 ]; then
    assert_true "$([ "$(yq '.permissions.checks' "$RELEASE_YML_10")" = read ]; echo $?)" "#110 AK11: release.yml hat die Berechtigung checks: read"
    assert_true "$([ "$(yq '.jobs.release.steps[] | select(.uses == "actions/checkout*") | .with."fetch-depth"' "$RELEASE_YML_10")" = 0 ]; echo $?)" \
      "#110 Security: release.yml checkt mit fetch-depth: 0 aus (origin/main für die Herkunftsprüfung des Tag-Commits)"
  else
    skip_yq "#110 AK11: release.yml hat die Berechtigung checks: read"
    skip_yq "#110 Security: release.yml checkt mit fetch-depth: 0 aus"
  fi
  # Factory-Repo selbst trägt nie eine factory.lock – sonst liefe im Required Check nur die Konsumenten-Teilmenge
  assert_true "$([ ! -e "$FACTORY_ROOT/factory.lock" ]; echo $?)" "#110 Security: im Factory-Repo liegt keine factory.lock (volle Suite im Required Check)"
  if [ "$HAS_YQ" = 1 ]; then yq '.' "$RELEASE_YML_10" >/dev/null 2>&1; assert_exit 0 "$?" "release.yml ist valides YAML"; else skip_yq "release.yml ist valides YAML"; fi
fi

# ── verschoben aus der ausgelieferten Suite: C1: Herkunftsbegriffe nur an dokumentierten erlaubten Stellen (alle getrackten Dateien dieses Repos) ──
echo ""
echo "C1 Herkunftsbegriffe (PROJECT-CONTEXT.md → Konventionen → erlaubte Stellen):"
# Die Begriffe werden zur Laufzeit zusammengesetzt: als Literal stünden sie in dieser Datei selbst, und der
# Guard wäre immer rot (Content-Scan-Guard, dessen Phrase in der gescannten Datei steht – Lesson nothra/tch-gastro-services#319).
# Lange Begriffe (ab sieben Zeichen) zählen auch als Wortteil – Komposita wie `delete<Begriff>Action` (Factory-Issue
# #45, Q2); kurze Begriffe nur als ganzes Wort, sonst schlügen `match`, `switch` oder `neonatal` an.
C1_LONG_TERMS="Veranstal""tung|Montags""runde|Theken""wart|Heuchel""heim|tc""h-gastro"
C1_SHORT_TERMS="T""CH|Ne""on|Ver""cel"
# c1_hits_in <datei> → höchstens drei Treffer als `<zeile>:<text>`; der qualifizierte Herkunftsverweis zählt nicht.
c1_hits_in() {
  local unqualified
  unqualified="$(sed 's#nothra/tch-gastro-services##g' "$1")"
  { grep -nIiE -- "$C1_LONG_TERMS" <<< "$unqualified"
    grep -nIiwE -- "$C1_SHORT_TERMS" <<< "$unqualified"; } | sort -t: -k1,1n -u | head -3
}
# c1_allowed_place <pfad> → Exit 0, wenn der Pfad eine der erlaubten Stellen aus PROJECT-CONTEXT.md → „Konventionen" ist
c1_allowed_place() {
  case "$1" in README.md|CHANGELOG.md|docs/factory/PROJECT-CONTEXT.md|scripts/checks/tests/fixtures/lessons-split-426.tsv) return 0 ;; esac
  return 1
}
C1_PROBE="$(mktemp)"
c1_hits_on_line() { printf '%s\n' "$1" > "$C1_PROBE"; [ -n "$(c1_hits_in "$C1_PROBE")" ]; }
# AK8: jeder lange Begriff wird auch als Wortteil eines Kompositums gefunden (je Begriff ein Negativtest)
IFS='|' read -r -a c1_long_list <<< "$C1_LONG_TERMS"
for t_c1 in "${c1_long_list[@]}"; do
  c1_hits_on_line "const delete${t_c1}Action = 1"
  assert_true "$?" "C1 #45 AK8: Kompositum mit langem Begriff ist ein Treffer (delete<${#t_c1} Zeichen>Action)"
done
c1_hits_on_line "import Form from './${c1_long_list[0]}MetaForm.tsx'"
assert_true "$?" "C1 #45 AK8: <B1>MetaForm.tsx ist ein Treffer"
# AK9: kurze Begriffe als ganzes Wort weiter gefunden, als Wortteil nicht
IFS='|' read -r -a c1_short_list <<< "$C1_SHORT_TERMS"
for t_c1 in "${c1_short_list[@]}"; do
  c1_hits_on_line "Die ${t_c1}-Regel"
  assert_true "$?" "C1 #45 AK9: kurzer Begriff als ganzes Wort ist ein Treffer (${#t_c1} Zeichen)"
done
for w_c1 in match switch watch neonatal; do
  ! c1_hits_on_line "Ein Wort: $w_c1"
  assert_true "$?" "C1 #45 AK9: '$w_c1' ist kein Treffer"
done
# AK10: qualifizierter Herkunftsverweis und erlaubte Stellen bleiben Ausnahmen
! c1_hits_on_line 'siehe nothra/tch-gastro-services#12'
assert_true "$?" "C1 (Kontrolle): ein qualifizierter Herkunftsverweis ist kein Treffer"
for p_c1 in README.md CHANGELOG.md docs/factory/PROJECT-CONTEXT.md scripts/checks/tests/fixtures/lessons-split-426.tsv; do
  c1_allowed_place "$p_c1"
  assert_true "$?" "C1 #45 AK10: $p_c1 ist erlaubte Stelle"
done
! c1_allowed_place docs/factory/lessons/testing.md
assert_true "$?" "C1 #45 AK10: eine Lesson ist keine erlaubte Stelle"
rm -f "$C1_PROBE"
c1_files=0; c1_hits=""
while IFS= read -r -d '' f_c1; do
  c1_allowed_place "$f_c1" && continue
  [ -f "$FACTORY_ROOT/$f_c1" ] || continue
  c1_files=$((c1_files + 1))
  hit_c1="$(c1_hits_in "$FACTORY_ROOT/$f_c1")"
  [ -z "$hit_c1" ] || c1_hits="$c1_hits$f_c1: $hit_c1"$'\n'
done < <(git -C "$FACTORY_ROOT" ls-files -z)
assert_true "$([ "$c1_files" -gt 50 ]; echo $?)" "C1 (fail-closed): der Scan liest wirklich die getrackten Dateien (Ist: $c1_files)"
assert_true "$([ -z "$c1_hits" ]; echo $?)" "C1: Herkunftsbegriffe stehen nur an den dokumentierten erlaubten Stellen"
[ -z "$c1_hits" ] || printf '%s' "$c1_hits" | head -10 | sed 's/^/      /'

# ── Factory-Issue #45: Stack-Begriffe des Ursprungs-Projekts nicht in den ausgelieferten Anweisungstexten ──
# Ein Agent im Konsumenten liest Skills, Personas und Guidelines als Handlungsanweisung; Stack-Details des
# Ursprungs-Projekts (Werkzeuge, Pfade, Gates) gelten dort nicht. Die Liste ist Wissen über das Ursprungs-Projekt und
# steht darum hier, nicht in der ausgelieferten Suite (Factory-ADR-064 D6). ADRs, Lessons und Tests prüft der Guard
# bewusst nicht: dort stehen die Begriffe als Historie oder Testdaten (Spec 45, Q1).
echo ""
echo "#45 Stack-Begriffe des Ursprungs-Projekts (Anweisungstexte):"
STACK_TERMS_45=(pnpm db:seed drizzle playwright docs/routes.md db.transaction runAtomic vitest esbuild page.tsx next-auth frontend-react)
STACK_PATHS_45=(.claude/commands .claude/agents docs/factory/agents docs/factory/guidelines docs/factory/gitignore.factory scripts/checks/pre-push.sh)
# stack_hits_45 <wurzel> → je Treffer `<datei>:<zeile>:<text>`; Exit 0 = sauber, 1 = Treffer,
# 2 = keine geprüfte Datei gefunden oder eine nicht lesbar (fail-closed, nie still grün).
stack_hits_45() {
  local root="$1" f n=0 rc=0 t
  local -a pat=()
  for t in "${STACK_TERMS_45[@]}"; do pat+=(-e "$t"); done
  while IFS= read -r -d '' f; do
    n=$((n + 1))
    [ -r "$root/$f" ] || { echo "✗ nicht lesbar: $f"; return 2; }
    grep -nIiF "${pat[@]}" -- "$root/$f" | awk -v file="$f" '{ print file ":" $0 }' | grep . && rc=1
  done < <(git -C "$root" ls-files -z -- "${STACK_PATHS_45[@]}" 2>/dev/null)
  [ "$n" -gt 0 ] || { echo "✗ keine geprüfte Datei gefunden unter $root"; return 2; }
  return "$rc"
}
FX_45="$(mktemp -d)"
git -C "$FX_45" init -q
mkdir -p "$FX_45/.claude/commands" "$FX_45/docs/factory/agents" "$FX_45/docs/factory/adr" "$FX_45/docs/factory/lessons"
printf 'sauber\n' > "$FX_45/.claude/commands/skill.md"
printf 'sauber\n' > "$FX_45/docs/factory/agents/persona.md"
git -C "$FX_45" add -A
stack_hits_45 "$FX_45" >/dev/null
assert_exit 0 "$?" "#45 AK12 (Kontrolle): saubere Wegwerf-Kopie ist grün"
# AK12: jeder Begriff, in der Schreibweise der Liste und in Großbuchstaben, ist rot und nennt Datei und Zeile
for t_45 in "${STACK_TERMS_45[@]}"; do
  for v_45 in "$t_45" "$(printf '%s' "$t_45" | tr '[:lower:]' '[:upper:]')"; do
    printf 'sauber\nZeile mit %s darin\n' "$v_45" > "$FX_45/.claude/commands/skill.md"
    out_45="$(stack_hits_45 "$FX_45")"; rc_45=$?
    assert_true "$([ "$rc_45" -eq 1 ] && grep -qF -- ".claude/commands/skill.md:2:" <<< "$out_45"; echo $?)" "#45 AK12: '$v_45' ist rot mit Datei und Zeile (Exit $rc_45)"
  done
done
printf 'sauber\n' > "$FX_45/.claude/commands/skill.md"
# AK12/AK13 je Pfad aus Scope 4 der Spec: eine Datei je Pfad trägt einen Begriff und ist rot mit Datei und Zeile.
# Die Liste steht bewusst unabhängig von STACK_PATHS_45 – sie ist das Orakel; fehlt dort ein Pfad, wird genau
# dessen Test rot statt still nicht mehr geprüft.
SPEC_FILES_45=(.claude/commands/skill.md .claude/agents/agent.md docs/factory/agents/persona.md docs/factory/guidelines/regel.md docs/factory/gitignore.factory scripts/checks/pre-push.sh)
for f_45 in "${SPEC_FILES_45[@]}"; do mkdir -p "$FX_45/$(dirname "$f_45")"; printf 'sauber\n' > "$FX_45/$f_45"; done
git -C "$FX_45" add -A
for f_45 in "${SPEC_FILES_45[@]}"; do
  printf 'pnpm test\n' > "$FX_45/$f_45"
  out_45="$(stack_hits_45 "$FX_45")"; rc_45=$?
  assert_true "$([ "$rc_45" -eq 1 ] && grep -qF -- "$f_45:1:" <<< "$out_45"; echo $?)" "#45 AK12: Begriff in $f_45 ist rot mit Datei und Zeile (Exit $rc_45)"
  printf 'sauber\n' > "$FX_45/$f_45"
done
# AK13: ein Begriff außerhalb der geprüften Dateien (ADR, Lesson) ist kein Treffer
# Dateiname zusammengesetzt: als Literal läse der ADR-Link-Check der ausgelieferten Suite ihn als toten Link.
adr_45="001""-x.md"
printf 'Playwright und Drizzle\n' > "$FX_45/docs/factory/adr/$adr_45"
printf 'pnpm build\n' > "$FX_45/docs/factory/lessons/testing.md"
git -C "$FX_45" add -A
stack_hits_45 "$FX_45" >/dev/null
assert_exit 0 "$?" "#45 AK13: Stack-Begriff in ADR/Lesson ist kein Treffer"
# AK14: keine geprüfte Datei (leeres Repo, falsche Wurzel) bzw. eine nicht lesbare ist rot statt grün
EMPTY_45="$(mktemp -d)"; git -C "$EMPTY_45" init -q
stack_hits_45 "$EMPTY_45" >/dev/null
assert_exit 2 "$?" "#45 AK14: leere Dateiliste ist rot (fail-closed)"
stack_hits_45 "$EMPTY_45/gibt-es-nicht" >/dev/null
assert_exit 2 "$?" "#45 AK14: falsche Wurzel ist rot (fail-closed)"
rm -f "$FX_45/docs/factory/agents/persona.md"
out_45="$(stack_hits_45 "$FX_45")"; rc_45=$?
assert_true "$([ "$rc_45" -eq 2 ] && grep -qF 'nicht lesbar: docs/factory/agents/persona.md' <<< "$out_45"; echo $?)" "#45 AK14: getrackte, aber nicht lesbare Datei ist rot (Exit $rc_45)"
rm -rf "$FX_45" "$EMPTY_45"
# AK15: jeder Pfad aus Scope 4 hat im echten Baum mindestens eine getrackte Datei – sonst wäre „sauber" trivial
for p_45 in .claude/commands docs/factory/agents docs/factory/guidelines docs/factory/gitignore.factory scripts/checks/pre-push.sh; do
  assert_true "$([ -n "$(git -C "$FACTORY_ROOT" ls-files -- "$p_45")" ]; echo $?)" "#45 AK15: $p_45 hat getrackte Dateien"
done
# AK15: der echte Baum ist sauber
out_45="$(stack_hits_45 "$FACTORY_ROOT")"; rc_45=$?
assert_exit 0 "$rc_45" "#45 AK15: die Anweisungstexte dieses Repos nennen keinen Stack-Begriff"
[ "$rc_45" -eq 0 ] || printf '%s\n' "$out_45" | head -10 | sed 's/^/      /'


# ── verschoben aus der ausgelieferten Suite: #212 AK9/AK10: .gitignore dieses Repos deckt Coverage-Temp generisch ab ──
GI212="$FACTORY_ROOT/.gitignore"
grep -qF '.coverage-tmp*/' "$GI212"
assert_true "$?" "#212 AK9: .gitignore enthält generisches Muster .coverage-tmp*/"
TMP_GI="$(mktemp -d)"; git -C "$TMP_GI" init -q; cp "$GI212" "$TMP_GI/.gitignore"
git -C "$TMP_GI" check-ignore -q ".coverage-tmp209/coverage-summary.json"
assert_true "$?" "#212 AK9: .coverage-tmp209/ (Vorfall-id) ist ignoriert"
git -C "$TMP_GI" check-ignore -q ".coverage-tmp999/x.json"
assert_true "$?" "#212 AK9: .coverage-tmp999/ (beliebige id) ist ignoriert"
# AK10: Vitest-Default-Coverage-Verzeichnis coverage/ ist ebenfalls ignoriert (getrackt-frei)
git -C "$TMP_GI" check-ignore -q "coverage/index.html"
assert_true "$?" "#212 AK10: Vitest-Default coverage/ ist ignoriert"
rm -rf "$TMP_GI"

# ─── Factory-Issue #22 · Verdrahtung der Projekt-Suite (AK2.16b-2, Factory-ADR-064 D6) ───────────────────────────────
# Der Schnitt darf im Factory-Repo keinen Gate-Verlust bedeuten: lokal führt pre-push.sh die Projekt-Checks aus
# scripts/project/checks/pre-push.d/ aus, in CI ein eigener Job in ci.yml. Angeker wird an der ECHTEN Aufrufzeile,
# nie an einem Dateinamen-Fragment (Lesson factory-workflow.md „Kommando ≠ Prosa-Erwähnung").
echo ""
echo "Verdrahtung der Projekt-Suite (pre-push.d + ci.yml):"
HOOK_22="$FACTORY_ROOT/scripts/project/checks/pre-push.d/10-project-tests.sh"
CALL_22='exec bash "$ROOT/scripts/project/tests/run-tests.sh"'
assert_true "$([ -x "$HOOK_22" ]; echo $?)" "#22 AK2.16b-2: pre-push.d/10-project-tests.sh existiert und ist ausführbar (sonst blockiert run_project_checks)"
assert_true "$(grep -qxF -- "$CALL_22" "$HOOK_22" 2>/dev/null; echo $?)" "#22 AK2.16b-2: der Hook ruft die Projekt-Suite über die echte Aufrufzeile auf"
# Verhalten statt Grep: der Hook gibt den Exit-Code der Suite weiter (rot blockiert den Push, grün lässt ihn durch)
hook_22() { # $1 = Exit-Code der Attrappe, $2… = zusätzliche Umgebung (NAME=WERT) → Exit-Code des Hooks
  local code="$1" dir rc; shift
  dir="$(mktemp -d)"; mkdir -p "$dir/scripts/project/tests"
  printf '#!/usr/bin/env bash\nexit %s\n' "$code" > "$dir/scripts/project/tests/run-tests.sh"
  # Eine von außen exportierte Markierung zählt nicht. FACTORY_IN_SELFTEST_CONTAINER=1 = Direktmodus: geprüft wird die
  # Verdrahtung, nicht die Docker-Weiche des Hooks (die prüft Factory-Issue #55 unten).
  env -u FACTORY_SELF_TEST_RUN -u FACTORY_PUSH_TAGS_ONLY FACTORY_IN_SELFTEST_CONTAINER=1 FACTORY_DIR="$dir" "$@" bash "$HOOK_22" > /dev/null 2>&1; rc=$?
  rm -rf "$dir"; return $rc
}
hook_22 0; assert_exit 0 $? "#22 AK2.16b-2: grüne Projekt-Suite → Hook grün"
hook_22 1; assert_exit 1 $? "#22 AK2.16b-2: rote Projekt-Suite → Hook rot (Push wird blockiert)"
# Kopplungsschutz: die ausgelieferte Suite ruft pre-push.sh echt gegen dieses Repo auf (#149, #265 …). Dort darf der Hook die
# Projekt-Suite nicht erneut starten – sonst läuft sie mehrfach verschachtelt, und ein Rot der Projekt-Suite färbt
# unbeteiligte Gate-Tests der ausgelieferten Suite falsch rot. Die ausgelieferte Suite markiert sich mit FACTORY_SELF_TEST_RUN.
hook_22 1 FACTORY_SELF_TEST_RUN=1; assert_exit 0 $? "#22 AK2.16b-2: innerhalb der ausgelieferten Suite (FACTORY_SELF_TEST_RUN) startet der Hook die Projekt-Suite nicht"
FACTORY_SELF_TEST_RUN=1 hook_22 1; assert_exit 1 $? "#22 AK2.16b-2: eine von außen exportierte Markierung verfälscht den Hook-Test nicht (hook_22 isoliert die Umgebung)"
# Factory-ADR-070 §3 (#101): bei reinem Tag-Push meldet pre-push.sh FACTORY_PUSH_TAGS_ONLY=1 – der Hook startet keine Suite,
# und zwar vor der Container-Weiche (kein docker-Aufruf). Nur der Wert 1 schaltet ab.
hook_22 1 FACTORY_PUSH_TAGS_ONLY=1; assert_exit 0 $? "#101 AK6: reiner Tag-Push (FACTORY_PUSH_TAGS_ONLY=1) → Hook startet die Projekt-Suite nicht"
hook_22 1 FACTORY_PUSH_TAGS_ONLY=0; assert_exit 1 $? "#101 AK6: FACTORY_PUSH_TAGS_ONLY≠1 → Projekt-Suite läuft (rot bleibt rot)"
tags_dir_101="$(mktemp -d)"
printf '#!/usr/bin/env bash\necho "$*" >> "%s/docker.log"\nexit 1\n' "$tags_dir_101" > "$tags_dir_101/docker"; chmod +x "$tags_dir_101/docker"
tags_out_101="$(env -u FACTORY_SELF_TEST_RUN -u FACTORY_IN_SELFTEST_CONTAINER -u FACTORY_FORCE_FULL_SUITE -u CI \
  FACTORY_DOCKER_CMD="$tags_dir_101/docker" FACTORY_PUSH_TAGS_ONLY=1 bash "$HOOK_22" 2>&1)"; tags_rc_101=$?
assert_exit 0 "$tags_rc_101" "#101 AK6: Hook mit FACTORY_PUSH_TAGS_ONLY=1 außerhalb des Containers → Exit 0"
assert_true "$([ ! -e "$tags_dir_101/docker.log" ]; echo $?)" "#101 AK6: Skip greift vor der Container-Weiche (kein docker-Aufruf)"
assert_contains_286 "$tags_out_101" "reiner Tag-Push" "#101 AK6: der Hook nennt den Grund des Überspringens"
# Negativkontrolle: derselbe Aufbau ohne Signal erreicht die Container-Weiche – sonst belegte „kein docker-Aufruf" nichts.
env -u FACTORY_SELF_TEST_RUN -u FACTORY_IN_SELFTEST_CONTAINER -u FACTORY_FORCE_FULL_SUITE -u CI -u FACTORY_PUSH_TAGS_ONLY \
  FACTORY_DOCKER_CMD="$tags_dir_101/docker" bash "$HOOK_22" > /dev/null 2>&1
assert_true "$([ -e "$tags_dir_101/docker.log" ]; echo $?)" "#101 AK6: ohne FACTORY_PUSH_TAGS_ONLY ruft der Hook die Container-Weiche auf (Negativkontrolle)"
rm -rf "$tags_dir_101"
assert_true "$(grep -qxF 'export FACTORY_SELF_TEST_RUN=1' "$CHECKS_DIR/tests/run-tests.sh"; echo $?)" "#22 AK2.16b-2: die ausgelieferte Suite setzt die Markierung FACTORY_SELF_TEST_RUN selbst"
# CI: ein Job führt die Suite aus, nachdem yq bereitgestellt ist (ohne yq würden die Config-Prüfungen nur überspringen)
JOB_22="$(ci_job_block project-self-test "$PCI_431")"
ci_ok_22() { # $1 = Job-Block → 0, wenn yq VOR der Suite bereitgestellt wird und die Suite per run:-Zeile läuft
  local yq_ln run_ln
  yq_ln="$(printf '%s\n' "$1" | grep -nF 'run: sudo bash scripts/install-yq.sh' | head -1 | cut -d: -f1)"
  run_ln="$(printf '%s\n' "$1" | grep -nxF '        run: bash scripts/project/tests/run-tests.sh' | head -1 | cut -d: -f1)"
  [ -n "$yq_ln" ] && [ -n "$run_ln" ] && [ "$yq_ln" -lt "$run_ln" ]
}
ci_ok_22 "$JOB_22"; assert_exit 0 $? "#22 AK2.16b-2: ci.yml Job project-self-test: yq bereitstellen, dann die Projekt-Suite (echte run:-Zeilen)"
ci_ok_22 "$(printf '%s\n' "$JOB_22" | grep -vxF '        run: bash scripts/project/tests/run-tests.sh')"
assert_exit 1 $? "#22 AK2.16b-2 (Mutation): ohne die run:-Zeile wird derselbe Guard rot"
ci_ok_22 "$(printf '%s\n' "$JOB_22" | grep -vF 'run: sudo bash scripts/install-yq.sh')"
assert_exit 1 $? "#22 AK2.16b-2 (Mutation): ohne die yq-Bereitstellung wird derselbe Guard rot"

# ─── Factory-Issue #23 · AK-28b: Zustand der Projekt-Fragmente und zusammengesetzten Dateien des echten Repos ─────────
# Aus der ausgelieferten Suite hierher verschoben (Factory-ADR-064 D6, AK-28c): Die Compose-Tests dort bauen ihre Fragmente
# selbst; was den Zustand der projekteigenen Dateien DIESES Repos prüft, gehört in die Projekt-Suite. Im Konsumenten
# übernimmt das Integritäts-Gate (`factory-integrity-check.sh`, lokale Stufe) den Abgleich „committet == Zusammensetzung“.
echo ""
echo "#23 AK-28b: Projekt-Fragmente und zusammengesetzte Dateien dieses Repos:"
for f_23 in .claude/settings.project.json .gitignore.project; do
  assert_true "$([[ -f "$FACTORY_ROOT/$f_23" ]]; echo $?)" "#431 AK-E1/E2 (verschoben): Projekt-Fragment $f_23 existiert"
done
jq -e . "$FACTORY_ROOT/.claude/settings.project.json" >/dev/null 2>&1
assert_exit 0 "$?" "#431 AK-E1 (verschoben): .claude/settings.project.json ist gültiges JSON"
FACTORY_DIR="$FACTORY_ROOT" bash "$FACTORY_ROOT/scripts/factory-sync.sh" --compose --check >/dev/null 2>&1
assert_exit 0 "$?" "#431 AK-E3 (verschoben): committete settings.json/.gitignore == Zusammensetzung der Fragmente (--check)"
FX_23="$(mktemp -d)"; mkdir -p "$FX_23/.claude" "$FX_23/docs/factory"
cp "$FACTORY_ROOT/.claude/settings.factory.json" "$FACTORY_ROOT/.claude/settings.project.json" "$FX_23/.claude/"
cp "$FACTORY_ROOT/docs/factory/gitignore.factory" "$FX_23/docs/factory/"
cp "$FACTORY_ROOT/.gitignore.project" "$FX_23/"
FACTORY_DIR="$FX_23" bash "$FACTORY_ROOT/scripts/factory-sync.sh" --compose >/dev/null 2>&1
cmp -s "$FX_23/.claude/settings.json" "$FACTORY_ROOT/.claude/settings.json"
assert_exit 0 "$?" "#431 AK-E3 (verschoben): settings.json byte-identisch zur Zusammensetzung der echten Fragmente"
cmp -s "$FX_23/.gitignore" "$FACTORY_ROOT/.gitignore"
assert_exit 0 "$?" "#431 AK-E3 (verschoben): .gitignore byte-identisch zur Zusammensetzung der echten Fragmente"
rm -rf "$FX_23"
# Guard (E8): das Factory-Repo trackt kein factory.lock – sonst wäre das Integritäts-Gate hier kein No-op mehr
git -C "$FACTORY_ROOT" ls-files --error-unmatch factory.lock >/dev/null 2>&1
assert_exit 1 "$?" "#23 E8: das Factory-Repo trackt kein factory.lock (Integritäts-Gate bleibt hier ein No-op)"
[ ! -e "$FACTORY_ROOT/factory.lock" ] && [ ! -L "$FACTORY_ROOT/factory.lock" ]
assert_exit 0 "$?" "#23 E8: im Arbeitsbaum des Factory-Repos liegt kein factory.lock"

# ─── Factory-Issue #22 · F-22.5: fehlende gesourcte Lib → rot und laut, nie still ─────────────────────────────────────
# Hängt eine Suite von einer Datei ab, die im Konsumenten fehlt, darf sie nicht mit „command not found" weiterlaufen und
# dabei womöglich grün enden. Beide Suiten werden dazu in einen Baum OHNE die geteilte Lib kopiert und müssen hart
# mit Exit 2 und dem Dateinamen abbrechen.
echo ""
echo "F-22.5 fehlende Helfer-Lib:"
nolib_22() { # $1 = Pfad der Suite relativ zur Repo-Wurzel → Ausgabe der Suite im Baum ohne Lib; Exit-Code durchreichen
  local dir rc; dir="$(mktemp -d)"; mkdir -p "$dir/$(dirname "$1")"
  cp "$FACTORY_ROOT/$1" "$dir/$1"
  env -u FACTORY_SELF_TEST_RUN bash "$dir/$1" 2>&1; rc=$?
  rm -rf "$dir"; return $rc
}
out_22="$(nolib_22 scripts/checks/tests/run-tests.sh)"
assert_exit 2 $? "#22 F-22.5: ausgelieferte Suite ohne assert-helpers.sh → Exit 2"
assert_contains_286 "$out_22" 'assert-helpers.sh' "#22 F-22.5: die Meldung nennt die fehlende Lib"
assert_absent "$out_22" 'command not found' "#22 F-22.5: kein Weiterlaufen mit „command not found“"
out_22="$(nolib_22 scripts/project/tests/run-tests.sh)"
assert_exit 2 $? "#22 F-22.5: Projekt-Suite ohne assert-helpers.sh → Exit 2"
assert_contains_286 "$out_22" 'assert-helpers.sh' "#22 F-22.5: die Meldung der Projekt-Suite nennt die fehlende Lib"

# ─── Factory-Issue #28 AK5: Label-Drift-Guard gegen die echte PROJECT-CONTEXT.md (aus der ausgelieferten Suite herausgelöst) ───
# Vorher prüfte #431 AK-I2 die echten Dateien dieses Repos; die ausgelieferte Suite nutzt jetzt eine Fixture. Der Zustand der
# echten Datei (jedes Label aus labels.aspects_extra beschrieben, keines in der generischen Tabelle) steht hier.
if [ "$HAS_YQ" = 1 ]; then
  drift_28="$(label_drift_431 "$FACTORY_ROOT/factory.defaults.yml" "$FACTORY_ROOT/factory.config.yml" \
    "$FACTORY_ROOT/docs/factory/guidelines/git-workflow.md" "$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md")"
  assert_true "$([ -z "$drift_28" ]; echo $?)" "#28 AK5: Labels aus Defaults + factory.config.yml sind in git-workflow.md bzw. PROJECT-CONTEXT.md beschrieben ${drift_28:+($drift_28)}"
  assert_true "$(grep -qF -- '| Label | Aspekt |' "$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md"; echo $?)" "#28 AK5: PROJECT-CONTEXT.md trägt die Label-Tabelle (Projekt-Labels)"
else
  skip_yq "#28 AK5: Label-Drift-Guard gegen die echte PROJECT-CONTEXT.md"
fi

# ─── Factory-Issue #51: Suite-Gate – ausgelieferte Suite bei reinem Spec-/Task-Diff überspringen ───
# Der Wrapper läuft gegen Wegwerf-Repos (FACTORY_DIR), in denen ein Stub am Pfad der ausgelieferten Suite liegt:
# SUITE_RAN_51 belegt den Start, STUB_RC_51 steuert ihren Exit-Code. Kein echter Suite-Lauf in der Projekt-Suite.
echo ""
echo "#51 Suite-Gate (Skip bei reinem Spec-/Task-Diff):"
GATE_51="$FACTORY_ROOT/scripts/project/checks/factory-suite-gate.sh"
REAL_GIT_51="$(command -v git)"
SKIP_MSG_51='nur Spec-/Task-Dateien geändert'
OUTSIDE_MSG_51='außerhalb von tasks/ und docs/specs/:'
commit_51() { git -C "$1" add -A && git -C "$1" -c user.email=t@t.com -c user.name=t commit -q -m "$2"; }
# mk_gate_repo_51 <dir> – main mit Suite-Stub, src.txt, tasks/old.md und .gitignore (*.log); origin/main als Ref
# auf main (kein Remote nötig); danach Feature-Branch ohne eigene Änderungen.
mk_gate_repo_51() {
  local d="$1"
  mk_feature_repo "$d" main
  mkdir -p "$d/scripts/checks/tests" "$d/tasks"
  printf '#!/usr/bin/env bash\necho SUITE_RAN_51\nexit "${STUB_RC_51:-0}"\n' > "$d/scripts/checks/tests/run-tests.sh"
  printf 'x\n' > "$d/src.txt"; printf 'alt\n' > "$d/tasks/old.md"; printf '*.log\n' > "$d/.gitignore"
  commit_51 "$d" base
  git -C "$d" update-ref refs/remotes/origin/main HEAD
  git -C "$d" checkout -q -b feature/51-fixture
}
# mk_spec_only_51 <dir> – Repo wie oben plus ein Commit nur unter tasks/ und docs/specs/ (Ausgangslage AK1)
mk_spec_only_51() {
  mk_gate_repo_51 "$1"
  mkdir -p "$1/docs/specs"; printf 't\n' > "$1/tasks/task-1.md"; printf 's\n' > "$1/docs/specs/spec-1.md"
  commit_51 "$1" spec
}
# run_gate_51 <dir> [VAR=wert …] – Wrapper gegen das Wegwerf-Repo; Override nur, wenn der Test ihn übergibt.
# FACTORY_IN_SELFTEST_CONTAINER=1 = Direktmodus: #51 prüft die Skip-Regel, nicht die Docker-Weiche (Factory-Issue #55).
run_gate_51() { local d="$1"; shift; (cd "$d" && env -u FACTORY_FORCE_FULL_SUITE FACTORY_IN_SELFTEST_CONTAINER=1 FACTORY_DIR="$d" "$@" bash "$GATE_51" 2>&1); }

# AK1: nur tasks/ + docs/specs/ → kein Suite-Start, Exit 0, Grund in der Ausgabe
d_51="$(mktemp -d)"; mk_spec_only_51 "$d_51"
out_51="$(run_gate_51 "$d_51")"; rc_51=$?
assert_exit 0 "$rc_51" "#51 AK1: reiner Spec-/Task-Diff → Exit 0"
assert_absent "$out_51" SUITE_RAN_51 "#51 AK1: die ausgelieferte Suite startet nicht"
assert_contains_286 "$out_51" "übersprungen" "#51 AK1: die Ausgabe nennt den Skip"
assert_contains_286 "$out_51" "$SKIP_MSG_51" "#51 AK1: die Ausgabe nennt den Grund (nur Spec-/Task-Dateien)"
# Gegenprobe: ignorierte Dateien zählen nicht (--exclude-standard) – Skip bleibt
printf 'l\n' > "$d_51/debug.log"
out_51="$(run_gate_51 "$d_51")"
assert_absent "$out_51" SUITE_RAN_51 "#51 AK3: ignorierte Datei (*.log) zählt nicht zur Änderungsmenge – Skip bleibt"

# AK5: Override erzwingt den vollen Lauf trotz AK1-Lage
out_51="$(run_gate_51 "$d_51" FACTORY_FORCE_FULL_SUITE=1)"
assert_contains_286 "$out_51" SUITE_RAN_51 "#51 AK5: FACTORY_FORCE_FULL_SUITE=1 → Suite läuft"
assert_contains_286 "$out_51" "Override FACTORY_FORCE_FULL_SUITE" "#51 AK5: die Ausgabe nennt den Override als Grund"
rm -rf "$d_51"

# AK2: Datei außerhalb → voller Lauf, Exit-Code der Suite unverändert (grün und rot)
d_51="$(mktemp -d)"; mk_spec_only_51 "$d_51"
printf 'y\n' > "$d_51/code.sh"; commit_51 "$d_51" code
out_51="$(run_gate_51 "$d_51")"; rc_51=$?
assert_contains_286 "$out_51" SUITE_RAN_51 "#51 AK2: Datei außerhalb der erlaubten Pfade → Suite läuft"
assert_contains_286 "$out_51" "$OUTSIDE_MSG_51 code.sh" "#51 AK2: die Ausgabe nennt die Datei außerhalb als Grund"
assert_exit 0 "$rc_51" "#51 AK2: grüne Suite → Exit 0 durchgereicht"
out_51="$(run_gate_51 "$d_51" STUB_RC_51=3)"; rc_51=$?
assert_exit 3 "$rc_51" "#51 AK2: rote Suite (Exit 3) → Exit 3 unverändert durchgereicht"
rm -rf "$d_51"

# AK3: uncommittet (unstaged, staged) und untracked außerhalb zählen mit
for case_51 in untracked unstaged staged; do
  d_51="$(mktemp -d)"; mk_spec_only_51 "$d_51"
  case "$case_51" in
    untracked) printf 'n\n' > "$d_51/neu.txt" ;;
    unstaged)  printf 'geändert\n' > "$d_51/src.txt" ;;
    staged)    printf 'geändert\n' > "$d_51/src.txt"; git -C "$d_51" add src.txt ;;
  esac
  out_51="$(run_gate_51 "$d_51")"
  assert_contains_286 "$out_51" SUITE_RAN_51 "#51 AK3: $case_51 Datei außerhalb bei committet reinem Spec-/Task-Diff → Suite läuft"
  assert_contains_286 "$out_51" "$OUTSIDE_MSG_51" "#51 AK3: $case_51 – Grund ist die Datei außerhalb"
  rm -rf "$d_51"
done

# AK4: Umbenennung über die Pfadgrenze, in beide Richtungen
for case_51 in hinein heraus; do
  d_51="$(mktemp -d)"; mk_gate_repo_51 "$d_51"
  if [ "$case_51" = hinein ]; then git -C "$d_51" mv src.txt tasks/src.txt; else git -C "$d_51" mv tasks/old.md old.md; fi
  commit_51 "$d_51" "mv $case_51"
  out_51="$(run_gate_51 "$d_51")"
  assert_contains_286 "$out_51" SUITE_RAN_51 "#51 AK4: Umbenennung $case_51 (tasks/ ↔ außerhalb) → Suite läuft"
  assert_contains_286 "$out_51" "$OUTSIDE_MSG_51" "#51 AK4: Umbenennung $case_51 – Grund ist der Pfad außerhalb"
  rm -rf "$d_51"
done

# F1: origin/main fehlt → voller Lauf mit Grund
d_51="$(mktemp -d)"; mk_spec_only_51 "$d_51"
git -C "$d_51" update-ref -d refs/remotes/origin/main
out_51="$(run_gate_51 "$d_51")"
assert_contains_286 "$out_51" SUITE_RAN_51 "#51 F1: origin/main fehlt → Suite läuft"
assert_contains_286 "$out_51" "Merge-Base mit origin/main nicht bestimmbar" "#51 F1: die Ausgabe nennt die fehlende Merge-Base"
rm -rf "$d_51"
# F1/F3: gar kein Git-Repo → voller Lauf (Merge-Base-Pfad greift zuerst)
d_51="$(mktemp -d)"; mkdir -p "$d_51/scripts/checks/tests"
printf '#!/usr/bin/env bash\necho SUITE_RAN_51\n' > "$d_51/scripts/checks/tests/run-tests.sh"
out_51="$(run_gate_51 "$d_51" GIT_CEILING_DIRECTORIES="$(dirname "$d_51")")"
assert_contains_286 "$out_51" SUITE_RAN_51 "#51 F1/F3: kein Git-Repo → Suite läuft"
assert_contains_286 "$out_51" "Merge-Base mit origin/main nicht bestimmbar" "#51 F1/F3: kein Git-Repo – es greift der Merge-Base-Pfad"
rm -rf "$d_51"

# F2: leere Änderungsmenge (HEAD = origin/main) → voller Lauf
d_51="$(mktemp -d)"; mk_gate_repo_51 "$d_51"
out_51="$(run_gate_51 "$d_51")"
assert_contains_286 "$out_51" SUITE_RAN_51 "#51 F2: leere Änderungsmenge → Suite läuft"
assert_contains_286 "$out_51" "leere Änderungsmenge" "#51 F2: die Ausgabe nennt die leere Änderungsmenge"
rm -rf "$d_51"

# F3: jeder Git-Befehl der Änderungsmenge scheitert einzeln (Stub im PATH bricht die Messung, nicht den Input)
# Der Stub scheitert, wenn die Argumentzeile auf das Glob-Muster FAIL_GIT_51 passt, sonst ruft er das echte git.
# Je Muster genau ein Aufruf: committeter diff (Basis-SHA hinter --no-renames), Working-Tree-diff (HEAD dahinter),
# ls-files (--others) – die Meldung muss den jeweiligen Schritt nennen, nie einen Skip.
bin_51="$(mktemp -d)"
cat > "$bin_51/git" <<EOF
#!/usr/bin/env bash
case "\$*" in *\$FAIL_GIT_51*) echo "git-stub: scheitert" >&2; exit 128 ;; esac
exec "$REAL_GIT_51" "\$@"
EOF
chmod +x "$bin_51/git"
for case_51 in "--no-renames [0-9a-f]*HEAD|git diff (committet)" "--no-renames HEAD|git diff (Working Tree)" "--others|git ls-files (untracked)"; do
  fail_51="${case_51%%|*}"; step_51="${case_51#*|}"
  d_51="$(mktemp -d)"; mk_spec_only_51 "$d_51"
  out_51="$(run_gate_51 "$d_51" PATH="$bin_51:$PATH" FAIL_GIT_51="$fail_51")"
  assert_contains_286 "$out_51" SUITE_RAN_51 "#51 F3: $step_51 scheitert → Suite läuft"
  assert_contains_286 "$out_51" "Git-Fehler bei $step_51" "#51 F3: die Ausgabe nennt den gescheiterten Schritt ($step_51)"
  assert_absent "$out_51" "übersprungen" "#51 F3: $step_51 – ein Fehler wird nie als Skip gelesen"
  rm -rf "$d_51"
done
rm -rf "$bin_51"

# F4: Sonderzeichen – Zeilenumbruch/Leerzeichen in tasks/ bleibt erlaubt, Leerzeichen-Pfad außerhalb nicht
d_51="$(mktemp -d)"; mk_gate_repo_51 "$d_51"
printf 't\n' > "$d_51/tasks/a b"$'\n'"c.md"; commit_51 "$d_51" sonderzeichen
out_51="$(run_gate_51 "$d_51")"
assert_absent "$out_51" SUITE_RAN_51 "#51 F4: Datei mit Leerzeichen und Zeilenumbruch unter tasks/ → Skip (NUL-getrennt gelesen)"
printf 'x\n' > "$d_51/my tasks"; out_51="$(run_gate_51 "$d_51")"
assert_contains_286 "$out_51" SUITE_RAN_51 "#51 F4: Datei 'my tasks' außerhalb → Suite läuft"
rm -rf "$d_51"

# F5: Präfix-Verwechslung – tasks-old/ und docs/specs-archive/ sind nicht erlaubt
for p_51 in tasks-old/x.md docs/specs-archive/x.md; do
  d_51="$(mktemp -d)"; mk_gate_repo_51 "$d_51"
  mkdir -p "$d_51/$(dirname "$p_51")"; printf 'x\n' > "$d_51/$p_51"; commit_51 "$d_51" praefix
  out_51="$(run_gate_51 "$d_51")"
  assert_contains_286 "$out_51" SUITE_RAN_51 "#51 F5: $p_51 zählt nicht als erlaubt → Suite läuft"
  assert_contains_286 "$out_51" "$OUTSIDE_MSG_51 $p_51" "#51 F5: die Ausgabe nennt $p_51"
  rm -rf "$d_51"
done

# AK6 (Verhalten): Wrapper im echten pre-push-Hook eines Worktrees – dort exportiert Git GIT_DIR u. a.; der Hook ist ein
# Einzeiler (geprüft wird der Git-Hook-Kontext, nicht pre-push.sh). Bare-Remote liefert ein echtes origin/main.
r_51="$(mktemp -d)"; mkdir -p "$r_51/main"; mk_gate_repo_51 "$r_51/main"
git init -q --bare "$r_51/origin.git"
git -C "$r_51/main" remote add origin "$r_51/origin.git"
git -C "$r_51/main" push -q origin main && git -C "$r_51/main" fetch -q origin
mkdir -p "$r_51/hooks"
printf '#!/usr/bin/env bash\nFACTORY_DIR="$PWD" exec bash "%s"\n' "$GATE_51" > "$r_51/hooks/pre-push"; chmod +x "$r_51/hooks/pre-push"
git -C "$r_51/main" config core.hooksPath "$r_51/hooks"
git -C "$r_51/main" worktree add -q -b feature/51-wt "$r_51/wt"
wt_51="$r_51/wt"
push_51() { (cd "$wt_51" && env -u FACTORY_FORCE_FULL_SUITE FACTORY_IN_SELFTEST_CONTAINER=1 git push origin feature/51-wt 2>&1); }
printf 't\n' > "$wt_51/tasks/task-wt.md"; commit_51 "$wt_51" "wt spec"
out_51="$(push_51)"; rc_51=$?
assert_exit 0 "$rc_51" "#51 AK6: Push eines reinen Task-Commits aus einem Worktree gelingt"
assert_contains_286 "$out_51" "$SKIP_MSG_51" "#51 AK6: pre-push-Hook im Worktree → Skip-Meldung"
assert_absent "$out_51" SUITE_RAN_51 "#51 AK6: pre-push-Hook im Worktree → die Suite startet nicht"
printf 'u\n' > "$wt_51/neu-wt.txt"; printf 't2\n' > "$wt_51/tasks/task-wt2.md"; git -C "$wt_51" add tasks
git -C "$wt_51" -c user.email=t@t.com -c user.name=t commit -q -m "wt spec 2"
out_51="$(push_51)"; rc_51=$?
assert_exit 0 "$rc_51" "#51 AK6: Push mit grüner Suite-Attrappe im Worktree-Hook gelingt (Exit der Suite durchgereicht)"
assert_contains_286 "$out_51" SUITE_RAN_51 "#51 AK6: untracked Datei außerhalb im Worktree → Suite läuft im Hook"
assert_contains_286 "$out_51" "$OUTSIDE_MSG_51 neu-wt.txt" "#51 AK6: Hook im Worktree – Grund ist die Datei außerhalb"
unset -f push_51; rm -rf "$r_51"

# AK6: pre-push.sh und run-pipeline.sh lösen commands.test über dieselbe gate_command-Funktion auf → beide erhalten den Wrapper
if [ "$HAS_YQ" = 1 ]; then
  cmd_51="$(env -u FACTORY_TEST_COMMAND bash -c 'FACTORY_DIR="$1"; source "$1/scripts/lib/gate-config.sh"; gate_command test required' _ "$FACTORY_ROOT")"
  assert_true "$([ "$cmd_51" = "bash scripts/project/checks/factory-suite-gate.sh" ]; echo $?)" "#51 AK6: gate_command test liefert den Suite-Gate-Wrapper (Ist: $cmd_51)"
  assert_true "$(grep -qF -- 'TEST_COMMAND="$(gate_command test required)"' "$CHECKS_DIR/pre-push.sh"; echo $?)" "#51 AK6: pre-push.sh löst das Test-Kommando über gate_command auf"
  assert_true "$(grep -qF -- 'TEST_CMD="$(gate_command test required)"' "$SCRIPTS_DIR/run-pipeline.sh"; echo $?)" "#51 AK6: run-pipeline.sh löst das Test-Kommando über gate_command auf"
else
  skip_yq "#51 AK6"
fi
# Der Wrapper startet die ausgelieferte Suite per exec (Exit-Code unverändert, AK2)
assert_true "$(grep -qF -- 'exec bash "$SUITE"' "$GATE_51"; echo $?)" "#51 AK2: der Wrapper startet die Suite per exec"

# ─── Factory-Issue #55: beide Suiten lokal im Linux-Container (Gate, pre-push.d, preflight.d, Image) ───
# Alle Läufe gegen Wegwerf-Repos mit Suite-Attrappen und einem Stub-`docker` (Naht FACTORY_DOCKER_CMD) – keine echte VM.
# Der Stub spielt den Container nach: `docker run` führt das übergebene Kommando mit leerer Umgebung (wie das Image),
# eigenem HOME und der tar-Übertragung auf stdin aus; so laufen Entpacken, Snapshot-Commit und Hook-Installation echt.
echo ""
echo "#55 Suiten im Linux-Container:"
GATE_55="$FACTORY_ROOT/scripts/project/checks/factory-suite-gate.sh"
HOOK_55="$FACTORY_ROOT/scripts/project/checks/pre-push.d/10-project-tests.sh"
PREFLIGHT_55="$FACTORY_ROOT/scripts/project/checks/preflight.d/10-docker-env.sh"
LIB_55="$FACTORY_ROOT/scripts/project/lib/selftest-container.sh"
DOCKERFILE_55="$FACTORY_ROOT/scripts/project/container/Dockerfile"
REAL_TAR_55="$(command -v tar)"

# Zeitgrenze je Stub-`docker info` in allen #55-Tests. 3 s statt 1 s: unter Last (Prozessstart-Prüfung auf macOS) braucht
# schon der Start des Stubs über 1 s – sonst gälte Docker als „stopped" und die Container-Tests würden aus dem falschen
# Grund rot. Der Hang-Test bleibt scharf: der hängende Stub blockiert STUB_HANG_SECONDS_55, weit über der Grenze.
STUB_DOCKER_INFO_TIMEOUT_55=3
STUB_HANG_SECONDS_55=30
# Puffer auf eine Zeitgrenze für Prozessstarts der Skripte unter Last; die Prüfgrenzen bleiben unter STUB_HANG_SECONDS_55.
TIMING_SLACK_55=6

# mk_stub_docker_55 <dir> – Stub-docker unter <dir>/docker; Zustand in <dir>/state (running|stopped|denied|hang),
# Aufrufe in <dir>/log, gebaute Images als Dateien unter <dir>/images/, Schalter-Dateien build-fail, run-fail, slow.
# Nur Builtins je Aufruf (Lesson „Fake-Werkzeuge nur mit Builtins"); `run` ersetzt sich per exec durch den „Container".
# Bei slow meldet `run` den Start über den FIFO <dir>/run-started und wartet auf eine Zeile in <dir>/release.
mk_stub_docker_55() {
  mkdir -p "$1/images"
  mkfifo "$1/run-started" "$1/release" "$1/hang"
  printf '#!/usr/bin/env bash\nHANG_SECONDS=%s\n' "$STUB_HANG_SECONDS_55" > "$1/docker"
  cat >> "$1/docker" <<'STUB'
d="${BASH_SOURCE[0]%/*}"
printf '%s\n' "$*" >> "$d/log"
state=""; [ -e "$d/state" ] && read -r state < "$d/state"
case "$1" in
  info)
    case "$state" in
      running) exit 0 ;;
      hang) read -r -t "$HANG_SECONDS" _ <> "$d/hang"; exit 0 ;;
      denied) echo "permission denied while trying to connect to the Docker daemon socket" >&2; exit 1 ;;
      *) echo "Cannot connect to the Docker daemon" >&2; exit 1 ;;
    esac ;;
  image) ref="$3"; [ -e "$d/images/${ref//[\/:]/_}" ]; exit $? ;;
  build)
    [ -e "$d/build-fail" ] && { echo "stub: build kaputt" >&2; exit 1; }
    ref=""; while [ $# -gt 1 ]; do [ "$1" = -t ] && ref="$2"; shift; done
    shopt -s nullglob dotglob; : > "$d/build-ctx"
    for f in "$1"/*; do printf '%s\n' "${f##*/}" >> "$d/build-ctx"; done
    : > "$d/images/${ref//[\/:]/_}"; exit 0 ;;
  run)
    [ -e "$d/run-fail" ] && { echo "stub: container start kaputt" >&2; exit 125; }
    shift
    while [ $# -gt 0 ]; do case "$1" in --name) shift 2 ;; -*) shift ;; *) break ;; esac; done
    shift
    if [ -e "$d/slow" ]; then
      printf 'gestartet\n' > "$d/run-started"
      read -r -t 60 _ <> "$d/release"
    fi
    # HOME existiert noch nicht: das Container-Skript legt "$HOME/work" mit mkdir -p an (eindeutig je Lauf, parallel-fest)
    exec env -i HOME="$d/home-$$-$RANDOM" PATH="$PATH" FACTORY_IN_SELFTEST_CONTAINER=1 GIT_CONFIG_GLOBAL=/dev/null \
      GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=s GIT_AUTHOR_EMAIL=s@s GIT_COMMITTER_NAME=s GIT_COMMITTER_EMAIL=s@s "$@" ;;
  rm) exit 0 ;;
esac
exit 0
STUB
  chmod +x "$1/docker"
}

# mk_repo_55 <dir> – Fixture-Repo: Suite-Attrappen, Hook-Installer-Attrappe, Image-Definition; origin/main = main;
# Feature-Branch mit einer Änderung außerhalb von tasks/ (voller Lauf nach #51). Die Suite-Attrappe meldet Ort, Hooks
# und Branch, schreibt in ihr Arbeitsverzeichnis (AK-A5) und ist rot, sobald eine Datei genau die Zeile rot-55 trägt.
mk_repo_55() {
  local d="$1"
  mk_feature_repo "$d" main
  mkdir -p "$d/scripts/checks/tests" "$d/scripts/project/tests" "$d/scripts/project/container" "$d/tasks"
  cat > "$d/scripts/checks/tests/run-tests.sh" <<'SUITE'
#!/usr/bin/env bash
echo "SUITE_RAN_55 ort=${FACTORY_IN_SELFTEST_CONTAINER:-host} hooks=$([ -e .hooks-55 ] && echo ja || echo nein) branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)"
: > suite-schrieb-55.txt
if grep -rqsx 'rot-55' --exclude-dir=.git . ; then echo SUITE_ROT_55; exit 1; fi
exit "$(cat stub-rc-55 2>/dev/null || echo 0)"
SUITE
  printf '#!/usr/bin/env bash\necho "PROJECT_SUITE_RAN_55 ort=${FACTORY_IN_SELFTEST_CONTAINER:-host}"\nexit "$(cat stub-rc-55 2>/dev/null || echo 0)"\n' \
    > "$d/scripts/project/tests/run-tests.sh"
  printf '#!/usr/bin/env bash\n: > .hooks-55\n' > "$d/scripts/install-hooks.sh"
  printf 'FROM scratch\n' > "$d/scripts/project/container/Dockerfile"
  printf '#!/usr/bin/env bash\n' > "$d/scripts/install-yq.sh"
  printf 'alt\n' > "$d/tasks/old.md"; printf '*.log\n' > "$d/.gitignore"
  commit_51 "$d" base
  git -C "$d" update-ref refs/remotes/origin/main HEAD
  git -C "$d" checkout -q -b feature/55-fixture
  printf 'code\n' > "$d/code.sh"; commit_51 "$d" code
}
# run_55 <skript> <repo> <stub-dir> [VAR=wert …] – Skript gegen die Fixture; Direktmodus-Marker und Override entfernt,
# damit die Docker-Weiche geprüft wird, egal wo die Projekt-Suite selbst läuft (Host, Container, CI).
run_55() {
  local script="$1" d="$2" s="$3"; shift 3
  (cd "$d" && env -u CI -u FACTORY_IN_SELFTEST_CONTAINER -u FACTORY_SELF_TEST_RUN -u FACTORY_FORCE_FULL_SUITE \
    FACTORY_DIR="$d" FACTORY_DOCKER_CMD="$s/docker" FACTORY_DOCKER_INFO_TIMEOUT="$STUB_DOCKER_INFO_TIMEOUT_55" "$@" \
    bash "$script" 2>&1)
}
calls_55() { grep -c "^$2" "$1/log" 2>/dev/null; }   # calls_55 <stub-dir> <unterbefehl> → Zahl der Aufrufe

r_55="$(mktemp -d)"; d_55="$r_55/repo"; s_55="$r_55/stub"; mkdir -p "$d_55"; mk_repo_55 "$d_55"; mk_stub_docker_55 "$s_55"
echo running > "$s_55/state"

# AK-A2/B3/A6/A4: erster Lauf baut das Image, die Suite läuft im Container auf dem Snapshot des Branches, mit Hooks
out_55="$(run_55 "$GATE_55" "$d_55" "$s_55")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-A2: Docker läuft → Gate grün, wenn die Suite im Container grün ist"
assert_contains_286 "$out_55" 'SUITE_RAN_55 ort=1 ' "#55 AK-A2: die ausgelieferte Suite läuft im Container, nicht auf dem Host"
assert_contains_286 "$out_55" 'hooks=ja' "#55 AK-A6: im Container sind vor der Suite die Hooks über scripts/install-hooks.sh installiert"
assert_contains_286 "$out_55" 'branch=feature/55-fixture' "#55 AK-A4: der Snapshot im Container trägt den Branchnamen des Arbeitsstands"
assert_true "$([ "$(calls_55 "$s_55" build)" = 1 ]; echo $?)" "#55 AK-B4: fehlendes Image → genau ein Neubau"
assert_true "$([ "$(tr '\n' ' ' < "$s_55/build-ctx")" = "Dockerfile install-yq.sh " ]; echo $?)" "#55 AK-B2: Build-Kontext enthält nur Dockerfile und install-yq.sh (Ist: $(tr '\n' ' ' < "$s_55/build-ctx" 2>/dev/null))"
run_line_55="$(grep '^run ' "$s_55/log" | head -1)"
assert_contains_286 "$run_line_55" '--rm' "#55 Strg-C/Aufräumen: der Container wird mit --rm gestartet"
assert_contains_286 "$run_line_55" '--init' "#55 Strg-C: der Container läuft mit --init (Signale erreichen die Suite)"
assert_absent "$run_line_55" '--privileged' "#55 AK-B5: kein --privileged"
assert_true "$(grep_in "$run_line_55" -qE '(^| )(-v|--volume|--mount)( |=)'; [ $? -ne 0 ]; echo $?)" "#55 AK-A5: kein Bind-Mount vom Host (Kopie über stdin)"
assert_true "$([ ! -e "$d_55/suite-schrieb-55.txt" ] && [ ! -e "$d_55/.hooks-55" ]; echo $?)" "#55 AK-A5: der Lauf ändert keine Datei des Host-Worktrees"
assert_true "$([ -z "$(git -C "$d_55" status --porcelain)" ]; echo $?)" "#55 AK-A5: der Host-Worktree bleibt sauber (git status leer)"

# AK-B3: zweiter Lauf mit unveränderter Definition baut nicht neu
run_55 "$GATE_55" "$d_55" "$s_55" > /dev/null
assert_true "$([ "$(calls_55 "$s_55" build)" = 1 ]; echo $?)" "#55 AK-B3: vorhandenes Image mit unveränderter Definition → kein Neubau"
# AK-B4: geänderte Definition (Dockerfile bzw. install-yq.sh) → Neubau mit neuem Tag, danach verwendet
printf 'FROM scratch\n# geändert\n' > "$d_55/scripts/project/container/Dockerfile"
run_55 "$GATE_55" "$d_55" "$s_55" > /dev/null
assert_true "$([ "$(calls_55 "$s_55" build)" = 2 ]; echo $?)" "#55 AK-B4: geändertes Dockerfile → Neubau"
printf '#!/usr/bin/env bash\n# geändert\n' > "$d_55/scripts/install-yq.sh"
run_55 "$GATE_55" "$d_55" "$s_55" > /dev/null
assert_true "$([ "$(calls_55 "$s_55" build)" = 3 ]; echo $?)" "#55 AK-B4: geändertes install-yq.sh → Neubau"
img_55="$(grep '^build ' "$s_55/log" | tail -1 | grep -oE 'factory-selftest:[0-9a-f]+')"
assert_contains_286 "$(grep '^run ' "$s_55/log" | tail -1)" "$img_55 " "#55 AK-B4: das neu gebaute Image wird danach verwendet"
assert_true "$(grep_in "$img_55" -qxE 'factory-selftest:[0-9a-f]{12}'; echo $?)" "#55 AK-B3: Image-Tag ist ein Inhalts-Hash der Definition (Ist: $img_55)"
git -C "$d_55" checkout -q -- scripts

# AK-A4: staged, unstaged und untracked Änderung je für sich rot; ignorierte Datei kommt nicht in den Container
for case_55 in staged unstaged untracked; do
  case "$case_55" in
    staged)    printf 'rot-55\n' > "$d_55/code.sh"; git -C "$d_55" add code.sh ;;
    unstaged)  printf 'rot-55\n' > "$d_55/code.sh" ;;
    untracked) printf 'rot-55\n' > "$d_55/neu-55.txt" ;;
  esac
  out_55="$(run_55 "$GATE_55" "$d_55" "$s_55")"; rc_55=$?
  assert_exit 1 "$rc_55" "#55 AK-A4/A7: $case_55 Änderung, die die Suite rot macht → Gate rot"
  assert_contains_286 "$out_55" SUITE_ROT_55 "#55 AK-A4: $case_55 Änderung kommt im Container an"
  git -C "$d_55" reset -q --hard; rm -f "$d_55/neu-55.txt"
done
printf 'rot-55\n' > "$d_55/debug.log"
out_55="$(run_55 "$GATE_55" "$d_55" "$s_55")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-A4: ignorierte Datei (*.log) kommt nicht in den Container"
rm -f "$d_55/debug.log"
# Fehlerszenario: Dateinamen mit Leerzeichen und Nicht-ASCII kommen unverändert an
printf 'rot-55\n' > "$d_55/mit leer ä-55.txt"
out_55="$(run_55 "$GATE_55" "$d_55" "$s_55")"; rc_55=$?
assert_exit 1 "$rc_55" "#55 Fehlerszenario: Datei 'mit leer ä-55.txt' kommt unverändert in den Container"
rm -f "$d_55/mit leer ä-55.txt"
# Gelöschte, noch getrackte Datei: fehlt im Container, statt den Lauf zu brechen
rm -f "$d_55/tasks/old.md"
out_55="$(run_55 "$GATE_55" "$d_55" "$s_55")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-A4: eine im Worktree gelöschte getrackte Datei bricht die Übertragung nicht"
git -C "$d_55" checkout -q -- tasks/old.md

# AK-A7: Exit-Code der Suite unverändert durchgereicht
printf '3\n' > "$d_55/stub-rc-55"
run_55 "$GATE_55" "$d_55" "$s_55" > /dev/null; rc_55=$?
assert_exit 3 "$rc_55" "#55 AK-A7: Suite endet im Container mit 3 → Gate endet mit 3"
rm -f "$d_55/stub-rc-55"

# AK-A8: Docker läuft, aber Image-Bau, Container-Start oder Kopieren scheitern → rot mit Schritt
rm -f "$s_55"/images/*; : > "$s_55/build-fail"
out_55="$(run_55 "$GATE_55" "$d_55" "$s_55")"; rc_55=$?
assert_true "$([ "$rc_55" -ne 0 ]; echo $?)" "#55 AK-A8: Image-Bau scheitert → Gate rot (Exit $rc_55)"
assert_contains_286 "$out_55" 'Image-Bau' "#55 AK-A8: die Meldung nennt den Image-Bau"
assert_absent "$out_55" 'SUITE_RAN_55' "#55 AK-A8: nach gescheitertem Bau startet keine Suite"
rm -f "$s_55/build-fail"; : > "$s_55/run-fail"
out_55="$(run_55 "$GATE_55" "$d_55" "$s_55")"; rc_55=$?
assert_true "$([ "$rc_55" -ne 0 ]; echo $?)" "#55 AK-A8: Container-Start scheitert → Gate rot (Exit $rc_55)"
assert_contains_286 "$out_55" 'Container-Start' "#55 AK-A8: die Meldung nennt den Container-Start"
rm -f "$s_55/run-fail"
bin_55="$r_55/bin"; mkdir -p "$bin_55"
printf '#!/usr/bin/env bash\ncase " $* " in *" -cf "*) echo "tar-stub: kaputt" >&2; exit 2 ;; esac\nexec "%s" "$@"\n' "$REAL_TAR_55" > "$bin_55/tar"
chmod +x "$bin_55/tar"
out_55="$(run_55 "$GATE_55" "$d_55" "$s_55" PATH="$bin_55:$PATH")"; rc_55=$?
assert_true "$([ "$rc_55" -ne 0 ]; echo $?)" "#55 AK-A8: Kopieren des Arbeitsstands scheitert → Gate rot (Exit $rc_55)"
assert_contains_286 "$out_55" 'Kopieren des Arbeitsstands' "#55 AK-A8: die Meldung nennt das Kopieren des Arbeitsstands"

# AK-C1/C2: Docker fehlt, läuft nicht, verweigert den Socket oder hängt → Warnung, Exit 0, keine Suite, keine Frage
tty_55="$r_55/tty"
for state_55 in fehlt stopped denied hang; do
  : > "$s_55/log"; printf 'j\n' > "$tty_55"; rm -f "$r_55/gestartet"
  if [ "$state_55" = fehlt ]; then
    start_55=$SECONDS; out_55="$(run_55 "$GATE_55" "$d_55" "$s_55" FACTORY_DOCKER_CMD="$r_55/kein-docker" FACTORY_TTY="$tty_55" \
      FACTORY_DOCKER_START_COMMAND="touch $r_55/gestartet")"; rc_55=$?
  else
    echo "$state_55" > "$s_55/state"
    start_55=$SECONDS; out_55="$(run_55 "$GATE_55" "$d_55" "$s_55" FACTORY_TTY="$tty_55" FACTORY_DOCKER_START_COMMAND="touch $r_55/gestartet")"; rc_55=$?
  fi
  assert_exit 0 "$rc_55" "#55 AK-C1: Docker $state_55 → Gate Exit 0"
  assert_absent "$out_55" 'SUITE_RAN_55' "#55 AK-C1: Docker $state_55 → die Suite läuft weder im Container noch auf dem Host"
  assert_true "$(grep -qs '^run ' "$s_55/log"; [ $? -ne 0 ]; echo $?)" "#55 AK-C1: Docker $state_55 → kein Container-Start"
  # „Docker starten:" nennt den (hier überschriebenen) Startbefehl; der Default colima start ist unten getrennt belegt
  for phrase_55 in 'lokal NICHT getestet' 'factory-self-test' 'project-self-test' "Docker starten: touch $r_55/gestartet" 'FACTORY_FORCE_FULL_SUITE=1'; do
    assert_contains_286 "$out_55" "$phrase_55" "#55 AK-C1: Docker $state_55 → Warnung nennt '$phrase_55'"
  done
  assert_true "$([ ! -e "$r_55/gestartet" ] && [ "$(cat "$tty_55")" = j ]; echo $?)" "#55 AK-C2: Docker $state_55 → keine Frage, kein Start der Docker-Umgebung"
  hang_limit_55=$((STUB_DOCKER_INFO_TIMEOUT_55 + TIMING_SLACK_55))
  [ "$state_55" = hang ] && assert_true "$([ $((SECONDS - start_55)) -lt "$hang_limit_55" ]; echo $?)" "#55 Fehlerszenario: hängendes docker info bricht nach der Zeitgrenze ab ($((SECONDS - start_55)) s < $hang_limit_55 s)"
done
echo stopped > "$s_55/state"
out_55="$(run_55 "$GATE_55" "$d_55" "$s_55")"
assert_contains_286 "$out_55" 'Docker starten: colima start' "#55 AK-C1: ohne Override nennt die Warnung den Default-Startbefehl colima start"
echo running > "$s_55/state"
# Statischer Guard ergänzt den Verhaltenstest oben (die FACTORY_TTY-Datei bleibt unberührt), mit Gegenbeleg
reads_dev_tty_55() { grep -qsF '/dev/tty' "$@"; }
reads_dev_tty_55 "$GATE_55" "$HOOK_55" "$LIB_55"
assert_exit 1 $? "#55 AK-C2: Gate, Hook und Bibliothek lesen nie /dev/tty"
mut_55="$(mktemp)"; { cat "$LIB_55"; printf 'read -r x < /dev/tty\n'; } > "$mut_55"
reads_dev_tty_55 "$GATE_55" "$HOOK_55" "$mut_55"
assert_exit 0 $? "#55 AK-C2 (Mutation): eine Bibliothek, die /dev/tty liest, macht denselben Guard rot"
rm -f "$mut_55"

# AK-C3: Override → beide Suiten auf dem Host, unabhängig von Docker-Zustand und Änderungsmenge
: > "$s_55/log"
out_55="$(run_55 "$GATE_55" "$d_55" "$s_55" FACTORY_FORCE_FULL_SUITE=1)"; rc_55=$?
assert_contains_286 "$out_55" 'SUITE_RAN_55 ort=host' "#55 AK-C3: Override → ausgelieferte Suite auf dem Host"
assert_contains_286 "$out_55" 'FACTORY_FORCE_FULL_SUITE' "#55 AK-C3: die Ausgabe nennt den Override"
out_55="$(run_55 "$HOOK_55" "$d_55" "$s_55" FACTORY_FORCE_FULL_SUITE=1)"
assert_contains_286 "$out_55" 'PROJECT_SUITE_RAN_55 ort=host' "#55 AK-C3: Override → Projekt-Suite auf dem Host"
assert_true "$([ ! -s "$s_55/log" ]; echo $?)" "#55 AK-C3: Override → keine Docker-Prüfung, kein Container"
printf '3\n' > "$d_55/stub-rc-55"
run_55 "$GATE_55" "$d_55" "$s_55" FACTORY_FORCE_FULL_SUITE=1 > /dev/null; rc_55=$?
assert_exit 3 "$rc_55" "#55 AK-C3: Override → Exit-Code der Suite"
rm -f "$d_55/stub-rc-55"

# AK-A11: in Container, CI oder ausgelieferter Suite kein weiterer Container und keine Docker-Prüfung
for marker_55 in FACTORY_IN_SELFTEST_CONTAINER=1 CI=true FACTORY_SELF_TEST_RUN=1; do
  : > "$s_55/log"
  out_55="$(run_55 "$GATE_55" "$d_55" "$s_55" "$marker_55")"
  assert_contains_286 "$out_55" 'SUITE_RAN_55 ort=' "#55 AK-A11: $marker_55 → Suite läuft direkt"
  assert_true "$([ ! -s "$s_55/log" ]; echo $?)" "#55 AK-A11: $marker_55 → kein docker-Aufruf"
done

# AK-A9: reiner Spec-/Task-Diff → Skip wie bisher, ohne Image-Bau und Container (Docker-Prüfung nur für die Warnung)
d9_55="$r_55/spec"; mkdir -p "$d9_55"; mk_repo_55 "$d9_55"; git -C "$d9_55" reset -q --hard HEAD~1
printf 't\n' > "$d9_55/tasks/task-55.md"; commit_51 "$d9_55" spec
: > "$s_55/log"
out_55="$(run_55 "$GATE_55" "$d9_55" "$s_55")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-A9: reiner Spec-/Task-Diff → Exit 0"
assert_contains_286 "$out_55" 'nur Spec-/Task-Dateien geändert' "#55 AK-A9: Skip-Meldung mit Grund wie bisher"
assert_true "$(grep -qs -e '^run ' -e '^build ' "$s_55/log"; [ $? -ne 0 ]; echo $?)" "#55 AK-A9: Skip ohne Image-Bau und Container-Start"
assert_absent "$out_55" 'lokal NICHT getestet' "#55 AK-A9: Docker läuft → Skip ohne Warnung (die Projekt-Suite läuft im Hook)"
# Review-Runde 1: ohne Docker entfällt auch die Projekt-Suite im Hook, dessen Ausgabe pre-push.sh verschluckt – das Gate warnt
echo stopped > "$s_55/state"
out_55="$(run_55 "$GATE_55" "$d9_55" "$s_55")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-A9/C1: reiner Spec-/Task-Diff ohne Docker → Exit 0"
assert_contains_286 "$out_55" 'Projekt-Suite (pre-push-Hook) lokal NICHT getestet' "#55 AK-C1: reiner Spec-/Task-Diff ohne Docker → das Gate warnt sichtbar, dass die Projekt-Suite entfällt"
out_55="$(run_55 "$GATE_55" "$d9_55" "$s_55" CI=true)"
assert_absent "$out_55" 'lokal NICHT getestet' "#55 AK-A11: reiner Spec-/Task-Diff im Direktmodus → keine Docker-Warnung"
echo running > "$s_55/state"

# Über das echte pre-push.sh (Review-Runde 1): pre-push.sh zeigt die Ausgabe von pre-push.d nur bei Fehlschlag. Sichtbar
# bleiben muss trotzdem, dass ohne Docker die Projekt-Suite entfällt – bei reinem Spec-/Task-Diff und bei Code-Diff.
# Gate, Hook, Bibliothek und pre-push.sh liegen als committete Kopien in der Fixture, damit sie nicht als Änderung zählen.
dpp_55="$r_55/prepush"; mkdir -p "$dpp_55"; mk_repo_55 "$dpp_55"; git -C "$dpp_55" reset -q --hard HEAD~1
for f_55 in scripts/checks/pre-push.sh scripts/lib/gate-config.sh factory.defaults.yml scripts/project/lib/selftest-container.sh \
    scripts/project/checks/factory-suite-gate.sh scripts/project/checks/pre-push.d/10-project-tests.sh; do
  mkdir -p "$dpp_55/$(dirname "$f_55")"; cp -p "$FACTORY_ROOT/$f_55" "$dpp_55/$f_55"
done
commit_51 "$dpp_55" gates; git -C "$dpp_55" update-ref refs/remotes/origin/main HEAD
printf 't\n' > "$dpp_55/tasks/task-55.md"; commit_51 "$dpp_55" spec
# prepush_55 [VAR=wert …] – pre-push.sh der Fixture mit dem Gate als commands.test; Typecheck neutral, Format aus
prepush_55() {
  run_55 "$dpp_55/scripts/checks/pre-push.sh" "$dpp_55" "$s_55" FACTORY_TEST_COMMAND="bash scripts/project/checks/factory-suite-gate.sh" \
    FACTORY_TYPECHECK_COMMAND=true FACTORY_FORMAT_COMMAND= "$@"
}
echo stopped > "$s_55/state"
out_55="$(prepush_55)"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-C1 (pre-push.sh): reiner Spec-/Task-Diff ohne Docker → Push nicht blockiert"
assert_contains_286 "$out_55" 'Projekt-Suite (pre-push-Hook) lokal NICHT getestet' "#55 AK-C1 (pre-push.sh): reiner Spec-/Task-Diff ohne Docker → Warnung zur Projekt-Suite sichtbar"
printf 'code\n' > "$dpp_55/code.sh"; commit_51 "$dpp_55" code
out_55="$(prepush_55)"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-C1 (pre-push.sh): Code-Diff ohne Docker → Push nicht blockiert"
assert_contains_286 "$out_55" 'die Projekt-Suite im pre-push-Hook entfällt ebenso' "#55 AK-C1 (pre-push.sh): Code-Diff ohne Docker → Warnung nennt auch die Projekt-Suite"
echo running > "$s_55/state"; : > "$s_55/log"
out_55="$(prepush_55)"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-A2 (pre-push.sh): Docker läuft → Push grün bei grünen Suiten im Container"
assert_absent "$out_55" 'lokal NICHT getestet' "#55 AK-A2 (pre-push.sh): Docker läuft → keine Warnung"
assert_true "$([ "$(grep -c '^run ' "$s_55/log")" = 2 ]; echo $?)" "#55 AK-A2 (pre-push.sh): je Push genau zwei Container-Läufe (ausgelieferte Suite und Projekt-Suite)"

# pre-push.d/10-project-tests.sh: gleiche Weiche ohne #51-Regel (AK-A2: Projekt-Suite je Push genau einmal, im Container)
out_55="$(run_55 "$HOOK_55" "$d9_55" "$s_55")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-A2: Hook grün bei grüner Projekt-Suite im Container"
assert_contains_286 "$out_55" 'PROJECT_SUITE_RAN_55 ort=1' "#55 AK-A2: Projekt-Suite läuft im Container – auch bei reinem Spec-/Task-Diff (keine #51-Regel)"
assert_true "$([ "$(grep -c 'PROJECT_SUITE_RAN_55' <<< "$out_55")" = 1 ]; echo $?)" "#55 AK-A2: Projekt-Suite läuft je Hook-Aufruf genau einmal"
printf '1\n' > "$d9_55/stub-rc-55"
run_55 "$HOOK_55" "$d9_55" "$s_55" > /dev/null; rc_55=$?
assert_exit 1 "$rc_55" "#55 AK-A7: rote Projekt-Suite im Container → Hook rot"
rm -f "$d9_55/stub-rc-55"
echo stopped > "$s_55/state"; : > "$s_55/log"
out_55="$(run_55 "$HOOK_55" "$d9_55" "$s_55")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-C1: Hook ohne laufendes Docker → Exit 0"
assert_absent "$out_55" 'PROJECT_SUITE_RAN_55' "#55 AK-C1: Hook ohne laufendes Docker → Projekt-Suite läuft nicht"
assert_contains_286 "$out_55" 'lokal NICHT getestet' "#55 AK-C1: Hook ohne laufendes Docker → Warnung"
for marker_55 in FACTORY_IN_SELFTEST_CONTAINER=1 CI=true; do
  : > "$s_55/log"
  out_55="$(run_55 "$HOOK_55" "$d9_55" "$s_55" "$marker_55")"
  assert_contains_286 "$out_55" 'PROJECT_SUITE_RAN_55 ort=' "#55 AK-A11: Hook mit $marker_55 → Projekt-Suite direkt"
  assert_true "$([ ! -s "$s_55/log" ]; echo $?)" "#55 AK-A11: Hook mit $marker_55 → kein docker-Aufruf"
done
echo running > "$s_55/state"

# Fehlerszenario Strg-C: Abbruch während des Container-Laufs → Container entfernt, Exit ≠ 0
: > "$s_55/slow"; : > "$s_55/log"
# Synchronisation ohne feste Wartezeit: der Stub meldet den Container-Start über den FIFO run-started und blockiert dann
# auf release. Beide FIFOs öffnet der Test lesend und schreibend, so blockiert kein Öffnen; read -t begrenzt das Warten.
exec 7<> "$s_55/run-started" 8<> "$s_55/release"
# exec: die PID ist die des Gates selbst – ein Signal an eine umschließende Subshell erreichte dessen Trap nie
(cd "$d_55" && exec env -u CI -u FACTORY_IN_SELFTEST_CONTAINER -u FACTORY_SELF_TEST_RUN -u FACTORY_FORCE_FULL_SUITE \
  FACTORY_DIR="$d_55" FACTORY_DOCKER_CMD="$s_55/docker" FACTORY_DOCKER_INFO_TIMEOUT="$STUB_DOCKER_INFO_TIMEOUT_55" \
  bash "$GATE_55" > /dev/null 2>&1) &
pid_55=$!
started_55=""; read -r -t 60 started_55 <&7
assert_true "$([ "$started_55" = gestartet ]; echo $?)" "#55 Fehlerszenario Strg-C (Vorbedingung): der Container läuft, bevor das Signal kommt"
kill -TERM "$pid_55" 2>/dev/null; wait "$pid_55"; rc_55=$?
assert_true "$([ "$rc_55" -ne 0 ]; echo $?)" "#55 Fehlerszenario Strg-C: Abbruch → Exit ≠ 0 (Ist: $rc_55)"
assert_true "$(grep -qsE '^rm -f factory-selftest-' "$s_55/log"; echo $?)" "#55 Fehlerszenario Strg-C: der Container wird entfernt (docker rm -f)"
printf 'weiter\n' >&8; exec 7>&- 8>&-   # gibt einen übrig gebliebenen Stub frei, falls das kill ihn verfehlt hätte
rm -f "$s_55/slow"

# Fehlerszenario Strg-C beim Push: INT an die ganze Vordergrund-Prozessgruppe (wie das Terminal) während des Container-
# Laufs des Gates → pre-push.sh bricht ab, statt danach noch pre-push.d mit der Projekt-Suite zu starten (bash-Regel
# „wait and cooperative exit": der Aufrufer bricht nur ab, wenn das Gate am Signal stirbt, nicht bei `exit 130`).
# perl setzt eine eigene Prozessgruppe und INT auf Default – ein Hintergrundjob erbte sonst ein ignoriertes INT.
: > "$s_55/slow"; : > "$s_55/log"
exec 7<> "$s_55/run-started" 8<> "$s_55/release"
(cd "$dpp_55" && exec env -u CI -u FACTORY_IN_SELFTEST_CONTAINER -u FACTORY_SELF_TEST_RUN -u FACTORY_FORCE_FULL_SUITE \
  FACTORY_DIR="$dpp_55" FACTORY_DOCKER_CMD="$s_55/docker" FACTORY_DOCKER_INFO_TIMEOUT="$STUB_DOCKER_INFO_TIMEOUT_55" \
  FACTORY_TEST_COMMAND="bash scripts/project/checks/factory-suite-gate.sh" FACTORY_TYPECHECK_COMMAND=true FACTORY_FORMAT_COMMAND= \
  perl -e 'setpgrp(0, 0); $SIG{INT} = "DEFAULT"; exec @ARGV or die "exec: $!"' bash scripts/checks/pre-push.sh \
  > "$r_55/int.out" 2>&1) &
pid_55=$!
started_55=""; read -r -t 60 started_55 <&7
assert_true "$([ "$started_55" = gestartet ]; echo $?)" "#55 Fehlerszenario Strg-C beim Push (Vorbedingung): der Container des Gates läuft, bevor das Signal kommt"
rm -f "$s_55/slow"   # ein zweiter Container-Lauf (der Fehler) bliebe so nicht hängen, sondern stünde im Log
kill -INT -- "-$pid_55" 2>/dev/null; wait "$pid_55"; rc_55=$?
assert_true "$([ "$rc_55" -ne 0 ]; echo $?)" "#55 Fehlerszenario Strg-C beim Push: pre-push.sh endet ≠ 0 (Ist: $rc_55)"
assert_true "$([ "$(grep -c '^run ' "$s_55/log")" = 1 ]; echo $?)" "#55 Fehlerszenario Strg-C beim Push: kein zweiter Container-Lauf (Projekt-Suite) nach dem Abbruch (Ist: $(grep -c '^run ' "$s_55/log") Läufe)"
assert_absent "$(cat "$r_55/int.out")" 'Tests fehlgeschlagen' "#55 Fehlerszenario Strg-C beim Push: pre-push.sh läuft nach dem Abbruch nicht weiter"
printf 'weiter\n' >&8; exec 7>&- 8>&-

# Fehlerszenario: zwei Worktrees gleichzeitig → beide grün, eindeutige Containernamen
rm -f "$s_55"/images/*; : > "$s_55/log"
run_55 "$GATE_55" "$d_55" "$s_55" > "$r_55/p1.out" & p1_55=$!
# Zweiter Lauf über den Hook: d9_55 ist ein reiner Spec-Stand, das Gate überspränge ihn (#51) ohne Container
run_55 "$HOOK_55" "$d9_55" "$s_55" > "$r_55/p2.out" & p2_55=$!
wait "$p1_55"; rc1_55=$?; wait "$p2_55"; rc2_55=$?
assert_true "$([ "$rc1_55" = 0 ] && [ "$rc2_55" = 0 ]; echo $?)" "#55 Fehlerszenario: parallele Läufe stören sich nicht ($rc1_55/$rc2_55)"
names_55="$(grep '^run ' "$s_55/log" | grep -oE 'factory-selftest-[0-9]+-[0-9]+' | sort -u | wc -l | tr -d ' ')"
assert_true "$([ "$names_55" = 2 ]; echo $?)" "#55 Fehlerszenario: parallele Läufe nutzen eindeutige Containernamen (Ist: $names_55)"
rm -rf "$r_55"

# ── preflight.d/10-docker-env.sh: Prüfung beim Start (AK-D1…D8, D10) ──
echo ""
echo "#55 preflight.d/10-docker-env.sh:"
r_55="$(mktemp -d)"; s_55="$r_55/stub"; mk_stub_docker_55 "$s_55"; tty_55="$r_55/tty"
# pf_55 <state> <tty-inhalt|-> [VAR=wert …] – Preflight-Skript gegen den Stub; „-" = kein Terminal (FACTORY_TTY fehlt)
pf_55() {
  local state="$1" answer="$2"; shift 2
  echo "$state" > "$s_55/state"; rm -f "$r_55/gestartet" "$tty_55"
  [ "$answer" = - ] || printf '%s' "$answer" > "$tty_55"
  env -u CI FACTORY_DIR="$FACTORY_ROOT" FACTORY_DOCKER_CMD="$s_55/docker" FACTORY_DOCKER_INFO_TIMEOUT="$STUB_DOCKER_INFO_TIMEOUT_55" \
    FACTORY_TTY="$tty_55" TMPDIR="$r_55" FACTORY_DOCKER_START_TIMEOUT="$PF_START_TIMEOUT_55" \
    FACTORY_DOCKER_START_COMMAND="touch $r_55/gestartet; echo running > $s_55/state" "$@" \
    bash "$PREFLIGHT_55" < /dev/null 2>&1
}
PF_START_TIMEOUT_55=3
PF_PROMPT_TIMEOUT_55=1
assert_true "$([ -x "$PREFLIGHT_55" ]; echo $?)" "#55 AK-F1: preflight.d/10-docker-env.sh ist ausführbar (sonst nur Warnung statt Prüfung)"
out_55="$(pf_55 running -)"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-D1: Docker läuft → Exit 0"
assert_contains_286 "$out_55" '✓ Docker-Umgebung läuft' "#55 AK-D1: Docker läuft → ✓-Zeile"
out_55="$(pf_55 running - FACTORY_DOCKER_CMD="$r_55/kein-docker")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-D2: docker nicht installiert → Exit 0"
assert_contains_286 "$out_55" '⚠' "#55 AK-D2: docker nicht installiert → Warnung"
assert_true "$([ ! -e "$tty_55" ] && [ ! -e "$r_55/gestartet" ]; echo $?)" "#55 AK-D2: docker nicht installiert → kein Startangebot"
out_55="$(pf_55 stopped $'j\n')"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-D4: Zustimmung → Exit 0"
assert_contains_286 "$(cat "$tty_55")" 'Docker-Umgebung jetzt starten? [j/N]' "#55 AK-D3: Frage geht über das Terminal (FACTORY_TTY)"
assert_true "$([ -e "$r_55/gestartet" ]; echo $?)" "#55 AK-D4/D7: „j“ → überschriebener Startbefehl wird ausgeführt"
assert_contains_286 "$out_55" '✓ Docker-Umgebung läuft' "#55 AK-D4: nach erfolgreichem Start ✓-Zeile"
out_55="$(pf_55 stopped $'j\n' FACTORY_DOCKER_START_COMMAND="touch $r_55/gestartet")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-D4: Start ohne Erfolg (Zeitgrenze) → Exit 0"
assert_true "$([ -e "$r_55/gestartet" ]; echo $?)" "#55 AK-D4: Startbefehl wurde ausgeführt"
assert_contains_286 "$out_55" '⚠' "#55 AK-D4: Start ohne Erfolg → Warnung"
assert_absent "$out_55" '✓ Docker-Umgebung läuft' "#55 AK-D4: Start ohne Erfolg → keine ✓-Zeile"
for answer_case_55 in "n|n" "Enter|" "leer|-leer-"; do
  answer_55="${answer_case_55#*|}"; label_55="${answer_case_55%%|*}"
  case "$answer_55" in -leer-) answer_55="" ;; *) answer_55="$answer_55"$'\n' ;; esac
  out_55="$(pf_55 stopped "$answer_55")"; rc_55=$?
  assert_true "$([ "$rc_55" = 0 ] && [ ! -e "$r_55/gestartet" ]; echo $?)" "#55 AK-D5: Antwort $label_55 → nichts gestartet, Exit 0"
  assert_contains_286 "$out_55" 'FACTORY_FORCE_FULL_SUITE=1' "#55 AK-D5: Antwort $label_55 → Hinweis auf den Rückfall"
done
out_55="$(pf_55 stopped - FACTORY_TTY="$r_55/kein-terminal")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 AK-D6: kein Terminal → Exit 0"
assert_contains_286 "$out_55" '⚠' "#55 AK-D6: kein Terminal → Warnung"
assert_absent "$out_55" '[j/N]' "#55 AK-D6: kein Terminal → keine Frage"
assert_true "$([ ! -e "$r_55/gestartet" ]; echo $?)" "#55 AK-D6: kein Terminal → Docker-Umgebung wird nie gestartet"
out_55="$(pf_55 stopped $'j\n' FACTORY_DOCKER_START_COMMAND="exit 127")"; rc_55=$?
assert_exit 0 "$rc_55" "#55 Fehlerszenario: Startbefehl fehlt/scheitert → Exit 0"
assert_contains_286 "$out_55" 'Startbefehl' "#55 Fehlerszenario: Startbefehl scheitert → Warnung nennt den Startbefehl"
assert_contains_286 "$out_55" 'fehlgeschlagen (Exit 127' "#55 Fehlerszenario: Startbefehl scheitert → Warnung nennt seinen Exit-Code"
# Review-Runde 1: EINE Frist für Start und Warten; ein langsamer Startbefehl wird nicht beendet, die Meldung nennt die Zeitgrenze
mkfifo "$r_55/slow-start"; start_55=$SECONDS
out_55="$(pf_55 stopped $'j\n' FACTORY_DOCKER_START_COMMAND="exec 9<> $r_55/slow-start; read -r -t $STUB_HANG_SECONDS_55 _ <&9")"; rc_55=$?
pf_limit_55=$((PF_START_TIMEOUT_55 + STUB_DOCKER_INFO_TIMEOUT_55 + TIMING_SLACK_55))
assert_exit 0 "$rc_55" "#55 AK-D4: Startbefehl länger als die Frist → Exit 0"
assert_true "$([ $((SECONDS - start_55)) -lt "$pf_limit_55" ]; echo $?)" "#55 AK-D4: Start und Warten teilen eine Frist ($((SECONDS - start_55)) s < $pf_limit_55 s)"
assert_contains_286 "$out_55" "Zeitgrenze $PF_START_TIMEOUT_55 s abgelaufen" "#55 AK-D4: nach Ablauf eigene Timeout-Meldung statt „fehlgeschlagen“"
assert_contains_286 "$out_55" 'läuft im Hintergrund weiter' "#55 AK-D4: der Startbefehl wird nach Ablauf nicht beendet"
assert_absent "$out_55" 'fehlgeschlagen' "#55 AK-D4: Zeitablauf ist kein Fehlschlag des Startbefehls"
exec 9<> "$r_55/slow-start"; printf 'weiter\n' >&9; exec 9>&-   # gibt den Startbefehl frei
for answer_55 in J Ja JA y Y yes Yes YES; do
  pf_55 stopped "$answer_55"$'\n' > /dev/null
  assert_true "$([ -e "$r_55/gestartet" ]; echo $?)" "#55 AK-D4: Antwort $answer_55 zählt als Zustimmung"
done
# Antwort bleibt aus: Terminal offen, aber niemand antwortet → nach der Zeitgrenze nichts gestartet. Der Test hält den FIFO
# selbst lesend UND schreibend offen: so blockiert weder das Öffnen noch das Schreiben der Frage; die Frage ohne
# Zeilenende ist keine Antwort.
mkfifo "$r_55/fifo"; exec 7<> "$r_55/fifo"
prompt_limit_55=$((PF_PROMPT_TIMEOUT_55 + STUB_DOCKER_INFO_TIMEOUT_55 + TIMING_SLACK_55))
start_55=$SECONDS; out_55="$(pf_55 stopped - FACTORY_TTY="$r_55/fifo" FACTORY_DOCKER_PROMPT_TIMEOUT="$PF_PROMPT_TIMEOUT_55")"; rc_55=$?
assert_true "$([ "$rc_55" = 0 ] && [ ! -e "$r_55/gestartet" ] && [ $((SECONDS - start_55)) -lt "$prompt_limit_55" ]; echo $?)" "#55 AK-D5: Antwort bleibt aus → nach der Zeitgrenze nichts gestartet ($((SECONDS - start_55)) s < $prompt_limit_55 s)"
exec 7>&-
# AK-D7 am Verhalten: ohne Override nennt der Hinweis den Default colima start
out_55="$(pf_55 stopped - FACTORY_TTY="$r_55/kein-terminal" FACTORY_DOCKER_START_COMMAND=)"
assert_contains_286 "$out_55" 'Starten mit: colima start' "#55 AK-D7: Standard-Startbefehl ist colima start"
out_55="$(pf_55 stopped - FACTORY_TTY="$r_55/kein-terminal" FACTORY_DOCKER_START_COMMAND="mein-start")"
assert_contains_286 "$out_55" 'Starten mit: mein-start' "#55 AK-D7: per FACTORY_DOCKER_START_COMMAND überschreibbar"
# SIGTTIN aus einer Hintergrund-Prozessgruppe lässt sich ohne Pseudo-Terminal nicht nachstellen – statischer Guard
assert_true "$(grep -qxF "trap '' TTIN TTOU" "$PREFLIGHT_55"; echo $?)" "#55 AK-D8 (statisch): preflight ignoriert SIGTTIN/SIGTTOU (Hintergrund-Job hält nicht am Terminal an)"
rm -rf "$r_55"

# ── Image-Definition (AK-B1, B2, B5, B6) und Konfiguration (AK-A3) ──
echo ""
echo "#55 Image-Definition und Konfiguration:"
# Statische Guards (der echte Image-Bau ist Nachtest der Task); je Guard ein Gegenbeleg gegen eine mutierte Kopie.
# dockerfile_findings_55 <datei> – gibt je verletztem Guard dessen Namen aus; leer = alle erfüllt
dockerfile_findings_55() {
  local f="$1" other_yq
  grep -qE '^FROM [^ ]+@sha256:[0-9a-f]{64}$' "$f" || echo B1-digest
  grep -qxF 'RUN bash /tmp/install-yq.sh && rm /tmp/install-yq.sh' "$f" || echo B2-install-yq
  other_yq="$(grep -iE 'yq' "$f" | grep -viE 'install-yq\.sh|^#')"
  [ -z "$other_yq" ] || echo B2-andere-yq-quelle
  grep -qE '^RUN .*apt-get install .*\bgit\b.*\bjq\b' "$f" || echo B2-git-jq
  [ "$(grep -E '^USER ' "$f" | tail -1)" = "USER tester" ] || echo B5-user
  grep -qE 'locale-gen de_DE\.UTF-8' "$f" || echo B6-locale
  grep -qE '^ENV .*FACTORY_IN_SELFTEST_CONTAINER=1' "$f" || echo A11-marker
}
findings_55="$(dockerfile_findings_55 "$DOCKERFILE_55")"
assert_true "$([ -z "$findings_55" ]; echo $?)" "#55 AK-B1/B2/B5/B6/A11: Dockerfile erfüllt alle Guards (Digest, yq nur aus install-yq.sh, git+jq, USER tester, de_DE.UTF-8, Marker) ${findings_55:+– verletzt: $findings_55}"
mut_55="$(mktemp)"
for mutation_55 in 'B1-digest|s/@sha256:[0-9a-f]*//' 'B2-install-yq|/^RUN bash \/tmp\/install-yq.sh/d' \
    'B2-andere-yq-quelle|$a\
RUN wget -O /usr/local/bin/yq https://example.invalid/yq' 'B2-git-jq|s/ jq / /' 'B5-user|$a\
USER root' 'B6-locale|s/locale-gen de_DE.UTF-8/true/' 'A11-marker|s/FACTORY_IN_SELFTEST_CONTAINER=1/X=1/'; do
  guard_55="${mutation_55%%|*}"
  sed "${mutation_55#*|}" "$DOCKERFILE_55" > "$mut_55"
  assert_true "$(grep_in "$(dockerfile_findings_55 "$mut_55")" -qxF "$guard_55"; echo $?)" "#55 Dockerfile-Guard $guard_55 (Mutation): die verletzende Kopie macht genau diesen Guard rot"
done
rm -f "$mut_55"
if [ "$HAS_YQ" = 1 ]; then
  assert_true "$([ "$(yq '.commands.coverage' "$FACTORY_ROOT/factory.config.yml")" = "bash scripts/project/checks/factory-suite-gate.sh" ]; echo $?)" "#55 AK-A3: commands.coverage läuft über dasselbe Gate wie commands.test"
else
  skip_yq "#55 AK-A3"
fi
for doc_55 in "$FACTORY_ROOT/docs/factory/PROJECT-CONTEXT.md" "$FACTORY_ROOT/factory.config.yml"; do
  for phrase_55 in colima FACTORY_FORCE_FULL_SUITE=1; do
    assert_true "$(grep -qF -- "$phrase_55" "$doc_55"; echo $?)" "#55 AK-I3: $(basename "$doc_55") nennt $phrase_55"
  done
done

# ── CI: macOS-Job nur als Hinweis (#55 AK-H1/H3/H4), täglich und per Handstart statt je PR (Factory-Issue #164) ──
JOB_MAC_55="$(ci_job_block factory-self-test-macos "$PCI_431")"
MAC_IF_164="    if: github.event_name == 'schedule' || github.event_name == 'workflow_dispatch'"
# macos_job_findings_55 <job-block> – gibt je fehlender Eigenschaft deren Namen aus; leer = alle vorhanden
macos_job_findings_55() {
  grep_in "$1" -qxF '    runs-on: macos-latest' || echo H1-runner
  grep_in "$1" -qxF '        run: bash scripts/checks/tests/run-tests.sh' || echo H1-suite
  grep_in "$1" -qxF '        run: echo /bin >> "$GITHUB_PATH"' || echo H1-bash32
  grep_in "$1" -qxF "$MAC_IF_164" || echo 164-nur-zeitplan-oder-hand
}
findings_55="$(macos_job_findings_55 "$JOB_MAC_55")"
assert_true "$([ -z "$findings_55" ]; echo $?)" "#55 AK-H1, #164 AK1/AK2: Job factory-self-test-macos – macos-latest, volle Suite, bash 3.2 aus /bin, nur Zeitplan oder Handstart ${findings_55:+– fehlt: $findings_55}"
for guard_55 in 'H1-runner|    runs-on: macos-latest' 'H1-suite|        run: bash scripts/checks/tests/run-tests.sh' \
    'H1-bash32|        run: echo /bin >> "$GITHUB_PATH"' "164-nur-zeitplan-oder-hand|$MAC_IF_164"; do
  assert_true "$(grep_in "$(macos_job_findings_55 "$(grep_in "$JOB_MAC_55" -vxF "${guard_55#*|}")")" -qxF "${guard_55%%|*}"; echo $?)" \
    "#55 macOS-Job-Guard ${guard_55%%|*} (Mutation): ohne die Zeile wird genau dieser Guard rot"
done
# Ohne die beiden Auslöser liefe der Job nie: seine Bedingung allein macht ihn nur still übersprungen (#164 AK1).
# ci_trigger_findings_164 <workflow-datei> – gibt je fehlendem Auslöser dessen Namen aus; leer = alle vorhanden
ci_trigger_findings_164() {
  [ "$(yq '.on.schedule | length' "$1")" = 1 ] || echo ein-zeitplan
  grep_in "$(yq '.on.schedule[0].cron' "$1")" -qE '^([0-9]|[1-5][0-9]) ([0-9]|1[0-9]|2[0-3]) \* \* \*$' || echo taeglich
  [ "$(yq '.on | has("workflow_dispatch")' "$1")" = true ] || echo handstart
}
if [ "$HAS_YQ" = 1 ]; then
  findings_164="$(ci_trigger_findings_164 "$PCI_431")"
  assert_true "$([ -z "$findings_164" ]; echo $?)" "#164 AK1: ci.yml startet nach genau einem täglichen Zeitplan und von Hand ${findings_164:+– fehlt: $findings_164}"
  mut_164="$(mktemp)"
  # Erwartete Funde|yq-Ausdruck; ohne Zeitplan fehlt auch der tägliche Rhythmus. Die letzten beiden sind gültige Grenzwerte.
  for mutation_164 in 'ein-zeitplan |.on.schedule += [{"cron": "1 1 * * *"}]' 'ein-zeitplan taeglich |del(.on.schedule)' \
      'taeglich |.on.schedule[0].cron = "43 3 * * 1"' 'taeglich |.on.schedule[0].cron = "60 3 * * *"' \
      'taeglich |.on.schedule[0].cron = "43 24 * * *"' 'handstart |del(.on.workflow_dispatch)' \
      '|.on.schedule[0].cron = "0 0 * * *"' '|.on.schedule[0].cron = "59 23 * * *"'; do
    yq "${mutation_164#*|}" "$PCI_431" > "$mut_164"
    actual_164="$(ci_trigger_findings_164 "$mut_164" | tr '\n' ' ')"
    assert_true "$([ "$actual_164" = "${mutation_164%%|*}" ]; echo $?)" \
      "#164 Auslöser-Guard (Mutation) ${mutation_164#*|} → Funde: [${mutation_164%%|*}] (Ist: [$actual_164])"
  done

  # Ein übersprungener Required Check gilt GitHub als bestanden: die Bedingung des macOS-Jobs darf nicht auf lint oder
  # project-self-test übergreifen, sonst wäre ein PR ungeprüft mergebar.
  # conditional_required_jobs_164 <workflow-datei> – Required Jobs mit if/needs oder ganz fehlende; leer = keine
  conditional_required_jobs_164() {
    local job is_unconditional='has("runs-on") and (has("if") | not) and (has("needs") | not)'
    for job in lint project-self-test; do
      [ "$(JOB="$job" yq ".jobs[strenv(JOB)] | ($is_unconditional)" "$1")" = true ] || echo "$job"
    done
  }
  conditional_164="$(conditional_required_jobs_164 "$PCI_431")"
  assert_true "$([ -z "$conditional_164" ]; echo $?)" \
    "#164 AK2: lint und project-self-test laufen bei jedem Auslöser ohne Bedingung ${conditional_164:+– bedingt: $conditional_164}"
  for mutation_164 in "lint|.jobs.lint.if = \"github.event_name == 'schedule'\"" \
      'project-self-test|.jobs["project-self-test"].needs = "factory-self-test-macos"'; do
    yq "${mutation_164#*|}" "$PCI_431" > "$mut_164"
    assert_true "$([ "$(conditional_required_jobs_164 "$mut_164")" = "${mutation_164%%|*}" ]; echo $?)" \
      "#164 AK2 (Mutation): bedingter Required Job ${mutation_164%%|*} wird gemeldet"
  done
  rm -f "$mut_164"
else
  skip_yq "#164 AK1/AK2: Auslöser von ci.yml, Required Jobs ohne Bedingung"
fi
# AK3: Die Doku nennt den neuen Auslöser, und OWNERSHIP.md zählt genau die Jobs auf, die ci.yml hat.
# owned_ci_jobs_164 <ownership-datei> – Jobnamen aus der ci.yml-Zeile, sortiert wie jobs_of_431
owned_ci_jobs_164() {
  grep -F '| project | `.github/workflows/ci.yml` |' "$1" | grep -oE '`[a-z0-9-]+`' | tr -d '`' | sort | tr '\n' ' '
}
owned_164="$(owned_ci_jobs_164 "$FACTORY_ROOT/docs/factory/OWNERSHIP.md")"
assert_true "$([ "$owned_164" = "$(jobs_of_431 "$PCI_431")" ]; echo $?)" \
  "#164 AK3: OWNERSHIP.md nennt genau die Jobs aus ci.yml (Ist: $owned_164)"
for doc_164 in 'docs/factory/OWNERSHIP.md|(Hinweis-Job, täglich und per Handstart' \
    'docs/factory/adr/067-preflight-erweiterungspunkt-nur-warnend.md|nur noch über `schedule` (täglich, `main`) und `workflow_dispatch`' \
    'docs/specs/spec-55-suite-im-linux-container.md|> **Überholt durch #164:** Der Auslöser aus AK-H1 und AK-H2 gilt nicht mehr.' \
    'CHANGELOG.md|**macOS-Hinweis-Job läuft täglich statt je PR (#164'; do
  grep -qF -- "${doc_164#*|}" "$FACTORY_ROOT/${doc_164%%|*}"
  assert_exit 0 "$?" "#164 AK3: ${doc_164%%|*} nennt den neuen Auslöser des macOS-Jobs"
done
assert_true "$(grep -qF 'factory-self-test-macos' "$FACTORY_ROOT/docs/factory/adr/029-branch-protection-main-ruleset.md"; [ $? -ne 0 ]; echo $?)" \
  "#55 AK-H3 (Stellvertreter): ADR-029 führt den macOS-Job nicht als Required Check – das serverseitige Ruleset selbst prüft dieser Test nicht"
own_side_426 project .github/workflows/ci.yml
assert_exit 0 $? "#55 AK-H4: der macOS-Job liegt in ci.yml (Seite project, wird nicht ausgeliefert)"

# ─── Factory-Issue #61 AK6: keine Pipe in grep -q in der Projekt-Suite (SIGPIPE-Race unter pipefail) ───
# Die ausgelieferte Suite prüft scripts/checks/tests/ und belegt den Guard per Mutation; hier läuft er über das eigene Verzeichnis.
guard_out_61="$(pipe_grep_q_lines "$PROJECT_TESTS_DIR"/*.sh)"
assert_exit 0 "$?" "#61 AK6: keine Pipe in grep -q in scripts/project/tests/ ${guard_out_61:+– Funde: $guard_out_61}"

# ─── Factory-Issue #43 AK6: projekteigene Workflows ohne Node-20-Majors der JavaScript-Actions ───
# Die ausgelieferte Suite prüft factory-*.yml und belegt den Helfer per Mutation; hier laufen ci.yml und release.yml.
echo ""
echo "#43 AK6: ci.yml und release.yml binden keine Node-20-Majors ein:"
PROJECT_WFS_43=("$PCI_431" "$FACTORY_ROOT/.github/workflows/release.yml")
for wf_43 in "${PROJECT_WFS_43[@]}"; do
  assert_true "$(grep -qE 'uses:[[:space:]]*actions/checkout@' "$wf_43"; echo $?)" \
    "#43 Vorbedingung: $(basename "$wf_43") vorhanden und mit actions/checkout (der Guard prüft nicht ins Leere)"
done
guard_out_43="$(node20_action_refs_43 "${PROJECT_WFS_43[@]}")"
assert_exit 0 "$?" "#43 AK6: ci.yml/release.yml ohne checkout/upload-artifact/download-artifact unter v5 ${guard_out_43:+– Funde: $guard_out_43}"

# ─── Factory-Issue #92: Neuprojekt per factory-sync.sh --init (Factory-ADR-063 E51–E58) ─────────────────────────────
# Hier, nicht in der ausgelieferten Suite: die Prüfungen lesen templates/, OWNERSHIP.md und den Arbeitsstand dieses Repos
# (ADR-064 D6). Die Fehlerfälle von --init mit Fixture-Vorlagen stehen in scripts/checks/tests/factory-lock-92-tests.sh.
echo ""
echo "#92 Neuprojekt per --init (Vorlagen, Anleitung, Offline-Nachweis):"
TPL_92="$FACTORY_ROOT/templates"
POINTS_92="$CHECKS_DIR/customization-points.txt"
INSTALL_DOC_92="$FACTORY_ROOT/docs/factory/INSTALL.md"
SETUP_92="$FACTORY_ROOT/.claude/commands/setup-project.md"
NO_TEMPLATE_92="CHANGELOG.md
.github/workflows/release.yml"   # Anpassungsstellen ohne Vorlage: ein neues Projekt legt sie bei Bedarf selbst an (AK92.1)

# templates_drift_92 <templates-dir> <points-file> → je Verstoß eine Zeile; leer = deckungsgleich (beide Richtungen). Die
# Liste liest derselbe Helfer wie factory-sync.sh --init (fl_customization_points), damit Guard und Code nicht auseinanderlaufen.
templates_drift_92() {
  local tdir="$1" points tpls p
  [ -d "$tdir" ] && [ -r "$2" ] || { echo "Quelle fehlt: $tdir bzw. $2"; return; }
  # shellcheck source=../../lib/factory-lock.sh
  points="$(source "$FACTORY_ROOT/scripts/lib/factory-lock.sh" && FL_CUSTOMIZATION_POINTS_FILE="$2" && fl_customization_points)" \
    || { echo "Anpassungsstellen nicht lesbar: $2"; return; }
  tpls="$(cd "$tdir" && find . \( -type f -o -type l \) -print | sed 's|^\./||' | LC_ALL=C sort)"
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    grep -qxF -- "$p" <<< "$points" || echo "Vorlage ohne Anpassungsstelle: $p"
    ! grep -qxF -- "$p" <<< "$NO_TEMPLATE_92" || echo "Vorlage, obwohl ausdrücklich keine vorgesehen: $p"
  done <<< "$tpls"
  while IFS= read -r p; do
    grep -qxF -- "$p" <<< "$NO_TEMPLATE_92" && continue
    grep -qxF -- "$p" <<< "$tpls" || echo "Anpassungsstelle ohne Vorlage: $p"
  done <<< "$points"
}
drift_92="$(templates_drift_92 "$TPL_92" "$POINTS_92")"
assert_true "$([ -z "$drift_92" ]; echo $?)" "#92 AK92.1: templates/ und customization-points.txt deckungsgleich (beide Richtungen) ${drift_92:+– $(printf '%s' "$drift_92" | tr '\n' ';')}"
MUT_92="$(mktemp -d)"
cp -R "$TPL_92" "$MUT_92/t1" 2>/dev/null; printf 'x\n' > "$MUT_92/t1/notiz.md"
assert_contains_286 "$(templates_drift_92 "$MUT_92/t1" "$POINTS_92")" 'Vorlage ohne Anpassungsstelle: notiz.md' "#92 AK92.1 (Mutation): Vorlage ohne Anpassungsstelle macht den Guard rot"
cp -R "$TPL_92" "$MUT_92/t2" 2>/dev/null; rm -f "$MUT_92/t2/README.md"
assert_contains_286 "$(templates_drift_92 "$MUT_92/t2" "$POINTS_92")" 'Anpassungsstelle ohne Vorlage: README.md' "#92 AK92.1 (Mutation): fehlende Vorlage macht den Guard rot"
cp -R "$TPL_92" "$MUT_92/t3" 2>/dev/null; printf 'x\n' > "$MUT_92/t3/CHANGELOG.md"
assert_contains_286 "$(templates_drift_92 "$MUT_92/t3" "$POINTS_92")" 'obwohl ausdrücklich keine vorgesehen: CHANGELOG.md' "#92 AK92.1 (Mutation): Vorlage für CHANGELOG.md macht den Guard rot"
rm -rf "$MUT_92"

# AK92.2: keine Herkunftsbegriffe (c1_hits_in aus dem C1-Block), dev-factory nur als Quell-Repo, Platzhalter einheitlich {{NAME}}
tpl_files_92="$(cd "$TPL_92" 2>/dev/null && find . -type f -print | sed 's|^\./||' | LC_ALL=C sort)"
assert_true "$([ "$(grep -c '' <<< "$tpl_files_92")" -ge 7 ]; echo $?)" "#92 AK92.2 (fail-closed): der Scan liest wirklich die Vorlagen (Ist: $(grep -c . <<< "$tpl_files_92"))"
c1_tpl_92=""; df_tpl_92=""; ph_tpl_92=""
while IFS= read -r f_92; do
  [ -n "$f_92" ] || continue
  hit_92="$(c1_hits_in "$TPL_92/$f_92")"; [ -z "$hit_92" ] || c1_tpl_92="$c1_tpl_92 $f_92"
  rest_92="$(sed 's|nothra/dev-factory||g' "$TPL_92/$f_92")"   # nur das Literal entfernen, nicht die ganze Zeile
  ! grep -qi 'dev-factory' <<< "$rest_92" || df_tpl_92="$df_tpl_92 $f_92"
  bad_92="$(grep -oE '\{\{[^}]*\}\}' "$TPL_92/$f_92" | grep -vxE '\{\{[A-Z][A-Z0-9_]*\}\}')"
  [ "$(grep -o '{{' "$TPL_92/$f_92" | grep -c .)" = "$(grep -oE '\{\{[^}]*\}\}' "$TPL_92/$f_92" | grep -c .)" ] || bad_92="$bad_92 offen"
  [ -z "$bad_92" ] || ph_tpl_92="$ph_tpl_92 $f_92"
done <<< "$tpl_files_92"
assert_true "$([ -z "$c1_tpl_92" ]; echo $?)" "#92 AK92.2: keine Herkunftsbegriffe in den Vorlagen ${c1_tpl_92:+– Funde:$c1_tpl_92}"
assert_true "$([ -z "$df_tpl_92" ]; echo $?)" "#92 AK92.2: dev-factory nur als Quell-Repo-Angabe (nothra/dev-factory) ${df_tpl_92:+– Funde:$df_tpl_92}"
assert_true "$([ -z "$ph_tpl_92" ]; echo $?)" "#92 AK92.2: Platzhalter einheitlich {{NAME}} (Großbuchstaben, Ziffern, _) ${ph_tpl_92:+– Funde:$ph_tpl_92}"
grep -qF '{{PROJECT_NAME}}' "$TPL_92/docs/factory/PROJECT-CONTEXT.md" 2>/dev/null
assert_true "$?" "#92 AK92.2 (Kontrolle): PROJECT-CONTEXT.md-Vorlage trägt Platzhalter (der Platzhalter-Scan prüft nicht ins Leere)"

# AK92.3: Vorlagen-Config gültig, commands.* gesetzt, als „anzupassen" kommentiert, grün in einem Repo ohne Anwendungscode
CFG_92="$TPL_92/factory.config.yml"
bash "$CHECKS_DIR/config-validation-check.sh" "$FACTORY_ROOT/factory.defaults.yml" "$CFG_92" >/dev/null 2>&1
assert_exit 0 "$?" "#92 AK92.3: Vorlage factory.config.yml besteht config-validation-check.sh"
grep -qF 'ANPASSEN' "$CFG_92" 2>/dev/null
assert_true "$?" "#92 AK92.3: commands.* in der Vorlage als anzupassen kommentiert"
if [ "$HAS_YQ" -eq 1 ]; then
  CMD_REPO_92="$(mktemp -d)"; git -C "$CMD_REPO_92" init -q -b main
  printf '#!/usr/bin/env bash\necho ok\n' > "$CMD_REPO_92/a.sh"; git -C "$CMD_REPO_92" add a.sh
  for key_92 in lint test typecheck coverage; do
    cmd_92="$(yq eval ".commands.$key_92 // \"\"" "$CFG_92" 2>/dev/null)"
    assert_true "$([ -n "$cmd_92" ]; echo $?)" "#92 AK92.3: commands.$key_92 gesetzt"
    (cd "$CMD_REPO_92" && eval "$cmd_92") >/dev/null 2>&1
    assert_exit 0 "$?" "#92 AK92.3: commands.$key_92 grün in einem Repo ohne Anwendungscode"
  done
  rm -rf "$CMD_REPO_92"
else
  skip_yq "#92 AK92.3: commands.* der Vorlage"
fi

# AK92.3 (aus dem echten Nachweis AK2.7c): jede YAML-/JSON-Vorlage ist parsebar – GitHub verwirft sonst die ganze
# Workflow-Datei („workflow file issue"), was offline sonst niemand merkt – und die CI-Jobs lint/test führen
# gleichlautend commands.lint/commands.test der Vorlagen-Config aus.
# templates_unparsable_92 <templates-dir> → je nicht parsebarer *.yml/*.json-Vorlage eine Zeile; leer = alle gültig.
templates_unparsable_92() {
  local f
  while IFS= read -r f; do
    case "$f" in
      *.json) jq -e . "$f" >/dev/null 2>&1 || echo "nicht parsebar: ${f#"$1"/}" ;;
      *) yq eval '.' "$f" >/dev/null 2>&1 || echo "nicht parsebar: ${f#"$1"/}" ;;
    esac
  done < <(find "$1" -type f \( -name '*.yml' -o -name '*.yaml' -o -name '*.json' \) | LC_ALL=C sort)
}
if [ "$HAS_YQ" -eq 1 ]; then
  unparsable_92="$(templates_unparsable_92 "$TPL_92")"
  assert_true "$([ -z "$unparsable_92" ]; echo $?)" "#92 AK92.3: jede YAML-/JSON-Vorlage ist parsebar ${unparsable_92:+– $(printf '%s' "$unparsable_92" | tr '\n' ';')}"
  MUT_PARSE_92="$(mktemp -d)"; cp -R "$TPL_92" "$MUT_PARSE_92/t" 2>/dev/null
  printf 'jobs:\n  test:\n    steps:\n      - run: echo a: b\n' > "$MUT_PARSE_92/t/.github/workflows/ci.yml"
  assert_contains_286 "$(templates_unparsable_92 "$MUT_PARSE_92/t")" 'nicht parsebar: .github/workflows/ci.yml' "#92 AK92.3 (Mutation): ungequotetes ': ' in run macht den Guard rot"
  rm -rf "$MUT_PARSE_92"
  CI_92="$TPL_92/.github/workflows/ci.yml"
  for key_92 in lint test; do
    ci_run_92="$(yq eval ".jobs.$key_92.steps[-1].run" "$CI_92" 2>/dev/null)"
    cfg_cmd_92="$(yq eval ".commands.$key_92" "$CFG_92" 2>/dev/null)"
    assert_true "$([ -n "$cfg_cmd_92" ] && [ "$ci_run_92" = "$cfg_cmd_92" ]; echo $?)" "#92 AK92.3: ci.yml-Job $key_92 führt gleichlautend commands.$key_92 aus"
  done
else
  skip_yq "#92 AK92.3: Vorlagen parsebar, ci.yml gleichlautend"
fi

# AK92.9: INSTALL.md – Abschnitte in Reihenfolge, jeder genannte Pfad existiert
install_flat_92="$(flat_286 "$INSTALL_DOC_92" 2>/dev/null)"
install_order_92="$(grep -nE '^## ' "$INSTALL_DOC_92" 2>/dev/null | sed -E 's/^[0-9]+:## //' | tr '\n' '|')"
install_want_92='1. Voraussetzungen|2. Factory-Kopie: Tag der gewünschten Version klonen|3. Factory einbinden|4. Erster Commit und Push|5. `/setup-project`|6. Menschliche Schritte: Secret und Ruleset|7. Weitere Tasks|'
assert_true "$([ "$install_order_92" = "$install_want_92" ]; echo $?)" "#92 AK92.9: INSTALL.md – Voraussetzungen, Tag-Klon, Einbinden, erster Commit + Push, /setup-project, menschliche Schritte, weitere Tasks (in Reihenfolge)"
for frag_92 in 'ohne** README, LICENSE und `.gitignore`' 'FACTORY_SYNC_TOKEN' 'factory-update' 'protect-main' 'factory-sync.sh <version> [--adopt]' 'scripts/start-work.sh' 'factory-sync.sh --init <version>' 'Secret Scanning' 'Push Protection'; do
  assert_contains_286 "$install_flat_92" "$frag_92" "#92 AK92.9: INSTALL.md nennt '$frag_92'"
done
install_missing_92=""
for p_92 in $(grep -oE '(scripts|docs/factory)/[A-Za-z0-9._/-]+\.(sh|md)' "$INSTALL_DOC_92" 2>/dev/null | sort -u); do
  [ -e "$FACTORY_ROOT/$p_92" ] || install_missing_92="$install_missing_92 $p_92"
done
for p_92 in $(grep -oE '\]\([A-Za-z0-9._/-]+\.md' "$INSTALL_DOC_92" 2>/dev/null | sed 's/^](//' | sort -u); do
  [ -e "$FACTORY_ROOT/docs/factory/$p_92" ] || install_missing_92="$install_missing_92 $p_92"
done
grep -qF '/setup-project' "$INSTALL_DOC_92" 2>/dev/null && { [ -e "$SETUP_92" ] || install_missing_92="$install_missing_92 /setup-project"; }
assert_true "$([ -n "$install_flat_92" ] && [ -z "$install_missing_92" ]; echo $?)" "#92 AK92.9: jeder in INSTALL.md genannte Skriptpfad, Link und Skill existiert ${install_missing_92:+– fehlt:$install_missing_92}"

# #99: neues und bestehendes Projekt stehen als gleichwertige Wege nebeneinander; die Befehlsblöcke sind in beiden
# Anleitungen dieselben (die von Weg B werden unten im Offline-Nachweis ausgeführt)
QUICKSTART_99="$FACTORY_ROOT/QUICKSTART.md"
OPERATING_99="$FACTORY_ROOT/docs/factory/OPERATING.md"
# bash_block_99 <datei> <text> → der bash-Block, der <text> enthält
bash_block_99() {
  awk -v needle="$2" '/^```bash$/ { block = ""; inside = 1; next }
       /^```$/ && inside { if (index(block, needle)) printf "%s", block; inside = 0; next }
       inside { block = block $0 "\n" }' "$1" 2>/dev/null
}
# same_block_99 <text> <name> → Test: der Block steht in beiden Anleitungen und ist gleich
same_block_99() {
  local install_block; install_block="$(bash_block_99 "$INSTALL_DOC_92" "$1")"
  assert_true "$([ -n "$install_block" ] && [ "$install_block" = "$(bash_block_99 "$QUICKSTART_99" "$1")" ]; echo $?)" "#99: $2 in INSTALL.md und QUICKSTART.md identisch"
}
for doc_99 in "$INSTALL_DOC_92" "$QUICKSTART_99"; do
  ways_99="$(grep -E '^### Weg [AB]: ' "$doc_99" 2>/dev/null | sort -u | tr '\n' '|')"
  assert_true "$([ "$ways_99" = '### Weg A: Neues Projekt|### Weg B: Bestehendes Projekt|' ]; echo $?)" "#99: $(basename "$doc_99") beschreibt Weg A (neu) und Weg B (bestehend) gleichrangig"
done
same_block_99 'HEAD:main' "erster Commit für Weg A"
same_block_99 '/templates/.' "Vorbereitungsblock für Weg B"
same_block_99 'FACTORY_DIR="$PWD"' "Abholen für Weg B"
same_block_99 'check-ignore' "Prüfung auf ignorierte Factory-Dateien für Weg B"
same_block_99 'gh pr create' "Commit und Pull Request für Weg B"
prepare_block_99="$(bash_block_99 "$INSTALL_DOC_92" '/templates/.')"
fetch_block_99="$(bash_block_99 "$INSTALL_DOC_92" 'FACTORY_DIR="$PWD"')"
ignore_block_99="$(bash_block_99 "$INSTALL_DOC_92" 'check-ignore')"
publish_block_99="$(bash_block_99 "$INSTALL_DOC_92" 'gh pr create')"

# #99: eine Werkzeugliste für beide Anleitungen; OPERATING.md verweist darauf, statt eine dritte Fassung zu pflegen
# tools_block_99 <datei> → Werkzeug-Tabelle samt Prüfbefehlen, bis zum Hinweis auf die richtige yq-Variante
tools_block_99() { awk '/^\| Werkzeug \| Wofür \|/ { on = 1 } on { print } on && /^Bei `yq`/ { exit }' "$1" 2>/dev/null; }
tools_99="$(tools_block_99 "$INSTALL_DOC_92")"
assert_true "$([ -n "$tools_99" ] && [ "$tools_99" = "$(tools_block_99 "$QUICKSTART_99")" ]; echo $?)" "#99: Werkzeugliste in INSTALL.md und QUICKSTART.md identisch"
for tool_99 in claude gh git jq yq; do
  assert_contains_286 "$tools_99" "\`$tool_99\`" "#99: die Werkzeugliste nennt $tool_99"
done
operating_tools_99="$(sed -n '/^### 0.1 /,/^### 0.2 /p' "$OPERATING_99")"
assert_contains_286 "$operating_tools_99" 'INSTALL.md#1-voraussetzungen' "#99: OPERATING.md §0.1 verweist auf die Werkzeugliste in INSTALL.md"
quick_way_b_99="$(sed -n '/^### Weg B: /,/^## 4\. /p' "$QUICKSTART_99" | tr '\n' ' ')"
for hint_99 in '.env.local' 'core.hooksPath' 'ohne Sicherung' 'den ganzen Block noch einmal'; do
  assert_contains_286 "$quick_way_b_99" "$hint_99" "#99: der Quickstart nennt bei Weg B den Hinweis '$hint_99'"
done
assert_absent "$operating_tools_99" 'yq --version' "#99: OPERATING.md §0.1 führt keine eigene Werkzeugliste"

# #99: Kapitel und Abschnitte in OPERATING.md sind lückenlos nummeriert (5.5a zählt als Unterpunkt von 5.5), Verweise
# auf Abschnitte treffen eine Überschrift – als Link und als Nummer im Klartext
# numbering_gaps_99 <datei> → je Lücke eine Zeile „erwartet x.y, gefunden x.z"
numbering_gaps_99() {
  sed -nE 's/^## ([0-9]+)\. .*/\1 0/p; s/^### ([0-9]+)\.([0-9]+) .*/\1 \2/p' "$1" 2>/dev/null \
    | awk 'BEGIN { chapter = -1 }
           $2 == 0 { if ($1 != chapter + 1) print "erwartet Kapitel " chapter + 1 ", gefunden " $1; chapter = $1; want = 1; next }
           $1 != chapter || $2 != want { print "erwartet " chapter "." want ", gefunden " $1 "." $2 }
           { want = $2 + 1 }'
}
# section_numbers_99 <datei> → Nummern der vorhandenen Abschnitte (0.1 … 5.5a)
section_numbers_99() { sed -nE 's/^### ([0-9]+\.[0-9]+a?) .*/\1/p' "$1" 2>/dev/null; }
# operating_refs_99 <repo> → im Klartext genannte Abschnittsnummern: das Ablaufdiagramm und § in OPERATING.md, sonst jedes §
# hinter „OPERATING.md" in derselben Zeile. „damals §x.y" bezeichnet einen entfallenen Abschnitt und zählt nicht.
# Grenzen: ein § nach einem Zeilenumbruch fehlt, und ein Verweis auf den falschen, aber vorhandenen Abschnitt fällt nicht auf.
operating_refs_99() {
  local doc="$1/docs/factory/OPERATING.md"
  { sed -nE 's/^\[(Mensch|Automatik)\] +([0-9]+\.[0-9]+) .*/§\2/p' "$doc"
    cat "$doc"
    git -C "$1" grep -hF 'OPERATING.md' -- '*.md' '*.sh' '*.yml' ':!docs/factory/OPERATING.md' ':!tasks' ':!docs/specs' ':!CHANGELOG.md' ':!scripts/project/tests' \
      | grep -oE 'OPERATING\.md.*'
  } 2>/dev/null | sed -E 's/damals §[0-9.]+//g' | grep -oE '§[0-9]+\.[0-9]+a?' | tr -d '§' | sort -u
}
# dead_refs_99 <repo> → genannte Nummern ohne Überschrift
dead_refs_99() {
  local numbers; numbers="$(section_numbers_99 "$1/docs/factory/OPERATING.md")"
  operating_refs_99 "$1" | while IFS= read -r ref; do grep -qxF -- "$ref" <<< "$numbers" || printf ' %s' "$ref"; done
}
# heading_anchors_99 <datei> → GitHub-Anker der nummerierten Überschriften
heading_anchors_99() {
  sed -nE 's/^#{2,3} ([0-9]+\..*)/\1/p' "$1" 2>/dev/null | perl -CSD -pe '$_ = lc; s/[^\p{L}\p{N}\p{M}_ \n-]//g; s/ /-/g'
}
gaps_99="$(numbering_gaps_99 "$OPERATING_99")"
assert_true "$([ -s "$OPERATING_99" ] && [ -z "$gaps_99" ]; echo $?)" "#99: OPERATING.md ist lückenlos nummeriert ${gaps_99:+– $(printf '%s' "$gaps_99" | tr '\n' ';')}"
anchors_99="$(heading_anchors_99 "$OPERATING_99")"
links_99="$({ grep -oE '\]\(#[0-9][^)]*\)' "$OPERATING_99"; git -C "$FACTORY_ROOT" grep -hoE 'OPERATING\.md#[0-9][^)]*\)' -- '*.md' ':!tasks' ':!docs/specs' ':!CHANGELOG.md'; } | sed -E 's/^[^#]*#//; s/\)$//' | sort -u)"
dead_99=""
while IFS= read -r link_99; do
  grep -qxF -- "$link_99" <<< "$anchors_99" || dead_99="$dead_99 #$link_99"
done <<< "$links_99"
assert_true "$([ -n "$links_99" ] && [ -z "$dead_99" ]; echo $?)" "#99: jeder Link auf einen nummerierten Abschnitt in OPERATING.md trifft eine Überschrift ${dead_99:+– tot:$dead_99}"
refs_99="$(operating_refs_99 "$FACTORY_ROOT")"; missing_refs_99="$(dead_refs_99 "$FACTORY_ROOT")"
assert_true "$([ -n "$refs_99" ] && [ -z "$missing_refs_99" ]; echo $?)" "#99: jede im Klartext genannte Abschnittsnummer von OPERATING.md existiert ${missing_refs_99:+– fehlt:$missing_refs_99}"

# Mutationen: die Guards melden Lücken, alte Nummern im Diagramm und in anderen Dateien, einen abweichenden Anker
MUT_NUM_99="$(mktemp -d)"; mkdir -p "$MUT_NUM_99/docs/factory" && git -C "$MUT_NUM_99" init -q
printf '## 0. A\n### 0.1 x\n### 0.3 y\n## 2. B\n### 2.1 z\n' > "$MUT_NUM_99/docs/factory/OPERATING.md"
assert_true "$([ "$(numbering_gaps_99 "$MUT_NUM_99/docs/factory/OPERATING.md")" = "$(printf 'erwartet 0.2, gefunden 0.3\nerwartet Kapitel 1, gefunden 2')" ]; echo $?)" "#99 (Mutation): Lücken bei Abschnitten und Kapiteln werden gemeldet"
printf '## 0. A\n### 0.1 Über x\n[Automatik] 1.4  Merge\n' > "$MUT_NUM_99/docs/factory/OPERATING.md"
printf 'siehe `OPERATING.md` §0.1, §0.6; `OPERATING.md`, damals §0.4\n' > "$MUT_NUM_99/a.md"; git -C "$MUT_NUM_99" add -A
assert_true "$([ "$(dead_refs_99 "$MUT_NUM_99")" = ' 0.6 1.4' ]; echo $?)" "#99 (Mutation): alte Nummern im Diagramm und in Verweisen werden gemeldet, „damals §x.y“ nicht"
assert_true "$([ "$(heading_anchors_99 "$MUT_NUM_99/docs/factory/OPERATING.md" | tr '\n' ' ')" = '0-a 01-über-x ' ]; echo $?)" "#99 (Mutation): Anker folgen der GitHub-Regel, auch bei Umlauten"
printf '```bash\neins\n```\n```bash\nzwei\n```\n' > "$MUT_NUM_99/b.md"
assert_true "$([ "$(bash_block_99 "$MUT_NUM_99/b.md" zwei)" = zwei ] && [ -z "$(bash_block_99 "$MUT_NUM_99/b.md" drei)" ]; echo $?)" "#99 (Mutation): nur der Block mit dem gesuchten Text wird gelesen"
rm -rf "$MUT_NUM_99"

# #99: README.md und QUICKSTART.md – Links, Pfade und Skills existieren, der Stand der Factory ist richtig beschrieben
README_99="$FACTORY_ROOT/README.md"
# link_target_exists_99 <datei> <anker> → 0, wenn die Datei und (falls angegeben) ihr nummerierter Abschnitt existieren
link_target_exists_99() {
  [ -e "$1" ] || return 1
  [ -z "$2" ] || grep -qxF -- "$2" <<< "$(heading_anchors_99 "$1")"
}
# dead_links_99 <datei> → relative Links, deren Datei oder nummerierter Abschnitt fehlt (http-Links zählen nicht)
dead_links_99() {
  local dir target path anchor; dir="$(dirname -- "$1")"
  { grep -oE '\]\([^)]+\)' "$1" | sed -E 's/^\]\(//; s/\)$//' | grep -vE '^https?://' | sort -u; } 2>/dev/null | while IFS= read -r target; do
    path="${target%%#*}"
    if [ -n "$path" ]; then path="$dir/$path"; else path="$1"; fi
    anchor=""; case "$target" in *'#'*) anchor="${target#*#}" ;; esac
    link_target_exists_99 "$path" "$anchor" || printf ' %s' "$target"
  done
}
# missing_named_99 <repo> <datei> → genannte Skriptpfade und Skills, die es im Repo nicht gibt
missing_named_99() {
  local name
  for name in $(grep -oE '(^|[^/A-Za-z0-9])scripts/[A-Za-z0-9._/-]+\.sh' "$2" 2>/dev/null | sed -E 's/^.*(scripts\/)/\1/' | sort -u); do
    [ -e "$1/$name" ] || printf ' %s' "$name"
  done
  for name in $(grep -oE '`/[a-z][a-z-]+( [0-9]+)?`' "$2" 2>/dev/null | sed -E 's/^`\///; s/[ `].*$//' | sort -u); do
    [ -e "$1/.claude/commands/$name.md" ] || printf ' /%s' "$name"
  done
}
for doc_99 in "$README_99" "$QUICKSTART_99" "$INSTALL_DOC_92"; do
  dead_99="$(dead_links_99 "$doc_99")"
  assert_true "$([ -s "$doc_99" ] && [ -z "$dead_99" ]; echo $?)" "#99: jeder relative Link in $(basename "$doc_99") trifft Datei und Abschnitt ${dead_99:+– tot:$dead_99}"
done
for doc_99 in "$README_99" "$QUICKSTART_99"; do
  doc_name_99="$(basename "$doc_99")"; doc_flat_99="$(flat_286 "$doc_99" 2>/dev/null)"
  missing_99="$(missing_named_99 "$FACTORY_ROOT" "$doc_99")"
  assert_true "$([ -s "$doc_99" ] && [ -z "$missing_99" ]; echo $?)" "#99: jedes in $doc_name_99 genannte Skript und jeder Skill existiert ${missing_99:+– fehlt:$missing_99}"
  assert_contains_286 "$doc_flat_99" 'ür Claude Code ' "#99: $doc_name_99 nennt die Bindung an Claude Code"
  assert_contains_286 "$doc_flat_99" 'mögliche Weiterentwicklung' "#99: $doc_name_99 nennt die Harness-Unabhängigkeit als mögliche Weiterentwicklung"
  assert_contains_286 "$doc_flat_99" 'Für Konsumenten zu tun' "#99: $doc_name_99 verweist beim Update auf „Für Konsumenten zu tun“"
done
readme_flat_99="$(flat_286 "$README_99" 2>/dev/null)"; quick_flat_99="$(flat_286 "$QUICKSTART_99" 2>/dev/null)"
for link_99 in QUICKSTART.md docs/factory/INSTALL.md docs/factory/FACTORY.md docs/factory/OPERATING.md; do
  assert_contains_286 "$readme_flat_99" "]($link_99)" "#99: README.md verlinkt $link_99"
done
assert_contains_286 "$readme_flat_99" '`.claude/agents/`' "#99: README.md nennt die Sub-Agenten samt Pfad"
assert_contains_286 "$readme_flat_99" 'startet lokal und braucht die Spec' "#99: README.md nennt den lokalen Start der Pipeline und die Spec als Vorbedingung"
assert_contains_286 "$quick_flat_99" 'Nach `/requirements` erledigt dieser Befehl' "#99: QUICKSTART.md nennt /requirements als Vorbedingung der Pipeline"
assert_contains_286 "$quick_flat_99" 'unabhängige Agenten prüfen' "#99: QUICKSTART.md nennt die unabhängigen Prüfer im Review"
assert_contains_286 "$quick_flat_99" 'Lint und Tests **deines Projekts** (`commands.lint` und `commands.test`' "#99: QUICKSTART.md erklärt commands.test als Tests des Projekts"
for command_99 in 'bash "$FACTORY/scripts/factory-sync.sh" --init "$VERSION"' 'git clone --depth 1 --branch "$VERSION" https://github.com/nothra/dev-factory.git "$FACTORY"'; do
  assert_true "$(grep -qxF -- "$command_99" "$INSTALL_DOC_92" && grep -qxF -- "$command_99" "$QUICKSTART_99"; echo $?)" "#99: INSTALL.md und QUICKSTART.md nennen denselben Befehl: ${command_99%% https*}"
done

# #99: /setup-project gilt für beide Wege, OPERATING.md §5.5a nur für den Betrieb, der alte Dateiname ist abgelöst
setup_flat_99="$(flat_286 "$SETUP_92" 2>/dev/null)"
assert_true "$([ "$(head -1 "$SETUP_92")" = '# /setup-project – Factory im Projekt einrichten' ]; echo $?)" "#99: die Überschrift von /setup-project gilt für neue und bestehende Projekte"
assert_contains_286 "$setup_flat_99" '`docs/factory/INSTALL.md` (Weg A oder Weg B)' "#99: /setup-project verweist auf INSTALL.md und nennt beide Wege"
assert_contains_286 "$setup_flat_99" 'bei bestehenden Projekten aus `templates/`' "#99: /setup-project nennt die Vorlagen-Config auch für bestehende Projekte"
assert_contains_286 "$setup_flat_99" 'schon eigene Inhalte haben: diese behalten' "#99: /setup-project behält eigene Inhalte bestehender Projekte"
section_55a_99="$(sed -n '/^### 5\.5a /,/^### 5\.6 /p' "$OPERATING_99")"
assert_contains_286 "$section_55a_99" '](INSTALL.md)' "#99: OPERATING.md §5.5a verweist für das erste Einbinden auf INSTALL.md"
assert_absent "$section_55a_99" '--init' "#99: OPERATING.md §5.5a beschreibt das Aufsetzen nicht selbst"
own_side_426 project QUICKSTART.md
assert_exit 0 $? "#99: QUICKSTART.md steht auf Seite project"
old_doc_99="$(git -C "$FACTORY_ROOT" grep -lF 'NEW-PROJECT.md' -- ':!CHANGELOG.md' ':!docs/specs' ':!tasks' ':!docs/factory/adr' ':!scripts/project/tests' | tr '\n' ' ')"
assert_true "$([ ! -e "$FACTORY_ROOT/docs/factory/NEW-PROJECT.md" ] && [ -z "$old_doc_99" ]; echo $?)" "#99: außerhalb historischer Texte nennt keine Datei mehr NEW-PROJECT.md ${old_doc_99:+– $old_doc_99}"

# Mutationen: tote Datei, toter Abschnitt (eigene und fremde Datei), fehlendes Skript und fehlender Skill werden gemeldet
MUT_DOC_99="$(mktemp -d)"; mkdir -p "$MUT_DOC_99/scripts" "$MUT_DOC_99/.claude/commands"
touch "$MUT_DOC_99/scripts/da.sh" "$MUT_DOC_99/.claude/commands/da.md"; printf '## 1. Ziel\n' > "$MUT_DOC_99/ziel.md"
printf '%s\n' '## 2. Hier' '[a](ziel.md) [b](ziel.md#1-ziel) [c](#2-hier) [d](https://example.invalid/x)' '[e](fehlt.md) [f](ziel.md#9-weg) [g](#3-weg)' \
  '`bash scripts/da.sh` `/da` `/da 42`' '`bash scripts/fehlt.sh` `/fehlt 42`' > "$MUT_DOC_99/doc.md"
assert_true "$([ "$(dead_links_99 "$MUT_DOC_99/doc.md" | tr ' ' '\n' | LC_ALL=C sort | tr '\n' ' ')" = ' #3-weg fehlt.md ziel.md#9-weg ' ]; echo $?)" "#99 (Mutation): tote Dateien und Abschnitte werden gemeldet, gültige Links nicht"
assert_true "$([ "$(missing_named_99 "$MUT_DOC_99" "$MUT_DOC_99/doc.md")" = ' scripts/fehlt.sh /fehlt' ]; echo $?)" "#99 (Mutation): fehlende Skripte und Skills werden gemeldet, vorhandene nicht"
rm -rf "$MUT_DOC_99"

# AK92.10/AK92.11: nur ADRs erwähnen das frühere Init-Skript noch; Zuordnung in OWNERSHIP.md. Dass die Datei fehlt, prüft
# die ausgelieferte Gruppe factory-lock-92-tests.sh (dort mit geteiltem Literal, weil sie selbst ausgeliefert und gescannt wird).
old_92="init-factory.sh"
refs_92=""
while IFS= read -r f_92; do
  case "$f_92" in docs/factory/adr/*) continue ;; esac
  [ -f "$FACTORY_ROOT/$f_92" ] && grep -qF -- "$old_92" "$FACTORY_ROOT/$f_92" && refs_92="$refs_92 $f_92"
done < <(OWNERSHIP_FILE="$FACTORY_ROOT/docs/factory/OWNERSHIP.md" FACTORY_LOCK_FILE="$NO_LOCK_FILE" bash "$OWN_CHECK_426" --list factory 2>/dev/null)
assert_true "$([ -z "$refs_92" ]; echo $?)" "#92 AK92.10: keine ausgelieferte Datei außer ADRs verweist auf $old_92 ${refs_92:+– Funde:$refs_92}"
assert_contains_286 "$(flat_286 "$FACTORY_ROOT/docs/factory/guidelines/git-workflow.md")" '`factory-sync.sh --init <version>` ruft als letzten Schritt `install-hooks.sh`' "#92 AK92.10: git-workflow.md nennt --init als Aufrufer von install-hooks.sh"
own_side_426 project templates/README.md
assert_exit 0 $? "#92 AK92.11: templates/** steht auf Seite project"
own_side_426 factory docs/factory/INSTALL.md
assert_exit 0 $? "#92 AK92.11: docs/factory/INSTALL.md steht auf Seite factory"
assert_absent "$(cat "$FACTORY_ROOT/docs/factory/OWNERSHIP.md")" "scripts/$old_92" "#92 AK92.11: die OWNERSHIP-Zeile scripts/$old_92 ist entfernt"

# AK92.12: /setup-project auf Konsumenten-Stand (Endzustand der Live-Datei, Lesson factory-workflow.md, nothra/tch-gastro-services#212)
setup_flat_92="$(flat_286 "$SETUP_92" 2>/dev/null)"
assert_contains_286 "$setup_flat_92" 'factory.config.yml` → `commands.*`' "#92 AK92.12: /setup-project leitet die Gate-Kommandos in factory.config.yml → commands.* an"
assert_absent "$setup_flat_92" 'pre-commit.sh und pre-push.sh anpassen' "#92 AK92.12: keine Anweisung mehr, pre-commit.sh/pre-push.sh anzupassen"
assert_absent "$setup_flat_92" '`scripts/checks/pre-push.sh` mit echten Befehlen' "#92 AK92.12: Output nennt keine geänderten Gate-Skripte mehr"
assert_contains_286 "$setup_flat_92" 'Vorlage aus `factory-sync.sh --init`' "#92 AK92.12: die Vorlagen-Config gilt als erwarteter Ausgangszustand"
for f_92 in '`docs/factory/PROJECT-CONTEXT.md`' '`CLAUDE.md`' '`README.md`'; do
  assert_contains_286 "$setup_flat_92" "$f_92" "#92 AK92.12: /setup-project befüllt die {{…}}-Platzhalter in $f_92"
done

# AK2.7b: Offline-Nachweis – Fixture-Release aus der Seite factory dieses Arbeitsstands, --init mit den echten Vorlagen,
# erster Commit + Push auf ein Bare-Remote, dann start-work.sh, pre-commit.sh, pre-push.sh, factory-integrity-check.sh
if [ "$HAS_YQ" -eq 1 ]; then
  E2E_92="$(cd "$(mktemp -d)" && pwd -P)"
  VER_92="$(head -1 "$FACTORY_MD_431" | sed -nE 's/^# Development Factory · (v[0-9]+\.[0-9]+\.[0-9]+)$/\1/p')"
  U_92="$E2E_92/upstream"; R_92="$E2E_92/release"; NEU_92="$E2E_92/neu"; ORIGIN_92="$E2E_92/origin.git"
  git92() { git -c user.email=t@example.invalid -c user.name=t "$@"; }
  mkdir -p "$U_92" && git -C "$U_92" init -q -b main
  OWNERSHIP_FILE="$FACTORY_ROOT/docs/factory/OWNERSHIP.md" FACTORY_LOCK_FILE="$NO_LOCK_FILE" bash "$OWN_CHECK_426" --list factory 2>/dev/null \
    > "$E2E_92/factory-files.txt"
  while IFS= read -r f_92; do
    [ -f "$FACTORY_ROOT/$f_92" ] || continue   # im Arbeitsstand gelöscht, aber noch getrackt
    mkdir -p "$U_92/$(dirname -- "$f_92")" && cp -p "$FACTORY_ROOT/$f_92" "$U_92/$f_92"
  done < "$E2E_92/factory-files.txt"
  git -C "$U_92" add -A && git92 -C "$U_92" commit -q -m release && git -C "$U_92" tag "$VER_92"
  mkdir -p "$R_92/$VER_92"
  (cd "$U_92" && git ls-files | LC_ALL=C sort | while IFS= read -r f_92; do printf '%s\t%s\n' "$f_92" "$(shasum -a 256 < "$f_92" | cut -c1-64)"; done) > "$E2E_92/hashes.tsv"
  jq -n --arg v "$VER_92" --arg c "$(git -C "$U_92" rev-parse HEAD)" --rawfile tsv "$E2E_92/hashes.tsv" \
    '{schema: 1, repo: "nothra/dev-factory", version: $v, commit: $c,
      files: ($tsv | split("\n") | map(select(length > 0) | split("\t") | {path: .[0], sha256: .[1]}))}' > "$R_92/$VER_92/factory-release.json"
  mkdir -p "$NEU_92" && git -C "$NEU_92" init -q -b main
  git -C "$NEU_92" config user.email t@example.invalid; git -C "$NEU_92" config user.name t
  e2e_env_92() { env -u FACTORY_DIR -u FACTORY_LINT_COMMAND -u FACTORY_TEST_COMMAND -u FACTORY_TYPECHECK_COMMAND -u FACTORY_FORMAT_COMMAND \
    -u FACTORY_COVERAGE_COMMAND -u GITHUB_ACTIONS -u FACTORY_SELF_TEST_RUN FACTORY_UPSTREAM_GIT_URL="file://$U_92" FACTORY_RELEASE_BASE_URL="file://$R_92" "$@"; }
  out_92="$(cd "$NEU_92" && e2e_env_92 bash "$FACTORY_ROOT/scripts/factory-sync.sh" --init "$VER_92" 2>&1)"; rc_92=$?
  assert_exit 0 "$rc_92" "#92 AK2.7b: --init $VER_92 mit den echten Vorlagen gegen das Fixture-Release → Exit 0"
  [ "$rc_92" -eq 0 ] || printf '%s\n' "$out_92" | tail -15 | sed 's/^/      /'
  git init -q --bare -b main "$ORIGIN_92"
  git -C "$NEU_92" remote add origin "file://$ORIGIN_92"
  out_92="$(cd "$NEU_92" && git add -A && e2e_env_92 git commit -q -m "chore: factory einbinden" 2>&1)"; rc_92=$?
  assert_exit 0 "$rc_92" "#92 AK2.7b: erster Commit mit installiertem pre-commit-Hook → Exit 0"
  [ "$rc_92" -eq 0 ] || printf '%s\n' "$out_92" | tail -15 | sed 's/^/      /'
  (cd "$NEU_92" && git push -q --no-verify -u origin HEAD:main) >/dev/null 2>&1
  assert_exit 0 "$?" "#92 AK2.7b: erster Push auf main (INSTALL.md Schritt 4)"
  mkdir -p "$E2E_92/bin"
  # gh-Stub: jeder gh-Aufruf von start-work.sh gelingt (offline)
  printf '#!/usr/bin/env bash\nexit 0\n' > "$E2E_92/bin/gh"; chmod +x "$E2E_92/bin/gh"
  out_92="$(cd "$NEU_92" && e2e_env_92 PATH="$E2E_92/bin:$PATH" FACTORY_REPO=acme/neu FACTORY_WORKTREE_BASE="$E2E_92/wt" \
    bash scripts/start-work.sh 1 erste-task 2>&1)"; rc_92=$?
  WT_92="$E2E_92/wt/feature-1-erste-task"
  assert_exit 0 "$rc_92" "#92 AK2.7b: start-work.sh 1 erste-task → Exit 0"
  git -C "$ORIGIN_92" rev-parse -q --verify refs/heads/feature/1-erste-task >/dev/null
  assert_true "$?" "#92 AK2.7b: start-work.sh hat den Feature-Branch gepusht (pre-commit- und pre-push-Hook grün)"
  [ "$rc_92" -eq 0 ] && git -C "$ORIGIN_92" rev-parse -q --verify refs/heads/feature/1-erste-task >/dev/null \
    || printf '%s\n' "$out_92" | tail -25 | sed 's/^/      /'
  for gate_92 in pre-commit.sh pre-push.sh factory-integrity-check.sh; do
    out_92="$(cd "$WT_92" 2>/dev/null && e2e_env_92 bash "scripts/checks/$gate_92" 2>&1)"; rc_92=$?
    assert_exit 0 "$rc_92" "#92 AK2.7b: $gate_92 im Worktree des neuen Projekts → Exit 0"
    [ "$rc_92" -eq 0 ] || printf '%s\n' "$out_92" | tail -15 | sed 's/^/      /'
  done

  echo ""
  echo "#99 Offline-Nachweis Weg B (nutzt das Fixture-Release von #92):"
  # Bestehendes Projekt mit eigenen Dateien; der Vorbereitungsblock kommt wörtlich aus INSTALL.md
  ALT_99="$E2E_92/alt"; ORIGIN_99="$E2E_92/alt.git"
  mkdir -p "$ALT_99/.claude" && git -C "$ALT_99" init -q -b main && git init -q --bare -b main "$ORIGIN_99"
  git -C "$ALT_99" config user.email t@example.invalid; git -C "$ALT_99" config user.name t
  git -C "$ALT_99" remote add origin "file://$ORIGIN_99"
  echo "eigenes readme" > "$ALT_99/README.md"; echo "eigene regeln" > "$ALT_99/CLAUDE.md"; echo "node_modules" > "$ALT_99/.gitignore"
  echo '{"permissions":{"allow":["Bash(eigenes-tool)"]}}' > "$ALT_99/.claude/settings.json"
  (cd "$ALT_99" && git add -A && git commit -q -m init && git push -q origin main && git switch -q -c chore/factory-einbinden) >/dev/null 2>&1
  STUB_99="$E2E_92/bin-99"; mkdir -p "$STUB_99"
  # way_b_99 <block> [verzeichnis] → führt einen Befehlsblock aus INSTALL.md im bestehenden Projekt aus
  way_b_99() { (cd "${2:-$ALT_99}" && e2e_env_92 PATH="$STUB_99:$PATH" FACTORY="$FACTORY_ROOT" VERSION="$VER_92" GH_BODY_99="$E2E_92/pr-body" bash -c "$1" 2>&1); }
  # show_failure_99 <exit-code> <ausgabe> → bei Fehlschlag das Ende der Ausgabe, eingerückt unter der Testzeile
  show_failure_99() { [ "$1" -eq 0 ] || printf '%s\n' "$2" | tail -15 | sed 's/^/      /'; }
  # set_ignore_99 [muster...] → .gitignore.project = Ausgangsstand plus Muster, danach .gitignore neu zusammensetzen
  set_ignore_99() {
    { cat "$E2E_92/ignore.bak"; [ $# -eq 0 ] || printf '%s\n' "$@"; } > "$ALT_99/.gitignore.project"
    way_b_99 'bash scripts/factory-sync.sh --compose' >/dev/null
  }
  # gh-Stub: legt Issue 7 an und hält den Body des Pull Requests fest
  printf '%s\n' '#!/usr/bin/env bash' 'case "$1 $2" in' '  "issue create") [ -z "${GH_FAIL_99:-}" ] || exit 1; echo "https://github.com/acme/alt/issues/7" ;;' \
    '  "pr create") while [ $# -gt 0 ]; do [ "$1" = --body ] && printf "%s" "$2" > "$GH_BODY_99"; shift; done ;;' 'esac' > "$STUB_99/gh"; chmod +x "$STUB_99/gh"
  way_b_99 "$prepare_block_99" >/dev/null
  # kein Exit-Code: `cp -n` meldet je nach Plattform 1, wenn es vorhandene Dateien überspringt
  missing_99=""
  for f_99 in factory.defaults.yml factory.config.yml .gitignore.project .claude/settings.project.json docs/factory/PROJECT-CONTEXT.md; do
    [ -f "$ALT_99/$f_99" ] || missing_99="$missing_99 $f_99"
  done
  assert_true "$([ -z "$missing_99" ]; echo $?)" "#99 Weg B: der Vorbereitungsblock legt Defaults, Fragmente und Vorlagen an ${missing_99:+– fehlt:$missing_99}"
  out_99="$(way_b_99 "set -e; $fetch_block_99")"; rc_99=$?
  assert_exit 0 "$rc_99" "#99 Weg B: factory-sync.sh $VER_92 ohne --adopt und install-hooks.sh im bestehenden Projekt → Exit 0"
  show_failure_99 "$rc_99" "$out_99"
  assert_true "$([ "$(cat "$ALT_99/README.md" "$ALT_99/CLAUDE.md")" = "$(printf 'eigenes readme\neigene regeln')" ]; echo $?)" "#99 Weg B: README.md und CLAUDE.md des Projekts bleiben unverändert"
  assert_contains_286 "$(cat "$ALT_99/.gitignore")" 'node_modules' "#99 Weg B: eigene .gitignore-Einträge bleiben erhalten"
  assert_contains_286 "$(cat "$ALT_99/.claude/settings.json")" 'Bash(eigenes-tool)' "#99 Weg B: eigene Claude-Einstellungen bleiben erhalten"
  assert_true "$([ -n "$ignore_block_99" ] && [ -z "$(way_b_99 "$ignore_block_99")" ]; echo $?)" "#99 Weg B: ohne störende Ignore-Muster meldet die Prüfung nichts"
  cp "$ALT_99/.gitignore.project" "$E2E_92/ignore.bak"
  set_ignore_99 '.claude/' '*.lock'
  out_99="$(way_b_99 "$ignore_block_99")"
  assert_contains_286 "$out_99" 'factory.lock' "#99 Weg B: ein Ignore-Muster *.lock wird vor dem Commit gemeldet"
  assert_contains_286 "$out_99" '.claude/commands/' "#99 Weg B: ein Ignore-Muster .claude/ wird vor dem Commit gemeldet"
  for pattern_99 in CLAUDE.md .claude/settings.json factory.config.yml; do
    set_ignore_99 "$pattern_99"
    # im Fixture schon getrackte Dateien ignoriert Git nicht; der Fall zählt für noch nicht getrackte
    (cd "$ALT_99" && git rm -q --cached --ignore-unmatch "$pattern_99")
    assert_contains_286 "$(way_b_99 "$ignore_block_99")" "$pattern_99" "#99 Weg B: ein Ignore-Muster $pattern_99 wird vor dem Commit gemeldet"
  done
  set_ignore_99 '*.lock' '!factory.lock' '.claude/*' '!.claude/commands' '!.claude/agents' '!.claude/hooks' '!.claude/settings*.json'
  out_99="$(way_b_99 "$ignore_block_99")"
  assert_true "$([ -n "$ignore_block_99" ] && [ -z "$out_99" ]; echo $?)" "#99 Weg B: Ausnahmen wie !factory.lock werden nicht gemeldet ${out_99:+– $(head -3 <<< "$out_99" | tr '\n' ';')}"
  set_ignore_99
  assert_true "$([ -n "$ignore_block_99" ] && [ -z "$(way_b_99 "$ignore_block_99")" ]; echo $?)" "#99 Weg B: nach dem Bereinigen von .gitignore.project und --compose ist die Prüfung wieder leer"
  out_99="$(way_b_99 "set -e; $publish_block_99")"; rc_99=$?
  assert_exit 0 "$rc_99" "#99 Weg B: Commit und Push des Branches mit installierten Hooks → Exit 0"
  show_failure_99 "$rc_99" "$out_99"
  PR_BODY="$(cat "$E2E_92/pr-body" 2>/dev/null)" PR_HEAD_REF=chore/factory-einbinden bash "$FACTORY_ROOT/scripts/checks/pr-closes-keyword-check.sh" >/dev/null 2>&1
  assert_exit 0 "$?" "#99 Weg B: der Pull Request schließt sein Issue, das Gate pr-closes-issue ist grün"
  rm -f "$E2E_92/pr-body"
  issue_and_pr_99="$(sed -n '/gh issue create/,$p' <<< "$publish_block_99")"
  GH_FAIL_99=1 way_b_99 "$issue_and_pr_99" >/dev/null
  assert_true "$([ -n "$issue_and_pr_99" ] && [ ! -e "$E2E_92/pr-body" ]; echo $?)" "#99 Weg B: scheitert das Anlegen des Issues, entsteht kein Pull Request"
  # Konfliktfall: eine gleichnamige Datei stoppt den ganzen Block; mit --adopt wiederholt, sind auch die Hooks da
  KONFLIKT_99="$E2E_92/konflikt"; mkdir -p "$KONFLIKT_99/scripts" && git -C "$KONFLIKT_99" init -q -b main
  echo "echo eigenes skript" > "$KONFLIKT_99/scripts/start-work.sh"
  way_b_99 "$prepare_block_99" "$KONFLIKT_99" >/dev/null
  out_99="$(way_b_99 "$fetch_block_99" "$KONFLIKT_99")"; rc_99=$?
  assert_true "$([ "$rc_99" -ne 0 ] && grep -qF 'scripts/start-work.sh' <<< "$out_99" && ! grep -qF 'install-hooks.sh' <<< "$out_99"; echo $?)" "#99 Weg B: eine gleichnamige Datei bricht den Block mit Dateiliste ab, ohne Folgefehler"
  adopt_block_99="$(sed 's/"$VERSION"/"$VERSION" --adopt/' <<< "$fetch_block_99")"
  out_99="$(way_b_99 "$adopt_block_99" "$KONFLIKT_99")"; rc_99=$?
  assert_true "$([ "$rc_99" -eq 0 ] && [ "$adopt_block_99" != "$fetch_block_99" ] && [ -x "$KONFLIKT_99/.git/hooks/pre-push" ]; echo $?)" "#99 Weg B: derselbe Block mit --adopt holt die Version und installiert die Hooks"
  show_failure_99 "$rc_99" "$out_99"
  # Projekt mit eigener CI, eigener Config und fremder Hook-Verwaltung (husky): Vorlagen überschreiben nichts, der Block
  # endet mit Fehler und nennt die Auswege, statt ein Projekt ohne Hooks als fertig zu melden
  HUSKY_99="$E2E_92/husky"; mkdir -p "$HUSKY_99/.github/workflows" && git -C "$HUSKY_99" init -q -b main
  git -C "$HUSKY_99" config core.hooksPath .husky
  echo "name: eigene-ci" > "$HUSKY_99/.github/workflows/ci.yml"; printf 'commands:\n  lint: "eigener-lint"\n' > "$HUSKY_99/factory.config.yml"
  way_b_99 "$prepare_block_99" "$HUSKY_99" >/dev/null
  assert_true "$([ "$(cat "$HUSKY_99/.github/workflows/ci.yml" "$HUSKY_99/factory.config.yml")" = "$(printf 'name: eigene-ci\ncommands:\n  lint: "eigener-lint"')" ]; echo $?)" "#99 Weg B: eigene ci.yml und factory.config.yml bleiben unverändert"
  out_99="$(way_b_99 "$fetch_block_99" "$HUSKY_99")"; rc_99=$?
  assert_true "$([ "$rc_99" -ne 0 ] && [ -f "$HUSKY_99/factory.lock" ] && [ ! -x "$HUSKY_99/.git/hooks/pre-push" ]; echo $?)" "#99 Weg B: bei gesetztem core.hooksPath ist die Version da, der Block endet aber mit Fehler"
  assert_contains_286 "$out_99" "git config --unset core.hooksPath" "#99 Weg B: die Meldung nennt den Ausweg, core.hooksPath zu entfernen"
  assert_contains_286 "$out_99" "in '.husky' einbinden" "#99 Weg B: die Meldung nennt den Ausweg, die Checks in husky einzubinden"
  # Projekt ohne .gitignore: die Vorlage mit .env.local kommt an
  LEER_99="$E2E_92/ohne-gitignore"; mkdir -p "$LEER_99"
  (cd "$LEER_99" && FACTORY="$FACTORY_ROOT" bash -c "$prepare_block_99") >/dev/null 2>&1
  assert_contains_286 "$(cat "$LEER_99/.gitignore.project" 2>/dev/null)" '.env.local' "#99 Weg B: ohne eigene .gitignore gilt die Vorlage mit .env.local"
  rm -rf "$E2E_92"
else
  skip_yq "#92 AK2.7b: Offline-Nachweis --init"
  skip_yq "#99 Weg B: Offline-Nachweis bestehendes Projekt"
fi

# ─── Factory-Issue #109: Poll-Skript, Label-Zustandsmaschine und Token entfernt (Factory-ADR-068 §2) ───────────────────
# Die Begriffe entstehen zur Laufzeit, damit diese Datei die Grep-Regel (AK109.1) nicht selbst trifft.
echo ""
t_poll_109="factory"; t_poll_109+="-poll"
echo "#109 ${t_poll_109} entfernt:"
t_lbl_109="factory"; t_lbl_109+="::"
t_tok_109="FACTORY_CREATE"; t_tok_109+="_ISSUE_TOKEN"

# AK109.1: einziger Treffer außerhalb der Historie ist CHANGELOG.md
hits_109="$(cd "$FACTORY_ROOT" && git grep -l -e "$t_poll_109" -e "$t_lbl_109" -e "$t_tok_109" -- ':!tasks/' ':!docs/specs/' ':!docs/factory/lessons/' ':!docs/factory/adr/' 2>/dev/null)"
assert_true "$([[ "$hits_109" == "CHANGELOG.md" ]]; echo $?)" "#109 AK109.1: Grep-Regel trifft nur CHANGELOG.md (Treffer: ${hits_109//$'\n'/ })"

# AK109.2: gelöschte Dateien fehlen und stehen nicht in OWNERSHIP.md
for gone_109 in "scripts/${t_poll_109}.sh" ".github/workflows/${t_poll_109}.yml" scripts/checks/tests/factory-lock-103-tests.sh; do
  assert_true "$([[ ! -e "$FACTORY_ROOT/$gone_109" ]]; echo $?)" "#109 AK109.2: $gone_109 existiert nicht mehr"
  assert_true "$(! grep -qF -- "$gone_109" "$FACTORY_ROOT/docs/factory/OWNERSHIP.md"; echo $?)" "#109 AK109.2: OWNERSHIP.md nennt $gone_109 nicht"
done
OWNERSHIP_FILE="$FACTORY_ROOT/docs/factory/OWNERSHIP.md" FACTORY_LOCK_FILE="$NO_LOCK_FILE" bash "$OWN_CHECK_426" >/dev/null 2>&1
assert_exit 0 "$?" "#109 AK109.2: ownership-check läuft fehlerfrei"

# AK109.5: ADR-Pflege
adr_dir_109="$FACTORY_ROOT/docs/factory/adr"
assert_true "$(grep -qF 'Superseded by [ADR-068]' "$adr_dir_109"/008-*.md; echo $?)" "#109 AK109.5: ADR-008 trägt Status „Superseded by ADR-068“"
assert_true "$(grep -qE '^\| 008 .*Superseded by ADR-068' "$adr_dir_109/README.md"; echo $?)" "#109 AK109.5: ADR-Index führt ADR-008 als Superseded by ADR-068"
for adr_109 in 013 018 045 063; do
  assert_true "$(grep -qzE 'gegenstandslos seit[[:space:]>]*\[?ADR-068' "$adr_dir_109"/${adr_109}-*.md; echo $?)" "#109 AK109.5: ADR-$adr_109 trägt Nachtrag „gegenstandslos seit ADR-068“"
done
for ea_109 in E-A1 E-A2 E-A3; do
  assert_true "$(grep -qF -- "$ea_109" "$adr_dir_109"/068-*.md; echo $?)" "#109 AK109.5: ADR-068 nennt $ea_109"
done
assert_true "$(! grep -rqF 'bis die Entfernung gemergt ist' "$adr_dir_109"; echo $?)" "#109 AK109.5: Vorab-Hinweise „bis die Entfernung gemergt ist“ sind ersetzt"

# AK109.7: der CHANGELOG-Abschnitt des Releases mit #109 (v0.11.0) trägt den Konsumenten-Hinweis. Bis zum Release stand
# er unter „Unreleased“; der Abschnitt kommt aus derselben Extraktion wie die Release Notes (factory-release-check.sh
# --notes), damit der Test beim Umbenennen nicht wieder an einer Überschrift hängt (#126).
rel_109="$(FACTORY_DIR="$FACTORY_ROOT" bash "$FACTORY_ROOT/scripts/factory-release-check.sh" --notes v0.11.0 2>/dev/null | tr '\n' ' ' | tr -s ' ')"
assert_contains_286 "$rel_109" "$t_poll_109 und \`$t_tok_109\` entfallen" "#109 AK109.7: v0.11.0 nennt die Entfernung von ${t_poll_109} und Token"
assert_contains_286 "$rel_109" 'Factory-ADR-068, #109' "#109 AK109.7: v0.11.0 verweist auf ADR-068 und #109"
assert_contains_286 "$rel_109" 'factory-sync.sh' "#109 AK109.7: v0.11.0 nennt das Löschen per factory-sync.sh"
assert_contains_286 "$rel_109" 'F8' "#109 AK109.7: v0.11.0 nennt F8 als Ablage für Funde aus CI"

# ─── Factory-Issue #147: Doku zum ADR-Kollisions-Gate (OWNERSHIP.md, Nachtrag in ADR-063) ───────────────────────────
echo ""
echo "#147 Doku zum ADR-Kollisions-Gate:"
own_row_147="$(grep -F '| `scripts/checks/adr-number-collision-check.sh` |' "$FACTORY_ROOT/docs/factory/OWNERSHIP.md")"
assert_contains_286 "$own_row_147" '`docs/factory/adr/`' "#147: OWNERSHIP.md nennt für das Gate docs/factory/adr/"
assert_contains_286 "$own_row_147" '`docs/adr/`' "#147: OWNERSHIP.md nennt für das Gate docs/adr/"

addendum_147="$(md_section "$FACTORY_ROOT/docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md" \
  '## Nachtrag 2026-12-26 · Kollisions-Gate prüft auch Projekt-ADRs (Spec #147)' | tr '\n' ' ' | tr -s ' ')"
assert_contains_286 "$addendum_147" 'seit nothra/tch-gastro-services#321 `ADR-064`' \
  "#147: der Nachtrag zu Q3 nennt die neue Nummer der Deploy-Freeze-ADR"
assert_contains_286 "$addendum_147" '`032` bezeichnet dort nur noch die Session-Rotation' \
  "#147: der Nachtrag zu Q3 ordnet 032 allein der Session-Rotation zu"
assert_contains_286 "$addendum_147" 'auch die Projekt-ADRs eines Konsumenten in `docs/adr/`' \
  "#147: der Nachtrag hält die Prüfung von docs/adr/ im Konsumenten fest"
assert_contains_286 "$addendum_147" 'Nummernfolgen bleiben nach D8 getrennt' "#147: der Nachtrag hält die getrennten Nummernfolgen fest"
assert_contains_286 "$addendum_147" '**Nicht konfigurierbar:**' "#147: der Nachtrag begründet, warum das Verzeichnis fest ist"

# ─── Factory-Issue #94: Hinweis auf öffentliche Funde in QUICKSTART.md und README.md (AK94.9) ──────────────────────
echo ""
echo "#94 Hinweis auf öffentliche Funde in QUICKSTART und README:"

HINT_94=(
  'Öffentlich sichtbar'
  'etwas zur Factory, etwa einen Fehler, eine Verbesserung oder ein Learning'
  'öffentlichen Repo `nothra/dev-factory`'
  'auch aus einem privaten Projekt'
  'der Name deines Repos'
  'Das lässt sich nicht abschalten'
  'Mit dem Einbinden der Factory erklärst du dich damit einverstanden'
  '(docs/factory/guidelines/git-workflow.md)'
)
# before_step_94 <datei> <überschrift> <anker> – Abschnitt bis zum ersten Einbindungsschritt, geflacht und ohne
# Blockzitat-Zeichen; leer, wenn der Anker fehlt (fail-closed)
before_step_94() {
  local text
  text="$(md_section "$1" "$2" | sed 's/^> //' | tr '\n' ' ' | tr -s ' ')"
  if [[ "$text" == *"$3"* ]]; then printf '%s\n' "${text%%"$3"*}"; fi
}
# assert_hint_94 <datei> <überschrift> <anker> – jede Aussage steht vor dem Anker; ohne das Blockzitat fehlt jede
assert_hint_94() {
  local file="$FACTORY_ROOT/$1" text mutant statement
  text="$(before_step_94 "$file" "$2" "$3")"
  mutant="$(mktemp)"
  grep -v '^>' "$file" > "$mutant"
  for statement in "${HINT_94[@]}"; do
    assert_contains_286 "$text" "$statement" "#94 AK94.9: $1 nennt '$statement' vor dem ersten Einbindungsschritt"
    assert_true "$(! grep_in "$(before_step_94 "$mutant" "$2" "$3")" -qF -- "$statement"; echo $?)" \
      "#94 AK94.9 (Mutation): $1 ohne Hinweis → '$statement' fehlt"
  done
  rm -f "$mutant"
}
assert_hint_94 QUICKSTART.md '## 3. Factory einbinden' '### Weg A'
assert_hint_94 README.md '## Wie man die Factory einbindet' '- **Neues Projekt:**'

# ── #157 AK157.2: SECURITY.md nennt den vertraulichen Meldeweg ──
echo ""
echo "#157 SECURITY.md:"

SECURITY_157="$FACTORY_ROOT/SECURITY.md"
# assert_security_157 <beschreibung> <absatz-anfang> <aussage>… – vollständig; ohne den Absatz fehlt jede Aussage
assert_security_157() {
  local desc="$1" head="$2"
  shift 2
  assert_guarded "#157 AK157.2: SECURITY.md $desc" "$SECURITY_157" flat_286 without_paragraph "$head" "$@"
}
assert_security_157 'rät von öffentlichen Wegen ab' '**Bitte melde' \
  'nicht über öffentliche GitHub-Issues, Pull Requests oder Diskussionen'
assert_security_157 'nennt den Meldeweg' '- **GitHub Private Vulnerability Reporting' '„Security" → „Report a vulnerability"'
assert_security_157 'nennt die benötigten Angaben' '- Art der Schwachstelle' \
  'Art der Schwachstelle' 'Betroffene Datei, Skript oder Skill und Factory-Version' 'Schritte zum Reproduzieren' 'Mögliche Auswirkung'
assert_security_157 'beschreibt die Reaktion' '- **Eingangsbestätigung' 'Eingangsbestätigung' 'innerhalb von 7 Tagen' 'sobald ein Fix veröffentlicht ist'
assert_security_157 'beschreibt den Geltungsbereich' '- Ausführung fremder Inhalte' \
  'Ausführung fremder Inhalte' 'Umgang mit Secrets und Zugangsdaten' 'Umgehung von Gates und Schutzmechanismen' \
  'Daten, die aus einem Konsumenten ins Factory-Repo gelangen'
assert_security_157 'grenzt den Geltungsbereich ab' '**Nicht im Geltungsbereich:**' 'Nicht im Geltungsbereich'
assert_security_157 'beschreibt die Offenlegung' 'Bitte gib uns angemessene Zeit' 'bevor du sie öffentlich machst'
own_side_426 project SECURITY.md
assert_true "$?" "#157 AK157.2: SECURITY.md steht in OWNERSHIP.md auf Seite project"

# AK157.6 im Eigenbetrieb: hier gilt die .gitignore dieses Repos, nicht nur das ausgelieferte Fragment
assert_true "$([ "$(tracked_after_add "$FACTORY_ROOT/.gitignore")" = ".gitignore" ]; echo $?)" \
  "#157 AK157.6: git add -A nimmt im Factory-Repo logs/vertraulich-<task-id>.md nicht auf"
ignore_157="$(mktemp)"
grep -vxF 'logs/' "$FACTORY_ROOT/.gitignore" > "$ignore_157"
assert_contains_286 "$(tracked_after_add "$ignore_157")" 'logs/vertraulich-1.md' \
  "#157 AK157.6 (Mutation): ohne 'logs/' in der .gitignore würde die Datei aufgenommen"
rm -f "$ignore_157"

# ─── Factory-Issues #156/#117 · projekteigene Dateien ────────────────────────
# Die ausgelieferte Testgruppe factory-lock-156 liest nur Dateien der Seite `factory`; der Rest des Scopes steht hier.
own_side_426 factory docs/factory/GLOSSAR.md
assert_true "$?" "#156 AK5: GLOSSAR.md steht in OWNERSHIP.md auf Seite factory"
for file_156 in README.md QUICKSTART.md factory.config.yml factory.defaults.yml templates .github; do
  # Exit 1 = keine Fundstelle; eine fehlende Datei ergibt Exit 2 und damit rot
  grep -rnE 'Stage[ -][0-9]|CI-Stage|FACTORY_STAGE|Phase ([3-9]|2b|[12]: *`?/)' "$FACTORY_ROOT/$file_156" >/dev/null 2>&1
  assert_exit 1 $? "#156 AK6/AK7/AK14: $file_156 existiert und nutzt keine frühere Bezeichnung"
done
assert_contains_286 "$(flat_286 "$FACTORY_ROOT/README.md")" 'danach geht es manuell mit `/review` weiter' \
  "#156 AK12: README.md beschreibt den Bug-Fix-Weg wie OPERATING.md"
assert_contains_286 "$(flat_286 "$FACTORY_ROOT/README.md")" '](docs/factory/GLOSSAR.md)' "#156 AK5: README.md verweist auf das Glossar"
assert_true "$([ -f "$FACTORY_ROOT/.gitignore" ] && ! grep -qF 'pipeline-stuck' "$FACTORY_ROOT/.gitignore"; echo $?)" \
  "#117 AK4: die zusammengesetzte .gitignore nennt den Stuck-Report nicht mehr"

# ─── Ergebnis ────────────────────────────────────────────────────────────────
print_summary
