#!/usr/bin/env bash
# run-pipeline.sh – Runner der automatischen Pipeline
#
# Verwendung: bash scripts/run-pipeline.sh <task-id> [--dry-run] [--no-telemetry]
# Beispiel:   bash scripts/run-pipeline.sh 42
# Dry-run:    bash scripts/run-pipeline.sh 42 --dry-run
# Ohne OTEL:  bash scripts/run-pipeline.sh 42 --no-telemetry
#
# Orchestriert die vollständige Factory-Pipeline deterministisch.
# Agenten werden aufgerufen – nicht umgekehrt.
#
# Voraussetzung: claude CLI muss installiert UND authentifiziert sein.
#   Die Pipeline ruft die CLI nicht-interaktiv auf (--print) – dort läuft KEIN
#   OAuth-Login-Flow. Die Authentifizierung muss also vorab bestehen: entweder
#   ANTHROPIC_API_KEY gesetzt oder ein gültiger Keychain-Login (claude /login in
#   einem interaktiven Terminal). Fehlt beides, meldet jeder Sub-Aufruf
#   "Not logged in" und die Pipeline bricht ab.
#
# KOSTEN-HINWEIS: Die Pipeline führt pro Feature 6+ Claude-Sessions hintereinander aus.
# Das verbraucht deutlich mehr Token als interaktive Nutzung.
# Kostenkontrolle über mehrere Variablen (unten konfigurierbar):
#   CLAUDE_MODEL_HEAVY – Modell für schwere Schritte (Default: factory.defaults.yml → model_tiers.heavy)
#   CLAUDE_MODEL_LIGHT – Modell für leichte Schritte (Default: factory.defaults.yml → model_tiers.light)
#   CLAUDE_MODEL       – globaler Override für ALLE Skills (hebt die Tiers auf)
#   MAX_TURNS          – begrenzt agentic Loops pro Skill-Aufruf

set -euo pipefail

RUN_STARTED_AT=$SECONDS   # Bezug der Gesamtlaufzeit in den Statuszeilen (#118); SECONDS kann aus der Umgebung vorbelegt sein

FACTORY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Geteilter Verdict-Helper (ADR-019 §4): EINE Verdict-Erkennung für den Report-Guard
# in run_skill() UND für pipeline_summary() – damit beide nicht auseinanderdriften.
# shellcheck source=scripts/lib/report-verdict.sh
source "$FACTORY_DIR/scripts/lib/report-verdict.sh"

# Größenabhängige Tier-Wahl (ADR-038): measure_size/select_tier als reine, testbare
# Funktionen ausgelagert – von get_model genutzt, im Test-Harness ohne claude-Lauf geprüft.
# shellcheck source=scripts/lib/tier-select.sh
source "$FACTORY_DIR/scripts/lib/tier-select.sh"

# Deterministische Endzustands-Verifikation (ADR-040): evaluate_final_state/verify_final_state
# als reine bzw. I/O-Funktion ausgelagert – agenten-signal-unabhängiger Backstop vor der
# Erfolgs-Ausgabe. Im Test-Harness ohne echtes Repo/GitHub prüfbar (git/gh injizierbar).
# shellcheck source=scripts/lib/verify-final-state.sh
source "$FACTORY_DIR/scripts/lib/verify-final-state.sh"

# Telemetrie-Ernte je Lauf (ADR-049): harvest_telemetry_csv als reine, testbare Funktion
# ausgelagert – der Orchestrator ruft, er rechnet nicht. Gegen eine anonymisierte Fixture
# ohne echten claude-Lauf prüfbar.
# shellcheck source=scripts/lib/telemetry-harvest.sh
source "$FACTORY_DIR/scripts/lib/telemetry-harvest.sh"
# Gate-Kommandos aus factory.config.yml (commands.*), Env-Override vorrangig (nothra/tch-gastro-services#431).
# shellcheck source=scripts/lib/gate-config.sh
source "$FACTORY_DIR/scripts/lib/gate-config.sh"

# ─── Argumente prüfen ────────────────────────────────────────────────────────

DRY_RUN=false
# Telemetrie ist Teil des regulären Laufs und per Default AN (ADR-049 §E3): eine Historie,
# die von der Wahl des Befehls abhängt, hat Lücken genau dann, wenn es eilig war.
TELEMETRY=true
TASK_ID=""

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=true ;;
    --no-telemetry) TELEMETRY=false ;;
    -*) echo -e "${RED}Fehler:${NC} Unbekannte Option: $arg"; exit 1 ;;
    *)  TASK_ID="$arg" ;;
  esac
done

if [ -z "$TASK_ID" ]; then
  echo -e "${RED}Fehler:${NC} Task-ID erforderlich"
  echo "Verwendung: bash scripts/run-pipeline.sh <task-id> [--dry-run] [--no-telemetry]"
  exit 1
fi

TASK_FILE=$(find "$FACTORY_DIR/tasks" -name "task-${TASK_ID}-*.md" | head -1)

if [ -z "$TASK_FILE" ]; then
  echo -e "${RED}Fehler:${NC} Keine Task-Datei für ID ${TASK_ID} gefunden"
  echo "Erstelle sie zuerst: bash scripts/start-work.sh ${TASK_ID} <beschreibung>"
  exit 1
fi

echo ""
echo -e "${BLUE}╔═══════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Factory Pipeline – Task ${TASK_ID}          ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════╝${NC}"
echo ""

# ─── Telemetrie aktivieren (ADR-049 §E2/§E3) ─────────────────────────────────
# Der Console-Exporter statt eines lokalen Collectors: ein nicht laufender Collector
# verlöre die Daten STILL, und „läuft nicht" ist sein Normalzustand. Bewusst OHNE
# OTEL_METRIC_EXPORT_INTERVAL – gemessen am 2026-09-11 (CLI 2.1.267) flusht die CLI beim
# Prozess-Ende genau einmal vollständig; ein gesetztes Intervall erzeugt nur zusätzliche
# Zyklen mit denselben kumulativen Werten (der Ernte-Seam entdoppelt sie, aber der Roh-Log
# wächst unnötig).
RUN_TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
TELEMETRY_RAW_LOG=""
TELEMETRY_CSV=""
TELEMETRY_PERSISTED=false

# --dry-run macht keine echten claude-Aufrufe (run_skill kehrt vor der Retry-Schleife
# zurück) – Aktivierung und das Anlegen der leeren Roh-Log-Datei unter tasks/ wären dort
# reine Nebenwirkung ohne jeden Nutzen (Review-Nitpick, nothra/tch-gastro-services#334-Rework).
if [ "$TELEMETRY" = true ] && [ "$DRY_RUN" = false ]; then
  export CLAUDE_CODE_ENABLE_TELEMETRY=1
  export OTEL_METRICS_EXPORTER=console
  # Der Roh-Output trägt user.email und Account-IDs (ADR-049 §E5) und ist ein temporäres
  # Zwischenprodukt: `*.tmp.txt` ist gitignoret, der EXIT-Trap löscht ihn.
  TELEMETRY_RAW_LOG="$FACTORY_DIR/tasks/telemetry-raw-${TASK_ID}-${RUN_TIMESTAMP}.tmp.txt"
  TELEMETRY_CSV="$FACTORY_DIR/tasks/telemetry-${TASK_ID}-${RUN_TIMESTAMP}.csv"
  if ! : > "$TELEMETRY_RAW_LOG" 2>/dev/null; then
    echo -e "${YELLOW}⚠${NC} Roh-Log nicht anlegbar – Telemetrie für diesen Lauf aus (fail-open)"
    TELEMETRY=false
  fi
