#!/usr/bin/env bash
# start-work.sh – Neue Task starten: main pullen, Branch anlegen, pushen, Draft-PR erstellen
#
# Verwendung: bash scripts/start-work.sh <task-id> <kurzbeschreibung> [branch-typ]
# Beispiel:   bash scripts/start-work.sh 42 user-login-implementieren
#             bash scripts/start-work.sh 43 npm-deps-aktualisieren chore
# Hilfe:      bash scripts/start-work.sh --help   (oder -h, an jeder Position; legt nichts an)
#
# branch-typ (optional, Standard: feature): bestimmt Branch-Präfix und
# leitet den Conventional-Commits-Typ des PR-Titels ab.
#
# Ablauf (deterministisch):
#   1. Issue sicherstellen (Issue-first) + Default-Branch aktualisieren (fetch)
#   2. Eigenen git-Worktree für den Feature-Branch anlegen (Isolation, Default)
#   3. Task-Datei erstellen
#   4. Branch pushen
#   5. Draft Pull Request erstellen (gh)
#
# WORKTREE-DEFAULT (Kern-Vorkehrung gegen Session-Kollisionen): Jede neue Task
# bekommt einen EIGENEN Arbeitsbaum (git worktree) statt eines checkout im
# geteilten Haupt-Baum. So verschieben parallele Sessions nie gegenseitig HEAD
# (Ursache des Kollisionsvorfalls aus nothra/tch-gastro-services#71). Env-Schalter:
#   FACTORY_NO_WORKTREE=1     altes In-Place-Verhalten (Branch im aktuellen Baum)
#   FACTORY_WORKTREE_BASE=…   Basisverzeichnis der Worktrees (Default: Geschwister-Ordner)
#   FACTORY_WT_SKIP_INSTALL=1 kein Install-Schritt (commands.install) im neuen Worktree
#   FACTORY_WT_SKIP_COPY=1    keine Spiegelung der Dateien aus start_work.copy_files in den neuen
#                             Worktree (Alias: FACTORY_WT_SKIP_ENV=1, bisheriger Name)
#   FACTORY_DIR=…             Repo-Wurzel überschreiben (v. a. für Tests)
#   FACTORY_ISSUE_LABEL=…     Art-Label für ein neu angelegtes Issue erzwingen
#                             (Default aus dem Branch-Typ abgeleitet)
#   FACTORY_ASPECT_LABELS=…   optionale Aspekt-Labels (CSV, z. B. security,tech-debt,test)
#                             für ein neu angelegtes Issue; via --labels a,b übersteuerbar.
#                             Jedes Label muss in labels.aspects ∪ labels.aspects_extra stehen, sonst
#                             bricht das Skript vor jeder Aktion ab – in beiden Modi, fail-closed bei
#                             unlesbarer Config (Factory-ADR-063 Nachtrag 2026-12-13, E73)

set -euo pipefail

FACTORY_DIR="${FACTORY_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

# Install-Kommando (commands.install), Abschluss-Hinweis (start_work.hint) und die zu spiegelnden Dateien
# (start_work.copy_files) kommen aus der Config (nothra/tch-gastro-services#431, Factory-ADR-063 E23).
# shellcheck source=lib/gate-config.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/gate-config.sh"

# Der Eintrag geht als %s hinaus, nie durch 'echo -e': sonst würden Backslash-Folgen in einem gültigen
# Eintrag (z. B. 'x\c') interpretiert und die Meldung verstümmelt oder Steuerbytes ausgegeben.
warn_copy() { printf '  %b⚠  %s%b\n' "$YELLOW" "$*" "$NC"; }