fi

# ─── Hilfsfunktionen ─────────────────────────────────────────────────────────

# Statuszeilen zwischen den Schritten (#118). Ein Schritt ist ein Skill-Aufruf samt Gates und Verdict-Auswertung; nach dem
# letzten Skill heißt der laufende Schritt „Abschluss". Leer = kein Schritt läuft, also auch keine Abbruchzeile.
CURRENT_STEP=""
STEP_STARTED_AT=0

# format_duration <sekunden> – `4m12s`, ab einer Stunde `1h02m03s`
format_duration() {
  local hours=$(($1 / 3600)) minutes=$(($1 % 3600 / 60)) seconds=$(($1 % 60))
  if [ "$hours" -gt 0 ]; then
    printf '%dh%02dm%02ds' "$hours" "$minutes" "$seconds"
  else
    printf '%dm%02ds' "$minutes" "$seconds"
  fi
}

# print_step_status <abgeschlossen|abgebrochen> [zusatz] – eine Zeile zum laufenden Schritt. Farbfrei, damit sie sich
# unverändert weitergeben lässt. Aufrufer hängen `|| true` an: die Anzeige darf den Lauf nicht beeinflussen.
print_step_status() {
  printf '%s %s %s (%s) · gesamt %s%s\n' "$(date +%H:%M:%S)" "$CURRENT_STEP" "$1" \
    "$(format_duration $((SECONDS - STEP_STARTED_AT)))" "$(format_duration $((SECONDS - RUN_STARTED_AT)))" "${2:-}"
}

begin_step() {
  CURRENT_STEP="$1"
  STEP_STARTED_AT=$SECONDS
}

# finish_step <nächster-schritt> – laufenden Schritt melden und den nächsten beginnen. Der Beginn schon hier (nicht erst in
# run_skill) deckt „Abschluss" ab, der kein Skill ist, und Abbrüche zwischen zwei Schritten.
finish_step() {
  print_step_status "abgeschlossen" " · als Nächstes: $1" || true
  begin_step "$1"
}

# Ein Prädikat, damit angekündigter Nachfolger und tatsächlicher Start von Schritt 7 nicht auseinanderlaufen.
pr_shepherd_enabled() {
  [ "${PR_SHEPHERD:-false}" = "true" ]
}

# Farbfreie Kopie der Schritt-Marker-Zeile in den Roh-Log. Der Ernte-Seam ordnet die
# darauf folgenden Messwerte diesem Schritt zu (AK3) – die Terminal-Zeile trägt
# ANSI-Codes und taugt als Anker nicht.
telemetry_note_step() {
  [ "$TELEMETRY" = true ] || return 0
  printf '→ Starte: /%s %s (model: %s, max %s turns)\n' "$1" "$2" "$3" "$4" \
    >> "$TELEMETRY_RAW_LOG" 2>/dev/null || true
}

# Sink für den claude-Output: mit Telemetrie zusätzlich in den Roh-Log, ohne unverändert
# durchgereicht (AK4 – ein abgeschalteter Lauf verhält sich wie vor dieser Task).
telemetry_capture() {
  if [ "$TELEMETRY" = true ]; then
    tee -a "$TELEMETRY_RAW_LOG" 2>/dev/null
  else
    cat
  fi
}

# Roh-Output verwerfen: er trägt Personendaten und wird nie getrackt (ADR-049 §E5).
telemetry_cleanup() {
  [ -n "$TELEMETRY_RAW_LOG" ] || return 0
  rm -f "$TELEMETRY_RAW_LOG" 2>/dev/null || true
}

# Gemeinsame Aufräum-Logik für jeden der vier Fail-Open-Ausstiege in telemetry_persist():
# die bereits geerntete CSV verwerfen und den Grund melden. Nur die Meldung unterscheidet
# sich je Ausstieg – vorher an vier Stellen dasselbe `rm -f … || true` + `echo` dupliziert
# (Refactor-Pass, clean-code.md „Keine Code-Duplikation"). `return 0` bleibt bewusst am
# jeweiligen Aufruf-Ort: aus einer Helper-Funktion zurückzukehren beendet nicht den Aufrufer.
telemetry_discard_csv() {
  rm -f "$TELEMETRY_CSV" 2>/dev/null || true
  echo -e "${YELLOW}⚠${NC} $1"
}

# Ernte + Commit + Push der CSV (ADR-049 §E4). Idempotent: der reguläre Aufrufort zwischen
# /codify und /pr-shepherd greift zuerst, der EXIT-Trap ist nur noch für den Abbruchfall da
# (spec-334, Fehlerszenario 2 – der teuerste Lauf ist der interessanteste).
#
# Durchgehend fail-open (AK6): weder ein Format-Drift noch ein gescheiterter Commit/Push
# darf den Exit-Code des Laufs verändern. Bei Default an ist das keine Höflichkeit mehr,
# sondern Bedingung – eine Messung, die einen erfolgreichen Lauf scheitern lässt, wäre
# schlimmer als keine Messung.
telemetry_persist() {
  [ "$TELEMETRY" = true ] || return 0
  [ "$TELEMETRY_PERSISTED" = false ] || return 0
  [ "$DRY_RUN" = false ] || return 0
  TELEMETRY_PERSISTED=true

  echo ""
  echo -e "${YELLOW}→ Telemetrie ernten (ADR-049)${NC}"

  # Fail-closed auf der Messseite (§E2): erkennt der Seam kein Console-Format, entsteht
  # KEINE Datei. Ein leeres oder halbes Artefakt wäre irreführender als gar keins.
  if ! harvest_telemetry_csv "$TELEMETRY_RAW_LOG" "$RUN_TIMESTAMP" "$TASK_ID" > "$TELEMETRY_CSV" 2>/dev/null; then
    telemetry_discard_csv "Keine auswertbaren OTEL-Messwerte im Lauf-Log – keine CSV geschrieben"
    return 0
  fi

  # Gezieltes Staging: scripts/factory-commit.sh macht `git add -A` und würde bei einem
  # Abbruch mitten im Lauf halbfertige Agenten-Änderungen mitcommitten.
  # Vorbedingung leerer Index: nur dann darf der Rollback unten (reset auf head_before)
  # laufen, ohne fremde Staging-Arbeit zu verwerfen.
  # Review-Finding (Kritisch, nothra/tch-gastro-services#334-Rework): jeder frühe Ausstieg ab hier muss die bereits auf
  # die Platte geschriebene CSV wieder entfernen – sonst bleibt sie als UNTRACKED Datei liegen,
  # macht den Arbeitsbaum dirty und lässt `verify_final_state` (ADR-040) genau den Lauf als
  # gescheitert melden, den AK6/AK7 als „fail-open, sauberer Baum" garantieren sollen.
  if ! git -C "$FACTORY_DIR" diff --cached --quiet 2>/dev/null; then
    telemetry_discard_csv "Index nicht leer – Telemetrie-Commit übersprungen (fail-open)"
    return 0
  fi

  # Review-Finding (Kritisch, Runde 2): der Commit trägt eine EXPLIZITE Identität statt sich
  # auf ambiente `user.email`/`user.name`-Konfiguration zu verlassen. Auf einer
  # Entwickler-Maschine (globales ~/.gitconfig, oder – wie hier empirisch mit einem
  # `ubuntu:24.04`-Container belegt – ein Hostname mit Domainanteil) synthetisiert `git`
  # klaglos eine Fallback-Identität; auf einem frischen `ubuntu-latest`-CI-Runner hat der Hostname keinen
  # Domainanteil, `git` verwirft den Fallback und der blanke Commit scheitert mit „unable to
  # auto-detect email address" – jeder Lauf dort würde die Telemetrie-Ernte fail-open
  # verschlucken, ohne je eine CSV zu persistieren.
  local head_before
  head_before="$(git -C "$FACTORY_DIR" rev-parse HEAD 2>/dev/null || true)"
  if [ -z "$head_before" ] \
     || ! git -C "$FACTORY_DIR" add -- "$TELEMETRY_CSV" 2>/dev/null \
     || ! git -C "$FACTORY_DIR" -c user.email="factory-pipeline@localhost" \
              -c user.name="Development Factory" \
              commit -q -m "chore: telemetrie-messwerte lauf ${RUN_TIMESTAMP} (task ${TASK_ID})" 2>/dev/null; then
    # `git reset` unstaged nur (bringt die Datei zurück auf untracked) – löscht sie NICHT von
    # der Platte. Ohne das anschließende telemetry_discard_csv bliebe genau dieselbe Lücke
    # wie im Index-Zweig oben.
    git -C "$FACTORY_DIR" reset -q -- "$TELEMETRY_CSV" 2>/dev/null || true
    telemetry_discard_csv "Telemetrie-Commit fehlgeschlagen – übersprungen (fail-open)"
    return 0
  fi

  # Entweder committet UND gepusht – oder gar nichts (AK7): verify_final_state prüft dirty
  # Tree UND ungepushte Commits, ein liegengebliebener Commit ließe diesen oder jeden
  # Folgelauf im selben Worktree an der Messung scheitern.
  if ! git -C "$FACTORY_DIR" push -q origin HEAD 2>/dev/null; then
    git -C "$FACTORY_DIR" reset -q --mixed "$head_before" 2>/dev/null || true
    telemetry_discard_csv "Telemetrie-Push fehlgeschlagen – Commit zurückgenommen (fail-open)"
    return 0
  fi

  echo -e "${GREEN}✓${NC} Telemetrie persistiert: $(basename "$TELEMETRY_CSV")"
}