# ensure_parent_dirs <eintrag>: Elternkette des Ziels ab der Worktree-Wurzel prüfen (Factory-ADR-063 E25).
# Eine vorhandene Komponente muss ein echtes Verzeichnis sein – auch ein Symlink, der im Worktree bleibt,
# führt zum Überspringen; so wird ohne realpath nie außerhalb des Worktrees geschrieben. Fehlende
# Komponenten einzeln per mkdir (ohne -p), damit jede gerade geprüft ist. Rückgabe 1 = überspringen.
ensure_parent_dirs() {
  local entry="$1" dir="$WORKDIR" rest component
  case "$entry" in */*) rest="${entry%/*}" ;; *) return 0 ;; esac
  while [ -n "$rest" ]; do
    component="${rest%%/*}"
    if [ "$component" = "$rest" ]; then rest=""; else rest="${rest#*/}"; fi
    case "$component" in ''|.) continue ;; esac
    dir="$dir/$component"
    if [ -L "$dir" ]; then
      warn_copy "$entry übersprungen – $component ist im Worktree ein Symlink"; return 1
    elif [ -d "$dir" ]; then
      continue
    elif [ -e "$dir" ]; then
      warn_copy "$entry übersprungen – $component ist im Worktree kein Verzeichnis"; return 1
    elif ! mkdir "$dir" 2>/dev/null; then
      warn_copy "$entry übersprungen – Ordner $component ließ sich nicht anlegen"; return 1
    fi
  done
  return 0
}

# copy_into_worktree <eintrag>: eine gelistete Datei aus FACTORY_DIR nach WORKDIR spiegeln (E24–E26).
# Quelle ist der Baum, in dem dieses Skript liegt – beim Aufruf aus einem bestehenden Worktree eben dieser,
# nicht zwingend der Haupt-Baum. Jede Abweichung warnt und kehrt mit 0 zurück: die Spiegelung ist Komfort
# und darf weder den Lauf noch die übrigen Einträge abbrechen.
copy_into_worktree() {
  local entry="$1" problem src dst
  # Derselbe Validator wie im Config-Gate (Defense in depth: das Gate läuft nur im pre-push-Hook).
  problem="$(copy_entry_problem "$entry")"
  if [ -n "$problem" ]; then
    warn_copy "$(printf '%q' "$entry") übersprungen – ungültiger Eintrag ($problem)"; return 0
  fi
  src="$FACTORY_DIR/$entry"
  dst="$WORKDIR/$entry"
  if [ -d "$src" ]; then
    warn_copy "$entry ist ein Verzeichnis – gespiegelt werden nur einzelne Dateien"; return 0
  fi
  # Fehlende Quelle (auch ein defekter Symlink) still überspringen: nicht jeder hat jede gelistete Datei.
  [ -f "$src" ] || return 0
  ensure_parent_dirs "$entry" || return 0
  # -e ODER -L: auch ein (defekter) Symlink zählt als vorhandene lokale Konfiguration – nie überschreiben.
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    warn_copy "$entry existiert im Worktree bereits – wird nicht überschrieben"; return 0
  fi
  # Nur kopieren, was im Worktree gitignoret ist: eine nicht ignorierte Kopie läge untracked im Baum, und
  # factory-commit.sh ('git add -A') committete und pushte sie im nächsten Pipeline-Schritt. Geprüft im
  # Ziel, weil das Ignore-Ergebnis vom Ziel-Branch abhängt; jeder Git-Fehler (rc 128) gilt als „nicht
  # ignoriert" (Factory-ADR-063 E26). './' davor, weil check-ignore sein Argument als Pathspec liest: ':x'
  # bzw. ':(top)x' würde zu 'x' aufgelöst und dessen Status geprüft, cp schriebe aber wörtlich ':x'.
  if ! git -C "$WORKDIR" check-ignore -q -- "./$entry" 2>/dev/null; then
    warn_copy "$entry ist im Worktree nicht gitignoret – nicht kopiert, damit es nicht committet wird"; return 0
  fi
  # cp -p erhält den Modus – eine 600er-Quelle wird durch das Kopieren nicht breiter lesbar.
  if cp -p "$src" "$dst"; then
    printf '  %b✓%b %s kopiert (Quelle: %s)\n' "$GREEN" "$NC" "$entry" "$FACTORY_DIR"
  else
    # Selbst erzeugten Rest wegräumen: scheitert cp erst NACH dem Anlegen des Ziels (Abbruch mitten im
    # Schreiben, oder nur das -p misslingt), konservierte der Guard oben die unvollständige Datei bei jedem
    # Folgelauf. Sicher, weil der Guard ein vorbestehendes Ziel bereits ausgeschlossen hat. '|| true': das
    # Aufräumen ist Kür – scheitert es, bleibt es bei der Warnung, statt dass 'set -e' den Lauf beendet.
    rm -f "$dst" 2>/dev/null || true
    warn_copy "$entry konnte nicht kopiert werden – im Worktree manuell nachziehen"
  fi
  return 0
}

# mirror_copy_files: alle Einträge aus start_work.copy_files spiegeln und verworfene gesammelt melden (E24).
mirror_copy_files() {
  local entries dropped noun entry
  # Lesefehler (z. B. yq fehlt) warnen statt still nichts zu kopieren – der Lauf geht trotzdem weiter.
  if ! entries="$(factory_cfg_list start_work.copy_files 2>/dev/null)" \
     || ! dropped="$(factory_cfg_list_dropped start_work.copy_files 2>/dev/null)"; then
    warn_copy "start_work.copy_files nicht lesbar (yq?) – keine Dateien in den Worktree gespiegelt"
    return 0
  fi
  [ -n "$entries" ] || [ "${dropped:-0}" != 0 ] || return 0
  # Opt-out-Hinweis in der Ankündigungszeile, nicht in der Erfolgsmeldung – so ist er auch sichtbar,
  # wenn ein Eintrag übersprungen wird oder scheitert.
  echo -e "  ${YELLOW}→${NC} Dateien aus start_work.copy_files in den Worktree spiegeln (FACTORY_WT_SKIP_COPY=1 überspringt)..."
  # Zeilenweise mit 'IFS= read -r': Leerzeichen im Pfad bleiben erhalten (factory_cfg_list liefert
  # keine leeren Elemente und keine mit Zeilenumbruch). '-n'-Guard: ein leerer Here-String ergäbe
  # sonst eine Leerzeile und damit eine falsche „leerer Pfad"-Warnung.
  if [ -n "$entries" ]; then
    while IFS= read -r entry; do
      copy_into_worktree "$entry"
    done <<< "$entries"
  fi
  # Was factory_cfg_list verworfen hat, erreicht copy_into_worktree nie.
  if [ "${dropped:-0}" != 0 ]; then
    noun="Einträge"; [ "$dropped" = 1 ] && noun="Eintrag"
    warn_copy "$dropped $noun in start_work.copy_files übersprungen – keine Liste, kein Text, leer oder mit Steuerzeichen"
  fi
}

# ─── Argumente & Modus ───────────────────────────────────────────────────────
# Zwei Modi (ADR-013 – Task-ID = GitHub-Issue-Nummer):
#   Beschreibungs-Modus: start-work.sh <kurzbeschreibung> [branch-typ]
#                        legt ein Issue an; dessen Nummer wird die Task-ID (Issue-first).
#   ID-Modus           : start-work.sh <issue-id> <kurzbeschreibung> [branch-typ]
#                        erstes Argument numerisch → bestehendes Issue #<id> (wird validiert).

print_help() {
  echo "Verwendung:"
  echo "  bash scripts/start-work.sh <kurzbeschreibung> [branch-typ]             # Issue-first (empfohlen)"
  echo "  bash scripts/start-work.sh <issue-id> <kurzbeschreibung> [branch-typ]  # bestehendes Issue"
  echo "branch-typ: feature (Standard), fix, improvement, hotfix, chore, docs, test, refactor"
}

# Die Meldung geht als %s hinaus, nie durch 'echo -e': sie kann ein abgelehntes Argument wörtlich enthalten.
usage_error() {
  printf '%b %s\n' "${RED}Fehler:${NC}" "$1"
  print_help
  exit 1
}

# validate_aspect_labels <csv>: jedes nicht leere Feld muss in labels.aspects ∪ labels.aspects_extra stehen
# (Factory-ADR-063 E73). Leere Felder überspringt es wie der Seam; Groß-/Kleinschreibung zählt (GitHub-Labels der
# Config sind klein geschrieben). Unbekanntes Label oder unlesbare Menge → Abbruch, bevor etwas angelegt wird.
validate_aspect_labels() {
  local remaining="$1" allowed token
  local -a unknown=()
  if ! allowed="$(factory_cfg_list labels.aspects 2>/dev/null && factory_cfg_list labels.aspects_extra 2>/dev/null)"; then
    echo -e "${RED}Fehler:${NC} Aspekt-Labels nicht prüfbar – labels.aspects/labels.aspects_extra nicht lesbar (yq? factory.config.yml?)."
    exit 1
  fi
  while [ -n "$remaining" ]; do
    token="${remaining%%,*}"
    if [ -n "$token" ] && ! grep -qxF -- "$token" <<< "$allowed"; then unknown+=("$token"); fi
    [ "$token" = "$remaining" ] && break
    remaining="${remaining#*,}"
  done
  [ "${#unknown[@]}" -eq 0 ] && return 0
  echo -e "${RED}Fehler:${NC} Unbekannte Aspekt-Labels: ${unknown[*]}"
  echo "  Erlaubt (labels.aspects + labels.aspects_extra): $(printf '%s' "$allowed" | paste -sd ' ' -)"
  echo "  Ein projekteigenes Label gehört nach labels.aspects_extra in factory.config.yml."
  exit 1
}