# ── Konfiguration: Single Source of Truth = factory.defaults.yml (ADR-009) ────
# Tier/Turns pro Skill kommen NICHT mehr aus hartkodierten case-Blöcken, sondern
# aus der geschichteten Config (defaults * optionaler Team-Override). yq ist
# Prerequisite (siehe README) – kein Fallback, sonst entstünde wieder Drift.
CONFIG_DEFAULTS="$FACTORY_DIR/factory.defaults.yml"
CONFIG_OVERRIDE="$FACTORY_DIR/factory.config.yml"
FACTORY_CFG=""   # effektive (gemergte) Config, einmal in load_config gefüllt

load_config() {
  if ! command -v yq >/dev/null 2>&1; then
    echo -e "${RED}Fehler:${NC} yq nicht gefunden – Factory-Prerequisite (siehe README)." >&2
    exit 1
  fi
  if [ ! -f "$CONFIG_DEFAULTS" ]; then
    echo -e "${RED}Fehler:${NC} $CONFIG_DEFAULTS fehlt." >&2
    exit 1
  fi
  # Fail-closed Validierung vor jeder Nutzung (ADR-010): ungültige Config bricht den
  # Lauf VOR der ersten Agenten-Aktion ab, statt still auf Defaults zurückzufallen.
  if ! "$FACTORY_DIR/scripts/checks/config-validation-check.sh" "$CONFIG_DEFAULTS" "$CONFIG_OVERRIDE"; then
    echo -e "${RED}Fehler:${NC} Config-Validierung fehlgeschlagen – Lauf abgebrochen." >&2
    exit 1
  fi
  if [ -f "$CONFIG_OVERRIDE" ]; then
    # Override gewinnt: tiefes Merge defaults * override
    FACTORY_CFG=$(yq eval-all '. as $i ireduce ({}; . * $i)' "$CONFIG_DEFAULTS" "$CONFIG_OVERRIDE")
  else
    FACTORY_CFG=$(cat "$CONFIG_DEFAULTS")
  fi
}

# cfg_skill_field <skill> <feld>  – Wert aus skills.<skill>.<feld>, sonst default.<feld>
cfg_skill_field() {
  printf '%s' "$FACTORY_CFG" | yq eval ".skills.\"$1\".$2 // .default.$2" - 2>/dev/null
}

# get_max_turns <skill> [task_id]
# Statisches max_turns; trägt der Skill max_turns_by_size (Factory-ADR-065), wählt select_max_turns
# die Stufe nach derselben Messung wie tier_by_size. max_turns ist dabei Grundbudget und Untergrenze
# jeder Stufe (max(Grundbudget, Stufe), #112), keine Obergrenze. MAX_TURNS aus der Umgebung sticht beim Aufrufer.
get_max_turns() {
  local skill="$1" task_id="${2:-}"
  local base signal
  base="$(cfg_skill_field "$skill" max_turns)"
  signal="$(cfg_skill_field "$skill" max_turns_by_size.signal)"
  if [ -z "$signal" ] || [ "$signal" = "null" ]; then
    echo "$base"
    return
  fi
  select_max_turns "$(measure_size "$signal" "$task_id" "$FACTORY_DIR")" "$base" \
    "$(cfg_skill_field "$skill" max_turns_by_size.mid.from)" \
    "$(cfg_skill_field "$skill" max_turns_by_size.mid.max_turns)" \
    "$(cfg_skill_field "$skill" max_turns_by_size.high.from)" \
    "$(cfg_skill_field "$skill" max_turns_by_size.high.max_turns)"
}

# get_model <skill> [task_id]
# Reihenfolge (ADR-038): CLAUDE_MODEL-Override → tier_by_size (größenabhängig) →
# statisches tier (Fail-Safe) → tier→Modell-Map. task_id wird nur für das proxy-Signal
# (Spec-AK-Zahl) gebraucht; für diff genügt der Repo-Zustand.
get_model() {
  local skill="$1" task_id="${2:-}"
  # 1. Globaler Override: CLAUDE_MODEL setzt das Modell für ALLE Skills (sticht weiterhin).
  if [ -n "$CLAUDE_MODEL" ]; then
    echo "$CLAUDE_MODEL"
    return
  fi
  # Statischer Tier = Fail-Safe-Fallback (heute: heavy bei den dynamischen Skills).
  local tier
  tier="$(cfg_skill_field "$skill" tier)"
  # 2. Größenabhängig, falls tier_by_size gesetzt ist (yq liefert "null"/"" wenn nicht).
  local signal
  signal="$(cfg_skill_field "$skill" tier_by_size.signal)"
  if [ -n "$signal" ] && [ "$signal" != "null" ]; then
    local threshold size
    threshold="$(cfg_skill_field "$skill" tier_by_size.threshold)"
    size="$(measure_size "$signal" "$task_id" "$FACTORY_DIR")"
    tier="$(select_tier "$size" "$threshold" "$tier")"
  fi
  # 3. tier → Modell über die Env-Tiers.
  case "$tier" in
    heavy) echo "$CLAUDE_MODEL_HEAVY" ;;
    *)     echo "$CLAUDE_MODEL_LIGHT" ;;
  esac
}