# Hilfe vor jeder anderen Auswertung: --help/-h gewinnt an jeder Position, auch neben einem Argumentfehler (#113).
for arg in "$@"; do
  case "$arg" in --help|-h) print_help; exit 0 ;; esac
done

# Optionale Aspekt-Labels (CSV) vor der Positions-Auswertung herauslösen. --labels a,b
# oder --labels=a,b; Default aus FACTORY_ASPECT_LABELS. Der Rest bleibt positional.
ASPECT_LABELS="${FACTORY_ASPECT_LABELS:-}"
_args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --labels)   [[ $# -ge 2 ]] || usage_error "--labels erwartet einen Wert (CSV, z. B. security,test)"
                ASPECT_LABELS="$2"; shift 2 ;;
    --labels=*) ASPECT_LABELS="${1#--labels=}"; shift ;;
    *)          _args+=("$1"); shift ;;
  esac
done
set -- ${_args[@]+"${_args[@]}"}

# Aspekt-Labels sofort prüfen – vor Preflight, Fetch, Issue und Worktree, in beiden Modi (E73). Ohne Labels
# wird die Config dafür nicht gelesen.
[ -z "$ASPECT_LABELS" ] || validate_aspect_labels "$ASPECT_LABELS"

[[ $# -ge 1 ]] || usage_error "Beschreibung (oder Issue-ID + Beschreibung) erforderlich"

if [[ "$1" =~ ^[0-9]+$ ]]; then
  ISSUE_MODE="existing"
  [[ $# -ge 2 ]] || usage_error "Im ID-Modus ist eine Beschreibung erforderlich"
  TASK_ID="$1"
  RAW_DESC="$2"
  BRANCH_TYPE="${3:-feature}"
else
  ISSUE_MODE="create"
  RAW_DESC="$1"
  BRANCH_TYPE="${2:-feature}"
  TASK_ID=""   # wird aus der Issue-Nummer abgeleitet
fi

# Eine vertippte Option würde sonst als Beschreibung gelesen und legte Issue, Worktree und Draft-PR an (#113).
[[ "$RAW_DESC" != -* ]] || usage_error "Ungültige Beschreibung '${RAW_DESC}' – sie darf nicht mit '-' beginnen"

TASK_DESC=$(echo "$RAW_DESC" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-')

# Branch-Typ gegen die erlaubten Präfixe prüfen (analog branch-name-check.sh)
case "$BRANCH_TYPE" in
  feature|fix|improvement|hotfix|chore|docs|test|refactor) ;;
  *)
    echo -e "${RED}Fehler:${NC} Ungültiger Branch-Typ: ${BRANCH_TYPE}"
    echo "  Erlaubt: feature, fix, improvement, hotfix, chore, docs, test, refactor"
    exit 1
    ;;
esac

# Conventional-Commits-Typ für den PR-Titel aus dem Branch-Typ ableiten
case "$BRANCH_TYPE" in
  feature)     COMMIT_TYPE="feat" ;;
  hotfix)      COMMIT_TYPE="fix" ;;
  improvement) COMMIT_TYPE="refactor" ;;
  *)           COMMIT_TYPE="$BRANCH_TYPE" ;;
esac

# GitHub-Art-Label aus dem Branch-Typ ableiten (Schema „genau ein Art-Label",
# git-workflow.md): fix/hotfix → bug, docs → documentation, sonst enhancement.
# Override via FACTORY_ISSUE_LABEL, falls die Ableitung nicht passt.
case "$BRANCH_TYPE" in
  fix|hotfix) ISSUE_LABEL="bug" ;;
  docs)       ISSUE_LABEL="documentation" ;;
  *)          ISSUE_LABEL="enhancement" ;;
esac
ISSUE_LABEL="${FACTORY_ISSUE_LABEL:-$ISSUE_LABEL}"