# spec_precondition_problem <task_id> – Ursache, warum die Spec der Task den Lauf nicht trägt
# (leer = Spec vorhanden mit mindestens einem AK). Dieselbe Spec-Datei und Zählung wie die
# Modell-/Turn-Wahl (spec_file_for/measure_size, F4).
spec_precondition_problem() {
  local task_id="$1"
  if [ -z "$(spec_file_for "$task_id" "$FACTORY_DIR")" ]; then
    printf 'Spec fehlt (docs/specs/spec-%s-*.md)' "$task_id"
    return 0
  fi
  case "$(measure_size proxy "$task_id" "$FACTORY_DIR")" in
    '') printf 'Abschnitt Akzeptanzkriterien fehlt in der Spec' ;;
    0)  printf '0 Akzeptanzkriterien in der Spec' ;;
  esac
  return 0
}

preflight_checks() {
  local errors=0

  # 1. PROJECT-CONTEXT.md auf ungefüllte Platzhalter prüfen
  local context_file="$FACTORY_DIR/docs/factory/PROJECT-CONTEXT.md"
  if [ -f "$context_file" ] && grep -q "{{" "$context_file"; then
    echo -e "${RED}✗${NC} PROJECT-CONTEXT.md contains unfilled placeholders."
    echo "  → Run /setup-project first."
    errors=$((errors + 1))
  fi

  # 2. Spec mit Akzeptanzkriterien ist Vorbedingung des Laufs (Factory-ADR-065 §3): ohne sie
  #    weder Modell- noch Turn-Wahl und keine Abnahme. Gilt für jeden Modus (--dry-run, MAX_TURNS).
  local spec_problem
  spec_problem="$(spec_precondition_problem "$TASK_ID")"
  if [ -n "$spec_problem" ]; then
    echo -e "${RED}✗${NC} Task ${TASK_ID}: ${spec_problem}."
    echo "  → Run /requirements ${TASK_ID} first."
    errors=$((errors + 1))
  fi

  # 3. Git Working Tree prüfen
  if ! git -C "$FACTORY_DIR" diff --quiet 2>/dev/null || \
     ! git -C "$FACTORY_DIR" diff --cached --quiet 2>/dev/null; then
    echo -e "${RED}✗${NC} Git working tree is not clean (uncommitted changes)."
    echo "  → Please commit or stash before running the pipeline."
    errors=$((errors + 1))
  fi

  if [ "$errors" -gt 0 ]; then
    echo ""
    echo -e "${RED}Pre-flight failed. Pipeline aborted.${NC}"
    exit 1
  fi

  # Projekt-Preflight (Factory-ADR-067): nur warnend, nach den blockierenden Prüfungen, vor dem ersten Agenten-Schritt
  run_project_checks_warn "$FACTORY_DIR/scripts/project/checks/preflight.d"

  # 4. Stale Interrupt-Sentinel aus einem früheren Lauf entfernen
  #    (sonst würde der erste Schritt sofort wieder stoppen, siehe ADR-004)
  local sentinel="$FACTORY_DIR/tasks/INTERRUPT-${TASK_ID}.md"
  if [ -f "$sentinel" ]; then
    echo -e "${YELLOW}⚠${NC}  Entferne Interrupt-Sentinel aus vorherigem Lauf: $(basename "$sentinel")"
    rm -f "$sentinel"
  fi

  echo -e "${GREEN}✓${NC} Pre-flight checks passed"
  echo ""
}

# ─── Konfiguration ───────────────────────────────────────────────────────────

# Effektive Config laden (factory.defaults.yml [* factory.config.yml]).
load_config

# Modell-Tiers: WELCHE Modelle hinter heavy/light stehen, kommt aus der Config
# (model_tiers); Env-Var sticht weiterhin (Kosten-Hebel). Tier→Skill-Zuordnung
# und Turns siehe factory.defaults.yml + get_model/get_max_turns.
CLAUDE_MODEL_HEAVY="${CLAUDE_MODEL_HEAVY:-$(printf '%s' "$FACTORY_CFG" | yq '.model_tiers.heavy // "claude-opus-5-6"' -)}"
CLAUDE_MODEL_LIGHT="${CLAUDE_MODEL_LIGHT:-$(printf '%s' "$FACTORY_CFG" | yq '.model_tiers.light // "claude-sonnet-5-6"' -)}"
CLAUDE_MODEL="${CLAUDE_MODEL:-}"                    # Optional: globaler Override für ALLE Skills (sonst gestuft)
MAX_TURNS="${MAX_TURNS:-}"                          # Optional: globaler Override (sonst per-skill via get_max_turns)

MAX_REVIEW_ITERATIONS="${MAX_REVIEW_ITERATIONS:-2}"  # Überschreibbar: MAX_REVIEW_ITERATIONS=3 bash scripts/run-pipeline.sh 42
REVIEW_ITERATION=0

# stop_if_interrupted <task-id> <skill> – stoppt die Pipeline hart, wenn für die Task ein Interrupt signalisiert wurde
# (ADR-004); ein Ort für alle Auswertungszweige von run_skill(). Kein signalisierter Interrupt → Rückkehr zum Aufrufer.
stop_if_interrupted() {
  local rc=0
  bash "$FACTORY_DIR/scripts/checks/interrupt-check.sh" "$1" || rc=$?
  [ "$rc" -ne 0 ] || return 0
  print_resume_hint "$1" "$2"
  exit "$rc"
}

# print_resume_hint <task-id> <skill> – Weg zum Fortsetzen nach einem Stopp in /pr-shepherd (#171). Nur dort: als letzter
# Skill lässt er sich einzeln nachholen, nach jedem früheren Schritt fehlte der Rest der Pipeline.
print_resume_hint() {
  [ "$2" = "pr-shepherd" ] || return 0
  echo "  → Nach dem Beheben: /pr-shepherd $1 in einer Claude-Session ausführen – kein neuer Pipeline-Lauf nötig."
}

# shepherd_final_state – Endzustand mit PR-Invarianten nach einem gescheiterten /pr-shepherd-Versuch (#171); Grund auf stdout
shepherd_final_state() {
  local branch
  branch="$(git -C "$FACTORY_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
  verify_final_state "$branch" true "$FACTORY_DIR"
}

# Erfolgsmeldung von run_skill() an einem Ort (Review-Runde-3-Nitpick N2, nothra/tch-gastro-services#312): stand vor
# nothra/tch-gastro-services#312 einmal im Code, seither an zwei Stellen (report-erzeugender Exit-0-Pfad, Exit-0-Pfad
# der übrigen Skills) – eine reine Textänderung müsste sonst an beiden nachgezogen werden.
print_skill_done() {
  echo -e "${GREEN}✓${NC} /${1} abgeschlossen"
}

# Erfolgsbedingung der zwei report-erzeugenden Skills (ADR-019 §4): Nicht der Exit-Code
# entscheidet, sondern das Artefakt – der Report muss IN DIESEM AUFRUF verändert worden sein
# (Fingerprint gegen den Snapshot von vor dem ersten Versuch, nothra/tch-gastro-services#310) UND einen eindeutigen
# Verdict tragen. Die Bedingung steht nur hier: beide Rückkehrpfade von run_skill() werten
# sie aus, damit die Prüfung symmetrisch ist und run_skill() per Konstruktion nie mit einem
# stale oder verdictlosen Report zurückkehrt (nothra/tch-gastro-services#312 – vor dem Fix sah der Exit-0-Pfad den
# Fingerprint gar nicht an und die Konsumenten in Schritt 2/5 lasen fail-open weiter).
report_is_fresh_and_valid() {
  local skill="$1" task_id="$2" fingerprint_before="$3"
  [ -n "$(report_verdict "$skill" "$task_id")" ] || return 1
  [ "$(report_fingerprint "$skill" "$task_id")" != "$fingerprint_before" ]
}

run_skill() {
  local skill="$1"
  local task_id="$2"
  # Nicht doppelt zu finish_step: beginnt den ersten Schritt und startet die Zeit nach der Telemetrie-Ernte neu (#118)
  begin_step "/$skill"
  local turns="${MAX_TURNS:-$(get_max_turns "$skill" "$task_id")}"
  local model
  model="$(get_model "$skill" "$task_id")"
  echo -e "${YELLOW}→ Starte: /${skill} ${task_id} (model: ${model}, max ${turns} turns)${NC}"

  if [ "$DRY_RUN" = true ]; then
    echo -e "${BLUE}  [DRY-RUN] claude --print ... --model ${model} --max-turns ${turns}${NC}"
    return 0
  fi

  local skill_file="$FACTORY_DIR/.claude/commands/${skill}.md"
  if [ ! -f "$skill_file" ]; then
    echo -e "${RED}Fehler:${NC} Skill-Datei nicht gefunden: $skill_file"
    exit 1
  fi

  # Prompt aus der Slash-Command-Datei aufbereiten. Zwei Dinge, die die interaktive
  # Slash-Command-Mechanik erledigt, müssen wir im --print-Modus selbst tun:
  #   1. $ARGUMENTS (die Task-ID) einsetzen – sonst sieht der Agent den literalen
  #      Platzhalter und lädt keine Task-Datei.
  #   2. Die konkrete Task-Datei als Kontext beilegen. Ersetzt das frühere
  #      `--input-file`, das die claude-CLI nicht kennt (der Aufruf schlug bisher
  #      bei jedem Skill fehl → die Pipeline lief nie durch).
  local skill_body prompt
  skill_body="$(sed "s/\$ARGUMENTS/${task_id}/g" "$skill_file")"
  printf -v prompt '%s\n\n---\n\n# Task-Datei: %s\n\n%s\n' \
    "$skill_body" "$(basename "$TASK_FILE")" "$(cat "$TASK_FILE")"

  # Frische-Referenz für den Report-Guard (nothra/tch-gastro-services#310): Fingerprint der Report-Datei EINMAL vor
  # dem ersten Versuch DIESES Aufrufs. Jeder Durchlauf der Review-Schleife in Schritt 2 erhebt
  # ihn dadurch neu – sonst würde ein in Iteration 1 geschriebener Report die Iteration 2
  # (Turn-Limit vor dem Report) als vermeintlichen Erfolg durchwinken.
  local report_fingerprint_before
  report_fingerprint_before="$(report_fingerprint "$skill" "$task_id")"

  # Retry mit exponentiellem Backoff (z.B. bei Rate-Limit-Fehlern)
  # FACTORY_RUN_MODE=AUTOMATIC signalisiert dem Agenten den nicht-interaktiven Modus:
  # statt eine Entscheidung zu erfragen, löst er einen Interrupt aus (ADR-004).
  local attempt rc
  for attempt in 1 2 3; do
    # Review-Finding (Kritisch, nothra/tch-gastro-services#334-Rework): der Marker MUSS vor JEDEM einzelnen Versuch
    # stehen, nicht nur einmal vor der Schleife. Der Retry-mit-Backoff (Rate-Limit-Fall)
    # startet bei jedem Versuch einen NEUEN claude-Prozess mit einem bei 0 beginnenden
    # OTEL-Counter; ein einziger Marker vor der Schleife hätte alle Versuche unter demselben
    # step_seq zusammengefasst – der Harvest nimmt je Schlüssel das Maximum (korrekt für
    # mehrere Export-Zyklen DESSELBEN Prozesses), und ein gescheiterter erster Versuch wäre
    # dadurch aus der Kostenhistorie verschwunden, statt zu den Kosten des zweiten addiert zu
    # werden. Mit einem Marker je Versuch bekommt jeder Prozess seinen eigenen step_seq –
    # exakt das bereits getestete Muster der Review-Rework-Schleife (mehrere run_skill()-
    # Aufrufe desselben Skills), nur eine Ebene tiefer.
    telemetry_note_step "$skill" "$task_id" "$model" "$turns"
    # Exit-Code `set -e`-sicher einsammeln: beide Rückkehrpfade werten dieselbe
    # Erfolgsbedingung aus, der Exit-Code bestimmt nur noch die Meldung. Ein nacktes
    # `cmd; rc=$?` würde die Shell beenden, bevor der Wert ausgewertet ist.
    #
    # Seit nothra/tch-gastro-services#334 hängt telemetry_capture als Sink dahinter. Unter `pipefail` färbt ein
    # Fehler in JEDEM Glied die Pipeline rot, deshalb wird der Code des Producers über
    # PIPESTATUS[0] gelesen statt über `$?` – ein gescheitertes `tee` (Platte voll)
    # verfälscht so nicht den Skill-Exit-Code (fail-open, AK6). Auf bash 3.2 (macOS-Default)
    # am 2026-09-11 gegengeprüft: Producer-Fehler → 7, Sink-Fehler → 0, beide ok → 0.
    if FACTORY_RUN_MODE=AUTOMATIC claude --print "$prompt" \
        --model "$model" \
        --max-turns "$turns" 2>&1 | telemetry_capture; then
      rc=0
    else
      rc=${PIPESTATUS[0]}
    fi

    # Ein signalisierter Interrupt hat Vorrang vor der Frische-Prüfung (nothra/tch-gastro-services#312): sonst folgten
    # zwei weitere Heavy-Versuche desselben Skills und der Blocker-Eintrag in der Task-Datei
    # entfiele. Im Exit-0-Pfad lief diese Prüfung auch vor nothra/tch-gastro-services#312 schon – nur eben erst hinter
    # einem bedingungslosen `return 0`, das es jetzt nicht mehr gibt.
    if [ "$rc" -eq 0 ]; then
      stop_if_interrupted "$task_id" "$skill"
    fi

    # Report-Guard (ADR-019 §4): Für die zwei report-erzeugenden Skills zählt allein das
    # Artefakt – ein Verdict gilt nur, wenn er in DIESEM Aufruf entstanden ist. Das deckt
    # beide Richtungen ab: ein Turn-Limit NACH fertigem Report ist Erfolg (nothra/tch-gastro-services#91), ein
    # stehengebliebener Verdict ist keiner – weder bei non-zero Exit (nothra/tch-gastro-services#310) noch bei Exit 0
    # (nothra/tch-gastro-services#312). Für alle anderen Skills entscheidet der Exit-Code; scheitert /pr-shepherd,
    # zählt zusätzlich der reale Endzustand (#171).
    if is_report_skill "$skill" "$task_id"; then
      # Verdict-String für die Meldungen einmal materialisieren, statt ihn per eingebetteter
      # Command Substitution in jeder Meldung neu zu lesen. report_is_fresh_and_valid() liest
      # den Verdict für die Bedingung separat noch einmal (AK9, ihr einziger Ort) – macht zwei
      # Verdict-Abfragen pro Versuch im report-erzeugenden Zweig, nicht eine (Review-Runde-3-
      # Finding nothra/tch-gastro-services#312).
      local verdict
      verdict="$(report_verdict "$skill" "$task_id")"
      if report_is_fresh_and_valid "$skill" "$task_id" "$report_fingerprint_before"; then
        if [ "$rc" -eq 0 ]; then
          print_skill_done "$skill"
        else
          echo -e "${GREEN}✓${NC} /${skill} abgeschlossen (Verdict '${verdict}' – Report in diesem Aufruf geschrieben, Turn-Limit toleriert)"
          # Auch hier: ein signalisierter Interrupt stoppt hart (kein stiller Übergang).
          stop_if_interrupted "$task_id" "$skill"
        fi
        return 0
      fi

      if [ -n "$verdict" ]; then
        echo -e "${YELLOW}⚠${NC} /${skill}: Verdict '${verdict}' stammt aus einem früheren Aufruf (Report in diesem Aufruf unverändert) – kein Erfolg."
        # Auch der Stale-Fall darf einen signalisierten Interrupt nicht verschlucken: vor nothra/tch-gastro-services#310
        # lief er in den (damals erfolgreichen) Verdict-Zweig und stoppte dort hart. Ohne diese
        # Zeile folgten zwei weitere Heavy-Versuche desselben Skills, und der Blocker-Eintrag in
        # der Task-Datei entfiele (nothra/tch-gastro-services#310 Review-Runde-2-Nitpick). Im Exit-0-Fall hat die Prüfung
        # oben bereits gegriffen; hier deckt sie den non-zero-Pfad ab.
        stop_if_interrupted "$task_id" "$skill"
      else
        # Wortlaut deckt bewusst zwei Lagen ab: Report frisch geschrieben, aber ohne
        # auswertbaren Anker – und Report gar nicht vorhanden (non-zero Exit, das Skill kam
        # nie zum Schreiben). Anders als der Stale-Fall darüber hat dieser Zweig KEIN
        # stop_if_interrupted: auf dem Exit-0-Pfad hat die Prüfung oben schon gegriffen, auf
        # dem non-zero-Pfad ist das der vorbestehende Zustand seit nothra/tch-gastro-services#91 (in nothra/tch-gastro-services#310 bewusst nicht
        # mitgeändert – kein Scope des Fixes, nothra/tch-gastro-services#310 Review-Runde-3-Nitpick).
        echo -e "${YELLOW}⚠${NC} /${skill}: kein eindeutiger Verdict aus diesem Aufruf – kein Erfolg."
      fi
    elif [ "$rc" -eq 0 ]; then
      print_skill_done "$skill"
      return 0
    elif [ "$skill" = "pr-shepherd" ]; then
      # Interrupt zuerst: der Blocker braucht einen Menschen, auch wenn der Endzustand schon erreicht ist (#171).
      stop_if_interrupted "$task_id" "$skill"
      local final_state_reason
      if final_state_reason="$(shepherd_final_state)"; then
        echo -e "${GREEN}✓${NC} /${skill} abgeschlossen (Endzustand erreicht, Abbruch toleriert – Exit ${rc})"
        return 0
      fi
      echo -e "${YELLOW}⚠${NC} /${skill}: Endzustand nicht erreicht – ${final_state_reason}"
    fi

    if [ "$attempt" -lt 3 ]; then
      local wait_seconds=$((attempt * 10))
      echo -e "${YELLOW}⚠ Attempt ${attempt}/3 failed – retrying in ${wait_seconds}s...${NC}"
      sleep "$wait_seconds"
    fi
  done

  echo -e "${RED}✗${NC} /${skill} failed after 3 attempts."
  print_resume_hint "$task_id" "$skill"
  exit 1
}