# ─── Projekt-Preflight (Factory-ADR-067): nur warnend, vor Issue-Anlage, Fetch und Worktree ──────────────────
run_project_checks_warn "$FACTORY_DIR/scripts/project/checks/preflight.d"

# Worktree-Default (Kern-Vorkehrung, nothra/tch-gastro-services#74). Ausschalten via FACTORY_NO_WORKTREE=1.
if [ "${FACTORY_NO_WORKTREE:-0}" = "1" ]; then WORKTREE_MODE=false; else WORKTREE_MODE=true; fi

# ─── Uncommitted Changes prüfen (nur In-Place-Modus) ──────────────────────────
# Der Worktree-Modus fasst den aktuellen Baum nicht an (kein checkout/rebase dort)
# und darf daher gerade dann starten, wenn der Haupt-Baum belegt/schmutzig ist –
# das ist der eigentliche Sinn der Isolation.
if [ "$WORKTREE_MODE" = false ] \
   && { ! git -C "$FACTORY_DIR" diff --quiet || ! git -C "$FACTORY_DIR" diff --cached --quiet; }; then
  echo -e "  ${RED}✗ Uncommitted Changes vorhanden – bitte erst committen oder stashen${NC}"
  git -C "$FACTORY_DIR" status --short
  exit 1
fi

# ─── Issue-Pendant sicherstellen (Task-ID = Issue-Nummer, ADR-013) ────────────
# Repo-Slug für gh (Env bevorzugt, sonst aus der Remote).
REPO="${FACTORY_REPO:-${GITHUB_REPOSITORY:-}}"
if [ -z "$REPO" ]; then
  _url=$(git remote get-url origin 2>/dev/null || echo "")
  REPO=$(printf '%s' "$_url" | sed -E 's#(git@[^:]+:|https?://[^/]+/)##; s#\.git$##')
fi

if [ "$ISSUE_MODE" = "create" ]; then
  command -v gh >/dev/null 2>&1 || { echo -e "${RED}Fehler:${NC} gh nötig, um im Beschreibungs-Modus ein Issue anzulegen."; echo "  Alternativ: Issue selbst anlegen und die Nummer als <issue-id> übergeben."; exit 1; }
  echo -e "${YELLOW}0/5  Lege GitHub-Issue an (Issue-first)...${NC}"
  ISSUE_BODY="Angelegt via start-work.sh. Task-ID = Issue-Nummer (ADR-013)."
  # Zentraler Seam (ADR-018): setzt Art- + optionale Aspekt-Labels, degradiert fail-open
  # aufs Label und gibt die Issue-Nummer auf stdout zurück. Warnungen kommen auf stderr.
  # Relativ zum Skript-Ort sourcen (FACTORY_DIR kann per Env auf einen anderen Baum zeigen).
  # shellcheck source=scripts/lib/create-issue.sh
  . "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/create-issue.sh"
  TASK_ID=$(REPO="$REPO" create_issue "$RAW_DESC" "$ISSUE_BODY" "$ISSUE_LABEL" "$ASPECT_LABELS") || TASK_ID=""
  [ -n "$TASK_ID" ] || { echo -e "  ${RED}✗ Issue-Anlage fehlgeschlagen${NC}"; exit 1; }
  # Angefragte Labels ausweisen (nicht die effektiv gesetzten): bei fehlendem Label degradiert
  # der Seam fail-open und meldet das auf stderr – daher „angefragt", nicht „gesetzt".
  echo -e "  ${GREEN}✓${NC} Issue #${TASK_ID} angelegt → Task-ID ${TASK_ID} (Labels angefragt – Art: ${ISSUE_LABEL}${ASPECT_LABELS:+, Aspekte: ${ASPECT_LABELS}})"
else
  # ID-Modus: das Issue MUSS existieren, sonst bricht die Invariante.
  if command -v gh >/dev/null 2>&1 && [ -n "$REPO" ]; then
    if ! gh issue view "$TASK_ID" --repo "$REPO" --json number >/dev/null 2>&1; then
      echo -e "${RED}Fehler:${NC} Issue #${TASK_ID} existiert nicht in ${REPO}."
      echo "  Lege es zuerst an, oder nutze den Beschreibungs-Modus (legt das Issue automatisch an):"
      echo "  bash scripts/start-work.sh \"<beschreibung>\""
      exit 1
    fi
    echo -e "  ${GREEN}✓${NC} Issue #${TASK_ID} existiert"
  else
    echo -e "  ${YELLOW}⚠${NC}  gh nicht verfügbar – Issue-Existenz für #${TASK_ID} nicht geprüft"
  fi