quality_gate() {
  local gate_name="$1"
  local command="$2"
  echo -e "${YELLOW}→ Quality Gate: ${gate_name}${NC}"
  if [ "$DRY_RUN" = true ]; then
    echo -e "${BLUE}  [DRY-RUN] $command${NC}"
    return 0
  fi
  if eval "$command"; then
    echo -e "${GREEN}✓${NC} Gate bestanden: ${gate_name}"
  else
    echo -e "${RED}✗${NC} Gate fehlgeschlagen: ${gate_name}"
    echo ""
    echo "Pipeline gestoppt. Bitte manuell korrigieren und erneut ausführen."
    exit 1
  fi
}

circuit_breaker_check() {
  if [ "$REVIEW_ITERATION" -ge "$MAX_REVIEW_ITERATIONS" ]; then
    echo -e "${RED}Circuit Breaker ausgelöst!${NC}"
    echo "Review↔Implement hat ${MAX_REVIEW_ITERATIONS}x nicht konvergiert."
    echo "Manuelles Eingreifen erforderlich."
    echo ""
    echo "Aktueller Stand in: $TASK_FILE"
    exit 2
  fi
  REVIEW_ITERATION=$((REVIEW_ITERATION + 1))
}

count_section_items() {
  # Count checkbox lines ("- [") in a markdown section between two headings.
  # IMPORTANT: relies on the exact section headers defined in .claude/commands/review.md.
  # If the review output format changes, update the awk patterns here accordingly.
  local file="$1" start_pattern="$2" end_pattern="$3"
  awk "/$start_pattern/{found=1; next} /$end_pattern/{if(found) exit} found && /^- \[/{count++} END{print count+0}" \
    "$file" 2>/dev/null || echo 0
}

pipeline_summary() {
  local task_id="$1"
  local review_iter="$2"
  # Dieselbe Datei wie beim Pipeline-Start (tasks/task-<id>-<slug>.md, ADR-013) – nicht neu aufgelöst.
  local task_file="$TASK_FILE"
  local codify_file="$FACTORY_DIR/tasks/codify-${task_id}.md"
  # Report-Pfade über den geteilten Helper (nothra/tch-gastro-services#310 AK9): die Skill→Datei-Zuordnung steht
  # ausschließlich in scripts/lib/report-verdict.sh, damit Guard, Frische-Prüfung und
  # Summary nicht auseinanderdriften.
  local review_file security_file
  review_file="$(report_file review "$task_id")"
  security_file="$(report_file security-review "$task_id")"

  echo ""
  echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo -e "${BLUE}  Pipeline Summary – Task ${task_id}${NC}"
  echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

  # Was wurde implementiert
  echo ""
  echo -e "  ${GREEN}Implementierung${NC}"
  if [ -f "$task_file" ]; then
    local title
    title=$(grep -m1 "^# " "$task_file" 2>/dev/null | sed 's/^# //' || echo "(kein Titel)")
    echo "  → ${title}"
  else
    echo "  → Task-Datei nicht gefunden"
  fi

  # Review-Findings
  echo ""
  echo -e "  ${GREEN}Code Review${NC}"
  if [ -f "$review_file" ]; then
    local verdict critical important
    # Verdict über den geteilten Helper (ADR-019 §4) – dieselbe Erkennung wie der
    # Report-Guard in run_skill(), damit Summary und Guard nicht auseinanderdriften.
    verdict="$(report_verdict review "$task_id")"; verdict="${verdict:-unbekannt}"
    critical=$(count_section_items "$review_file" "## Kritische Findings" "## Wichtige Findings")
    important=$(count_section_items "$review_file" "## Wichtige Findings" "## Nitpicks")
    echo "  → Ergebnis: ${verdict} (nach ${review_iter} Iteration(en))"
    echo "  → Findings: ${critical} kritisch, ${important} wichtig"
  else
    echo "  → Keine Review-Datei gefunden"
  fi

  # Security-Status
  echo ""
  echo -e "  ${GREEN}Security${NC}"
  if [ -f "$security_file" ]; then
    local sec_status
    sec_status="$(report_verdict "security-review" "$task_id")"; sec_status="${sec_status:-unbekannt}"
    echo "  → Status: ${sec_status}"
  else
    echo "  → Kein Security-Report gefunden"
  fi

  # Codify – neue Regeln
  echo ""
  echo -e "  ${GREEN}Codify – neue Regeln${NC}"
  if [ -f "$codify_file" ]; then
    local rule_count
    # grep -c gibt bei 0 Treffern "0" + exit 1. KEIN "|| echo 0" (zweizeilig), aber das
    # non-zero muss geschluckt werden, sonst bricht die Zuweisung unter set -e ab → "|| true".
    rule_count=$(grep -c "^- " "$codify_file" 2>/dev/null || true); rule_count=${rule_count:-0}
    echo "  → ${rule_count} neue Regel(n) hinzugefügt"
    # grep gibt bei 0 Treffern Exit 1; unter pipefail wird das zum Exit-Code der
    # while-Schleife (read trifft sofort auf EOF) → muss geschluckt werden, sonst
    # bricht die gesamte Pipeline unter set -e ab (Issue nothra/tch-gastro-services#261).
    grep "^- " "$codify_file" 2>/dev/null | head -3 | while IFS= read -r line; do
      echo "    ${line}"
    done || true
    if [ "${rule_count}" -gt 3 ] 2>/dev/null; then
      echo "    … (weitere in tasks/codify-${task_id}.md)"
    fi
  else
    echo "  → tasks/codify-${task_id}.md nicht gefunden"
    echo "    → /codify schreibt Regeln ab sofort in diese Datei"
  fi

  echo ""
  echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo ""
}

# ─── Pipeline ────────────────────────────────────────────────────────────────

echo "Task-Datei: $TASK_FILE"
[ "$DRY_RUN" = true ] && echo -e "${BLUE}Mode: DRY-RUN (no Claude calls will be made)${NC}"
echo ""

preflight_checks

# ─── EXIT-Trap: Abbruchzeile, Telemetrie, Prozess-Metriken (ADR-045) ─────────
# Trap statt explizitem Aufruf am regulären Ende: genau EIN Aufrufort deckt damit auch
# jeden Abbruchpfad ab (Interrupt, Gate-Fehler, jeder `exit`/`set -e`-Abbruch) – der
# abgebrochene Lauf ist der Lauf, über den die Autonomie-Rate am meisten aussagt.
# Registrierung bewusst NACH preflight_checks: ein Usage-Fehler oder ein gerissener
# Preflight veröffentlicht nichts (ADR-045 §6).
#
# Fail-open und exit-code-neutral: `$?` wird als erste Anweisung gesichert, jeder
# nachfolgende Befehl bleibt `|| true`-geschützt. Ohne `exit` im Trap behält die Shell
# unter `set -e` den auslösenden Exit-Code – ein ungeschützter Fehlschlag im Trap würde
# ihn sonst überschreiben (empirisch geprüft, Präzedenz K-1/#261). Die `return
# "$_exit_code"`-Zeilen sind bewusst defensiv (Absicherung gegen einen künftigen Branch
# ohne `|| true`-Schutz als letzten Befehl), nicht der eigentliche Erhaltungsmechanismus.
on_pipeline_exit() {
  local _exit_code=$?
  # Abbruchzeile (#118) direkt hinter der Fehlermeldung, vor Telemetrie und Metriken
  if [ -n "$CURRENT_STEP" ]; then
    print_step_status "abgebrochen" || true
  fi
  # Telemetrie vor den Metriken (ADR-049): Bei einem Abbruch ist dies der EINZIGE Ort, an dem die bis
  # dahin angefallenen Messwerte noch persistiert werden – und ein abgebrochener Lauf ist
  # der teuerste. Nach einem regulären Lauf hat telemetry_persist zwischen /codify und
  # /pr-shepherd bereits gegriffen und kehrt hier sofort zurück (TELEMETRY_PERSISTED).
  # Beide Aufrufe `|| true`-geschützt: ein Fehlschlag als letzter Befehl im Handler würde
  # unter `set -e` den Exit-Code überschreiben (bash-gotchas.md §12).
  telemetry_persist || true
  telemetry_cleanup || true
  if [ "$DRY_RUN" = true ]; then
    echo -e "${BLUE}[DRY-RUN] Prozess-Metriken übersprungen${NC}" || true
    return "$_exit_code"
  fi
  echo "" || true
  echo -e "${YELLOW}→ Prozess-Metriken erheben${NC}" || true
  if bash "$FACTORY_DIR/scripts/metrics.sh" --quiet --publish; then
    echo -e "${GREEN}✓${NC} Prozess-Metriken erhoben" || true
  else
    echo -e "${YELLOW}⚠${NC} Prozess-Metriken-Erhebung fehlgeschlagen – übersprungen (fail-open)" || true
  fi
  return "$_exit_code"
}
trap on_pipeline_exit EXIT

# Quality-Gate-Befehle – echte Befehle, konsistent mit scripts/checks/pre-commit.sh und
# pre-push.sh (dieselbe Quelle: commands.* in factory.config.yml, FACTORY_*_COMMAND hat
# Vorrang). Kein Default: fehlt ein Kommando, bricht der Lauf VOR dem ersten Agenten-Schritt
# ab (nicht erst nach /implement). Frühere echo-Platzhalter waren fail-open (nothra/tch-gastro-services#101).
LINT_CMD="$(gate_command lint required)" || exit 1
TEST_CMD="$(gate_command test required)" || exit 1
COVERAGE_CMD="$(gate_command coverage required)" || exit 1

# Schritt 1: Implementieren
echo -e "${BLUE}Schritt 1: Implementierung${NC}"
run_skill "implement" "$TASK_ID"

# Quality Gate: Lint + Tests
quality_gate "Lint" "$LINT_CMD"
quality_gate "Tests" "$TEST_CMD"
finish_step "/review"