fi

BRANCH_NAME="${BRANCH_TYPE}/${TASK_ID}-${TASK_DESC}"

echo ""
echo -e "${CYAN}── Task ${TASK_ID}: ${TASK_DESC} ──────────────────────────────────${NC}"

# ─── Default-Branch ermitteln ────────────────────────────────────────────────

DEFAULT_BRANCH=$(git -C "$FACTORY_DIR" remote show origin 2>/dev/null | grep "HEAD branch" | awk '{print $NF}' || echo "main")
[ -n "$DEFAULT_BRANCH" ] || DEFAULT_BRANCH="main"

# WORKDIR = das Verzeichnis, in dem gebaut wird. Worktree-Modus: ein isolierter
# neuer Baum. In-Place-Modus: der Haupt-Baum selbst.
if [ "$WORKTREE_MODE" = true ]; then
  # ── Worktree-Modus (Default): KEIN checkout im geteilten Haupt-Baum ─────────
  echo ""
  echo -e "${YELLOW}1/5  Aktualisiere ${DEFAULT_BRANCH} (fetch, best-effort)...${NC}"
  git -C "$FACTORY_DIR" fetch --quiet origin 2>/dev/null || true

  # Basis-Ref: origin/<default> (aktuellster Stand), sonst lokaler <default>, sonst HEAD.
  if git -C "$FACTORY_DIR" rev-parse --verify --quiet "origin/${DEFAULT_BRANCH}" >/dev/null; then
    BASE_REF="origin/${DEFAULT_BRANCH}"
  elif git -C "$FACTORY_DIR" rev-parse --verify --quiet "${DEFAULT_BRANCH}" >/dev/null; then
    BASE_REF="${DEFAULT_BRANCH}"
  else
    BASE_REF="HEAD"
  fi
  echo -e "  ${GREEN}✓${NC} Basis: ${BASE_REF}"

  # Worktree-Pfad: Geschwister-Ordner (konfigurierbar); Branch-Slashes → '-'.
  WT_BASE="${FACTORY_WORKTREE_BASE:-$(dirname "$FACTORY_DIR")/$(basename "$FACTORY_DIR").worktrees}"
  WORKDIR="$WT_BASE/${BRANCH_NAME//\//-}"
  mkdir -p "$WT_BASE"

  echo ""
  echo -e "${YELLOW}2/5  Lege Worktree an: ${WORKDIR}${NC}"
  if git -C "$FACTORY_DIR" worktree list --porcelain | grep -qxF "worktree $WORKDIR"; then
    echo -e "  ${YELLOW}⚠  Worktree existiert bereits – wird wiederverwendet${NC}"
  elif [ -e "$WORKDIR" ]; then
    echo -e "  ${YELLOW}⚠  Pfad existiert bereits (kein Worktree) – wird wiederverwendet${NC}"
  elif git -C "$FACTORY_DIR" show-ref --verify --quiet "refs/heads/$BRANCH_NAME"; then
    git -C "$FACTORY_DIR" worktree add "$WORKDIR" "$BRANCH_NAME"
    echo -e "  ${GREEN}✓${NC} Worktree für bestehenden Branch angelegt"
  else
    git -C "$FACTORY_DIR" worktree add -b "$BRANCH_NAME" "$WORKDIR" "$BASE_REF"
    echo -e "  ${GREEN}✓${NC} Worktree + Branch angelegt"
  fi

  # Gitignorete lokale Dateien mitspiegeln (Factory-ADR-063 E23–E27): sie wandern beim 'worktree add'
  # nicht mit. Vor dem Install-Schritt, damit sie auch bei fehlgeschlagener Installation daliegen.
  # '-d "$WORKDIR"': liegt am Worktree-Pfad eine reguläre Datei, greift oben der Wiederverwendungs-Zweig
  # und der Lauf geht weiter – jeder Dateizugriff darunter scheiterte dann mit ENOTDIR. Ohne diesen Guard
  # wäre die Spiegelung der neue (frühere) Abbruchpunkt des Skripts.
  # Opt-out: FACTORY_WT_SKIP_COPY gewinnt, sonst zählt der bisherige Name FACTORY_WT_SKIP_ENV (E27).
  SKIP_COPY="${FACTORY_WT_SKIP_COPY:-${FACTORY_WT_SKIP_ENV:-0}}"
  if [ "$SKIP_COPY" != "1" ] && [ -d "$WORKDIR" ]; then
    mirror_copy_files
  fi

  # Abhängigkeiten im Worktree bereitstellen, damit die Gates (lint/test) dort laufen.
  # Kommando aus commands.install (Q4, nothra/tch-gastro-services#431); ohne Eintrag entfällt der Schritt still.
  INSTALL_COMMAND="$(factory_cfg commands.install 2>/dev/null)" || INSTALL_COMMAND=""
  if [ "${FACTORY_WT_SKIP_INSTALL:-0}" != "1" ] && [ -n "$INSTALL_COMMAND" ]; then
    echo -e "  ${YELLOW}→${NC} $INSTALL_COMMAND im Worktree (FACTORY_WT_SKIP_INSTALL=1 überspringt)..."
    if (cd "$WORKDIR" && eval "$INSTALL_COMMAND" >/dev/null 2>&1); then
      echo -e "  ${GREEN}✓${NC} Abhängigkeiten installiert"
    else
      echo -e "  ${YELLOW}⚠  $INSTALL_COMMAND fehlgeschlagen – im Worktree manuell nachziehen${NC}"
    fi
  fi
else
  # ── In-Place-Modus (FACTORY_NO_WORKTREE=1): bisheriges Verhalten ────────────
  WORKDIR="$FACTORY_DIR"
  CURRENT_BRANCH=$(git -C "$WORKDIR" rev-parse --abbrev-ref HEAD)

  echo ""
  echo -e "${YELLOW}1/5  Aktualisiere ${DEFAULT_BRANCH}...${NC}"
  if [[ "$CURRENT_BRANCH" != "$DEFAULT_BRANCH" ]]; then
    git -C "$WORKDIR" checkout "$DEFAULT_BRANCH"
  fi
  git -C "$WORKDIR" pull --rebase origin "$DEFAULT_BRANCH"
  echo -e "  ${GREEN}✓${NC} ${DEFAULT_BRANCH} ist aktuell"

  echo ""
  echo -e "${YELLOW}2/5  Lege Branch an: ${BRANCH_NAME}${NC}"
  if git -C "$WORKDIR" show-ref --verify --quiet "refs/heads/$BRANCH_NAME"; then
    echo -e "  ${YELLOW}⚠  Branch existiert bereits – wechsle zu ihm${NC}"
    git -C "$WORKDIR" checkout "$BRANCH_NAME"
  else
    git -C "$WORKDIR" checkout -b "$BRANCH_NAME"
    echo -e "  ${GREEN}✓${NC} Branch erstellt"
  fi
fi

TASK_FILE="$WORKDIR/tasks/task-${TASK_ID}-${TASK_DESC}.md"

# ─── Task-Datei erstellen ────────────────────────────────────────────────────

echo ""
echo -e "${YELLOW}3/5  Task-Datei anlegen...${NC}"

if [[ -f "$TASK_FILE" ]]; then
  echo -e "  ${YELLOW}⚠  Task-Datei existiert bereits${NC}"
else
  mkdir -p "$WORKDIR/tasks"
  cat > "$TASK_FILE" << EOF