# Schritt 2: Review-Loop (mit Circuit Breaker)
REVIEW_APPROVED=false
while [ "$REVIEW_APPROVED" = false ]; do
  echo ""
  echo -e "${BLUE}Schritt 2: Code-Review (Iteration $((REVIEW_ITERATION + 1)))${NC}"
  run_skill "review" "$TASK_ID"

  # Review-Ergebnis prüfen – Verdict ausschließlich aus der Anker-Zeile (report_verdict),
  # nie per Volltext-Grep über den ganzen Report (nothra/tch-gastro-services#211). Fehlender/uneindeutiger Anker →
  # nicht bestanden → Rework-Loop (fail-closed).
  if [ "$(report_verdict review "$TASK_ID")" = "APPROVED" ]; then
    echo -e "${GREEN}✓${NC} Review bestanden"
    REVIEW_APPROVED=true
    finish_step "/test"
  else
    circuit_breaker_check
    echo -e "${YELLOW}Review: NEEDS_REWORK – Iteration $REVIEW_ITERATION von $MAX_REVIEW_ITERATIONS${NC}"
    finish_step "/implement"
    echo ""
    echo -e "${BLUE}Schritt 2b: Rework${NC}"
    run_skill "implement" "$TASK_ID"
    quality_gate "Tests nach Rework" "$TEST_CMD"
    finish_step "/review"
  fi
done

# Schritt 3: Testing
echo ""
echo -e "${BLUE}Schritt 3: Test-Vervollständigung${NC}"
run_skill "test" "$TASK_ID"
quality_gate "Coverage" "$COVERAGE_CMD"
finish_step "/refactor"

# Schritt 4: Refactoring
echo ""
echo -e "${BLUE}Schritt 4: Refactoring${NC}"
run_skill "refactor" "$TASK_ID"
quality_gate "Tests nach Refactoring" "$TEST_CMD"
finish_step "/security-review"

# Schritt 5: Security Review – letztes Gate vor Merge, prüft den finalen
# (refaktorierten) Code (ADR-005)
echo ""
echo -e "${BLUE}Schritt 5: Security Review${NC}"
run_skill "security-review" "$TASK_ID"

# Security-Gate – Verdict ausschließlich aus der Anker-Zeile '## Ergebnis' (report_verdict),
# nie per Volltext-Grep über den ganzen Report (nothra/tch-gastro-services#211). Fail-closed: Das Gate passiert nur ein
# eindeutiges PASSED (nothra/tch-gastro-services#312). Die frühere Polarität blockierte nur bei eindeutigem NEEDS_FIXES
# und winkte damit auch einen fehlenden Report oder einen Report ohne auswertbaren
# Verdict-Anker durch – die Fehlrichtung eines Security-Gates darf nicht „durchlassen" sein.
# --dry-run macht keine echten Skill-Läufe und erzeugt darum nie einen Security-Report; das
# fail-closed-Gate würde dort systematisch blockieren. Wie die Endzustands-Verifikation unten
# wird es deshalb im Dry-Run übersprungen statt abgeschwächt.
if [ "$DRY_RUN" = true ]; then
  echo -e "${BLUE}[DRY-RUN] Security-Gate übersprungen${NC}"
else
  SECURITY_VERDICT="$(report_verdict security-review "$TASK_ID")"
  if [ "$SECURITY_VERDICT" != "PASSED" ]; then
    echo -e "${RED}Security Review: ${SECURITY_VERDICT:-kein eindeutiger Verdict}${NC}"
    echo "Kritische Security-Findings müssen manuell behoben werden."
    exit 1
  fi
fi
finish_step "/codify"

# Schritt 6: Codify
echo ""
echo -e "${BLUE}Schritt 6: Codify – Learnings extrahieren${NC}"
run_skill "codify" "$TASK_ID"
if pr_shepherd_enabled; then
  finish_step "/pr-shepherd"
else
  finish_step "Abschluss"
fi

# ─── Telemetrie persistieren (ADR-049 §E4) ───────────────────────────────────
# Genau hier, zwischen /codify und /pr-shepherd: Läuft PR_SHEPHERD=true, ist der PR danach
# gemergt – ein späterer Commit hätte kein Ziel mehr, und ein Direkt-Commit auf main ist
# verboten. Derselbe Grund, aus dem CLAUDE.md die Task-Datei VOR dem Merge final verlangt.
# Bewusster Preis: die Kosten von /pr-shepherd selbst fehlen in der Reihe (ADR-049).
telemetry_persist || true

# Schritt 7: PR Shepherd (optional – nur wenn PR_SHEPHERD=true gesetzt)
if pr_shepherd_enabled; then
  echo ""
  echo -e "${BLUE}Schritt 7: PR Shepherd – PR-Lifecycle bis Auto-Merge${NC}"
  run_skill "pr-shepherd" "$TASK_ID"
  finish_step "Abschluss"
fi

# ─── Abschluss ───────────────────────────────────────────────────────────────

pipeline_summary "$TASK_ID" "$REVIEW_ITERATION"

# ─── Endzustands-Verifikation (ADR-040) ──────────────────────────────────────
# Deterministischer Backstop UNMITTELBAR vor der Erfolgs-Ausgabe: prüft den real
# beobachteten Repo-/PR-Zustand (git/gh), nicht Report-Dateitext oder Skill-Exit-Codes.
# Fail-closed – bei Verletzung/Unklarheit kein „Erfolg", sondern Interrupt (ADR-004-
# Mechanik, Typ INCOMPLETE_OUTCOME → ehrliche Autonomie-Rate, ADR-006) + Non-Zero-Exit.
# --dry-run überspringt die Verifikation (keine echten Skill-Läufe → kein realer Endzustand).
if [ "$DRY_RUN" = true ]; then
  echo -e "${BLUE}[DRY-RUN] Endzustands-Verifikation übersprungen${NC}"
else
  CURRENT_BRANCH="$(git -C "$FACTORY_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
  if ! FINAL_STATE_REASON="$(verify_final_state "$CURRENT_BRANCH" "${PR_SHEPHERD:-false}" "$FACTORY_DIR")"; then
    echo ""
    echo -e "${RED}✗ Endzustand nicht verifiziert:${NC} ${FINAL_STATE_REASON}"
    bash "$FACTORY_DIR/scripts/raise-interrupt.sh" "$TASK_ID" INCOMPLETE_OUTCOME \
      "$FINAL_STATE_REASON" \
      "Realen Endzustand herstellen (Commits pushen / PR aus Draft holen / Merge freigeben), dann Pipeline erneut starten"
    exit 1
  fi
  VERIFY_SCOPE="sauber, gepusht"
  pr_shepherd_enabled && VERIFY_SCOPE="$VERIFY_SCOPE, PR merge-ready/gemergt"
  echo -e "${GREEN}✓${NC} Endzustand verifiziert (${VERIFY_SCOPE})"
fi
CURRENT_STEP=""   # Lauf gelungen – ab hier meldet der EXIT-Trap keinen Abbruch mehr

echo -e "${GREEN}╔═══════════════════════════════════════╗${NC}"
echo -e "${GREEN}║     Pipeline erfolgreich abgeschlossen ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════╝${NC}"
echo ""
echo "Task ${TASK_ID} ist fertig."
if pr_shepherd_enabled; then
  echo "PR Shepherd wurde ausgeführt – PR sollte merge-ready oder bereits gemergt sein."
else
  echo "Nächster Schritt: Pull Request erstellen (oder PR_SHEPHERD=true neu starten)"
  echo "Vor dem Merge: 'Fertig / PR erstellt' in der Task-Datei setzen und pushen – das Merge-Gate task-checkboxes prüft jede offene Checkbox."
fi
echo ""