# Task ${TASK_ID}: ${TASK_DESC}

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
<!-- Was soll implementiert werden? -->

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [ ] GIVEN ... WHEN ... THEN ...

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: \`${BRANCH_NAME}\`
Erstellt: $(date +"%Y-%m-%d %H:%M")
EOF
  echo -e "  ${GREEN}✓${NC} Task-Datei erstellt: tasks/task-${TASK_ID}-${TASK_DESC}.md"
fi

# Task-Datei committen – sonst ist der gepushte Branch identisch zu main
# (leerer Draft-PR) und die Datei bliebe uncommitted im Working Tree.
git -C "$WORKDIR" add "$TASK_FILE"
if ! git -C "$WORKDIR" diff --cached --quiet; then
  git -C "$WORKDIR" commit -q -m "chore: Task ${TASK_ID} anlegen (${TASK_DESC//-/ })"
  echo -e "  ${GREEN}✓${NC} Task-Datei committet"
fi

# ─── Branch pushen ───────────────────────────────────────────────────────────

echo ""
echo -e "${YELLOW}4/5  Pushe Branch nach origin...${NC}"

PUSH_OK=0
if git -C "$WORKDIR" push -u origin "$BRANCH_NAME" 2>&1; then
  echo -e "  ${GREEN}✓${NC} Branch gepusht"
  PUSH_OK=1
else
  echo -e "  ${RED}✗ Push fehlgeschlagen – PR-Erstellung wird übersprungen${NC}"
  echo -e "    Manuell pushen: git push -u origin ${BRANCH_NAME}"
fi

# ─── Draft Pull Request erstellen ─────────────────────────────────────────────

echo ""
echo -e "${YELLOW}5/5  Erstelle Draft Pull Request...${NC}"

PR_TITLE="${COMMIT_TYPE}: ${TASK_DESC//-/ } (#${TASK_ID})"
# "Closes #<id>" schließt das Issue beim Merge automatisch. Eine bloße Referenz
# wie "(#<id>)" ist nur eine Erwähnung und lässt das Issue offen (siehe nothra/tch-gastro-services#74/#71/#76).
PR_DESC="Closes #${TASK_ID}

Task #${TASK_ID}: ${TASK_DESC//-/ }"

PR_CREATED=0

# gh erkennt das Repo über das cwd → im WORKDIR ausführen (Worktree-sicher).
if [[ $PUSH_OK -eq 1 ]] && command -v gh &>/dev/null; then
  if (cd "$WORKDIR" && gh pr create \
      --draft \
      --title "$PR_TITLE" \
      --body "$PR_DESC" \
      --base "$DEFAULT_BRANCH" 2>/dev/null); then
    echo -e "  ${GREEN}✓${NC} Draft-PR erstellt (GitHub)"
    PR_CREATED=1
  fi
fi

if [[ $PR_CREATED -eq 0 ]]; then
  echo -e "  ${YELLOW}⚠  PR manuell anlegen:${NC}"
  echo -e "     gh pr create --draft --title \"${PR_TITLE}\" --body \"${PR_DESC}\" --base ${DEFAULT_BRANCH}"
fi

# ─── Abschluss ───────────────────────────────────────────────────────────────

echo ""
echo -e "${GREEN}Bereit!${NC}"
echo "  Branch:     ${BRANCH_NAME}"
echo "  Arbeitsbaum: ${WORKDIR}"
echo "  Task-Datei: tasks/task-${TASK_ID}-${TASK_DESC}.md"
echo ""
echo -e "${CYAN}Nächste Schritte:${NC}"
if [ "$WORKTREE_MODE" = true ]; then
  echo "  0. In den isolierten Worktree wechseln (in dieser Session):"
  echo "       cd \"${WORKDIR}\""
  echo "     (Aufräumen nach dem Merge: git worktree remove \"${WORKDIR}\")"
fi
echo "  1. Task-Datei mit Beschreibung und Akzeptanzkriterien befüllen"
echo "     (oder: /requirements ${TASK_ID} in Claude Code, weiterhin in dieser Session)"
echo "  2. Implementieren starten: /implement ${TASK_ID} in Claude Code"
echo "     Empfehlung (keine Pflicht): dafür eine neue Claude-Session in diesem Arbeitsbaum"
echo "     öffnen – Kontext-Hygiene, siehe git-workflow.md → 'Eine Task = Eine Session'."
# Projektspezifischer Hinweis als Zusatz UNTER Schritt 2: er betrifft die Arbeit im Arbeitsbaum, die dort
# beginnt. Wortlaut aus start_work.hint (Q4, nothra/tch-gastro-services#431); in jedem Modus, unabhängig von
# einer Kopie (#47) – ohne Eintrag entfällt er still.
START_WORK_HINT="$(factory_cfg start_work.hint 2>/dev/null)" || START_WORK_HINT=""
[ -z "$START_WORK_HINT" ] || printf '%s\n' "$START_WORK_HINT" | sed 's/^/     /'
echo ""
echo -e "${YELLOW}⚡ Eigener Arbeitsbaum: parallele Sessions kollidieren nicht (kein geteilter HEAD).${NC}"
echo ""
