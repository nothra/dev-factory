#!/usr/bin/env bash
# pre-push.sh – Quality Gate vor jedem Push
#
# Wird ausgeführt: git push (über .git/hooks/pre-push)
# Blockiert den Push wenn Tests fehlschlagen.
#
# Gate-Kommandos: factory.config.yml → commands.* (Env FACTORY_*_COMMAND hat Vorrang).
# Projekteigene Checks: ausführbare Skripte in scripts/project/checks/pre-push.d/.
#
# Aufrufvertrag (Factory-ADR-070):
#   bash scripts/checks/pre-push.sh --hook [remote] [url]   – aus dem Hook-Rumpf (install-hooks.sh). Liest die Ziel-Refs
#       von stdin, eine Zeile je Ref: <local ref> <local sha> <remote ref> <remote sha>. Check 7 bewertet die Ziele;
#       eine fehlerhafte Zeile ist rot. Kommt keine Zeile, gilt der Handaufruf. stdin ist danach leer gelesen:
#       commands.test und die Skripte aus pre-push.d/ sehen nur EOF, nicht die Ref-Zeilen.
#   bash scripts/checks/pre-push.sh                         – Handaufruf (Gate). Liest stdin nie; Check 7 bewertet den
#       aktuellen Branch.
# Signal an pre-push.d/: Bei einem reinen Tag-Push (nur refs/tags/*) entfällt Check 1, und die Projekt-Checks erhalten
# FACTORY_PUSH_TAGS_ONLY=1. Ein Skript, das eine Suite startet, darf dann mit Exit 0 enden. In jedem anderen Fall ist die
# Variable entfernt, auch wenn sie von außen geerbt war.

set -euo pipefail

FACTORY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# shellcheck source=../lib/gate-config.sh
source "$FACTORY_DIR/scripts/lib/gate-config.sh"

# ─── Ziel-Refs des Pushs (Factory-ADR-070 §1, §2) ────────────────────────────
PUSH_REFS_GIVEN=0     # 1 = git hat mindestens eine Ziel-Zeile übergeben
PUSH_REFS_INVALID=0   # 1 = mindestens eine Zeile ist nicht auswertbar
PUSH_TAGS_ONLY=0      # 1 = alle Ziele sind Tags (und alle Zeilen auswertbar)
PUSH_MAIN_TARGETS=""  # Haupt-Branches unter den Zielen, durch Leerzeichen getrennt

# classify_remote_ref <remote-ref> → main | tag | other | invalid
classify_remote_ref() {
  case "$1" in
    refs/heads/main | refs/heads/master) echo main ;;
    refs/tags/*) echo tag ;;
    refs/*) echo other ;;
    *) echo invalid ;;
  esac
}

# read_push_targets – liest die Ref-Zeilen von stdin vollständig und setzt die PUSH_*-Variablen oben.
read_push_targets() {
  local line remote_ref remote_sha extra non_tag=0
  while IFS= read -r line || [ -n "$line" ]; do
    PUSH_REFS_GIVEN=1
    # Nur der remote ref zählt (ADR-070 §2); local ref und local sha werden übersprungen.
    read -r _ _ remote_ref remote_sha extra <<< "$line" || true
    if [ -z "$remote_sha" ] || [ -n "$extra" ]; then
      PUSH_REFS_INVALID=1
      continue
    fi
    case "$(classify_remote_ref "$remote_ref")" in
      main) PUSH_MAIN_TARGETS="${PUSH_MAIN_TARGETS:+$PUSH_MAIN_TARGETS }${remote_ref#refs/heads/}"; non_tag=1 ;;
      tag) ;;
      other) non_tag=1 ;;
      *) PUSH_REFS_INVALID=1 ;;
    esac
  done
  if [ "$PUSH_REFS_GIVEN" -eq 1 ] && [ "$PUSH_REFS_INVALID" -eq 0 ] && [ "$non_tag" -eq 0 ]; then
    PUSH_TAGS_ONLY=1
  fi
}

if [ "${1:-}" = "--hook" ]; then
  read_push_targets
fi

# FACTORY_PUSH_TAGS_ONLY nur bei reinem Tag-Push; ein geerbter Wert darf keine Suite abschalten (ADR-070 §3).
# Direkt nach der Klassifikation, damit kein Check mit einem geerbten Wert läuft.
if [ "$PUSH_TAGS_ONLY" -eq 1 ]; then
  export FACTORY_PUSH_TAGS_ONLY=1
else
  unset FACTORY_PUSH_TAGS_ONLY
fi

echo ""
echo -e "${YELLOW}Pre-Push Checks...${NC}"

FAILED=0

# ─── Check 1: Test-Suite ausführen ───────────────────────────────────────────
# Kommando aus commands.test bzw. FACTORY_TEST_COMMAND – kein stiller Default.
# Bei einem reinen Tag-Push entfällt die Suite: ein Tag bringt keinen neuen Code, den getaggten Stand prüft der Server.
if [ "$PUSH_TAGS_ONLY" -eq 1 ]; then
  echo -e "  ${YELLOW}⚠${NC}  Tests: übersprungen – reiner Tag-Push (nur refs/tags/*), kein neuer Code (Factory-ADR-070)"
elif TEST_COMMAND="$(gate_command test required)"; then
  echo -e "  ${YELLOW}→${NC} Tests: $TEST_COMMAND"
  if eval "$TEST_COMMAND"; then
    echo -e "  ${GREEN}✓${NC} Alle Tests grün"
  else
    echo -e "  ${RED}✗${NC} Tests fehlgeschlagen – push blockiert"
    echo ""
    echo -e "  Ausführen für Details: $TEST_COMMAND"
    FAILED=1
  fi
else
  echo -e "  ${RED}✗${NC} Tests: Kommando nicht konfiguriert – push blockiert (commands.test)"
  FAILED=1
fi

# ─── Check 2: Typecheck ───────────────────────────────────────────────────────
# Fängt Typfehler, die Lint und Tests nicht erkennen: ein Test-Runner, der Quelltext
# nur transpiliert, entfernt die Typen vor der Ausführung (kein Type-Check), und ein Linter
# ohne Typinformation sieht sie ebenfalls nicht. Nur der eigentliche Typecheck bzw. Build
# findet diese Fehler – aus nothra/tch-gastro-services#137 (Build-Break unbemerkt bis zum
# manuellen Build vor dem Merge).
if TYPECHECK_COMMAND="$(gate_command typecheck required)"; then
  echo -e "  ${YELLOW}→${NC} Typecheck: $TYPECHECK_COMMAND"
  if eval "$TYPECHECK_COMMAND" > /dev/null 2>&1; then
    echo -e "  ${GREEN}✓${NC} Typecheck bestanden"
  else
    echo -e "  ${RED}✗${NC} Typecheck fehlgeschlagen – push blockiert"
    echo -e "     Ausführen für Details: $TYPECHECK_COMMAND"
    FAILED=1
  fi
else
  echo -e "  ${RED}✗${NC} Typecheck: Kommando nicht konfiguriert – push blockiert (commands.typecheck)"
  FAILED=1
fi

# ─── Check 3: Format ─────────────────────────────────────────────────────────
# Erzwingt Format-Konformität vor dem Push. Ohne dieses Gate drifteten unbemerkt
# 38 Dateien aus dem Format (nothra/tch-gastro-services#149) – weder pre-commit noch CI prüften den Format-Check.
# Ausgabe NICHT unterdrücken: ein Format-Check listet bei Drift typischerweise die betroffenen
# Dateien – direkt umsetzbar mit dem Format-Kommando des Projekts (anders als die meist sehr lange Typecheck-Ausgabe).
# Optionales Kommando (commands.format bzw. FACTORY_FORMAT_COMMAND): ein BEWUSST leer gesetztes
# FACTORY_FORMAT_COMMAND="" – oder ein leerer commands.format – deaktiviert das Gate (expliziter
# Opt-out, unten der else-Zweig); ein leerer Env-Wert fällt nicht still auf die Config zurück.
FORMAT_COMMAND="$(gate_command format optional)" || FAILED=1
if [ -n "$FORMAT_COMMAND" ]; then
  echo -e "  ${YELLOW}→${NC} Format: $FORMAT_COMMAND"
  if eval "$FORMAT_COMMAND"; then
    echo -e "  ${GREEN}✓${NC} Format bestanden"
  else
    echo -e "  ${RED}✗${NC} Format-Drift – push blockiert"
    echo -e "     Beheben mit dem Format-Kommando des Projekts (commands.format)"
    FAILED=1
  fi
else
  echo -e "  ${YELLOW}⚠${NC}  Format: deaktiviert (commands.format / FACTORY_FORMAT_COMMAND leer)"
fi

# ─── Check 4: Projekt-Erweiterungspunkt ──────────────────────────────────────
# Ausführbare Skripte aus scripts/project/checks/pre-push.d/ (lexikalisch) – die projekteigenen
# Checks des Konsumenten. Fehlendes oder leeres Verzeichnis ist kein Fehler;
# Fehlschlag oder fehlendes Ausführbar-Bit blockiert den Push (Skriptname in der Meldung).
# run_project_checks zeigt die Ausgabe eines Checks nur bei Fehlschlag. Den Skip der Projekt-Suiten meldet deshalb das
# Gate selbst (AK6: die Ausgabe sagt, dass und warum beide Suiten entfallen).
if [ "$PUSH_TAGS_ONLY" -eq 1 ]; then
  echo -e "  ${YELLOW}⚠${NC}  Projekt-Suiten (pre-push.d): übersprungen – reiner Tag-Push, Signal FACTORY_PUSH_TAGS_ONLY=1 (Factory-ADR-070)"
fi
run_project_checks "$FACTORY_DIR/scripts/project/checks/pre-push.d" || FAILED=1

# ─── Check 5: Git-Hooks installiert ──────────────────────────────────────────
# Fail-closed-Verifikation, dass pre-commit/pre-push/commit-msg im gemeinsamen
# Git-Verzeichnis vorhanden und ausführbar sind – ein vergessener Retrofit von
# install-hooks.sh (frischer Clone, gelöschtes .git/hooks) bliebe sonst unbemerkt
# (Issue nothra/tch-gastro-services#265, ADR-042 §Consequences).
HOOKS_INSTALLED_CHECK="$FACTORY_DIR/scripts/checks/hooks-installed-check.sh"
if [ -f "$HOOKS_INSTALLED_CHECK" ]; then
  echo -e "  ${YELLOW}→${NC} Git-Hooks: pre-commit/pre-push/commit-msg installiert?"
  if HOOKS_INSTALLED_OUTPUT="$(FACTORY_DIR="$FACTORY_DIR" bash "$HOOKS_INSTALLED_CHECK" 2>&1)"; then
    echo -e "  ${GREEN}✓${NC} Git-Hooks installiert und ausführbar"
  else
    echo -e "  ${RED}✗${NC} Git-Hooks fehlen oder sind nicht ausführbar – push blockiert"
    echo "$HOOKS_INSTALLED_OUTPUT" | sed 's/^/     /'
    FAILED=1
  fi
else
  echo -e "  ${YELLOW}⚠${NC}  Git-Hooks-Check fehlt ($HOOKS_INSTALLED_CHECK) – übersprungen"
fi

# ─── Check 6: Deckel für den @import-Dauerkontext ────────────────────────────
# CLAUDE.md + rekursiv alle @-eingebundenen Dateien werden bei jeder Session und jedem
# Pipeline-Schritt vollständig geladen. ADR-037 wollte diesen Kontext per Prosa-Konvention
# schlank halten – der Lessons-Index lief trotzdem von ~80 auf 341 Zeilen. Deshalb ein Gate
# statt einer zweiten Konvention (ADR-047 §4). Fail-closed auch bei nicht lesbarer Referenz.
IMPORT_CONTEXT_CHECK="$FACTORY_DIR/scripts/checks/import-context-limit-check.sh"
if [ -f "$IMPORT_CONTEXT_CHECK" ]; then
  echo -e "  ${YELLOW}→${NC} @import-Kontext: CLAUDE.md + Imports unter der Grenze?"
  if IMPORT_CONTEXT_OUTPUT="$(FACTORY_DIR="$FACTORY_DIR" bash "$IMPORT_CONTEXT_CHECK" 2>&1)"; then
    # Ausgabe des Checks verbatim (enthält bereits ✓ + Ist/Grenze) – die Zahl zeigt,
    # wie viel Luft bis zum Deckel bleibt, bevor er blockiert.
    echo "$IMPORT_CONTEXT_OUTPUT" | sed 's/^/  /'
  else
    echo -e "  ${RED}✗${NC} @import-Kontext-Deckel rot – push blockiert"
    echo "$IMPORT_CONTEXT_OUTPUT" | sed 's/^/     /'
    FAILED=1
  fi
else
  echo -e "  ${YELLOW}⚠${NC}  @import-Kontext-Deckel fehlt ($IMPORT_CONTEXT_CHECK) – übersprungen"
fi

# ─── Check 6a: Zuordnung Factory/Projekt vollständig ──────────────────────────
# Jede getrackte Datei gehört genau einer Seite (docs/factory/OWNERSHIP.md, ADR-063 D11).
# Eine neue Datei ohne Zeile in der Tabelle blockiert den Push – dasselbe prüft CI über die
# Self-Test-Suite (factory-self-test), damit ein umgangener Hook nicht reicht (nothra/tch-gastro-services#426).
OWNERSHIP_CHECK="$FACTORY_DIR/scripts/checks/ownership-check.sh"
if [ -f "$OWNERSHIP_CHECK" ]; then
  echo -e "  ${YELLOW}→${NC} Zuordnung: jede getrackte Datei genau einer Seite (factory|project)?"
  if OWNERSHIP_OUTPUT="$(FACTORY_DIR="$FACTORY_DIR" bash "$OWNERSHIP_CHECK" 2>&1)"; then
    echo "$OWNERSHIP_OUTPUT" | sed 's/^/  /'
  else
    echo -e "  ${RED}✗${NC} Zuordnungstabelle unvollständig oder mehrdeutig – push blockiert"
    echo "$OWNERSHIP_OUTPUT" | sed 's/^/     /'
    FAILED=1
  fi
else
  echo -e "  ${YELLOW}⚠${NC}  Zuordnungs-Check fehlt ($OWNERSHIP_CHECK) – übersprungen"
fi

# ─── Check 6a2: ADR-Nummern eindeutig ────────────────────────────────────────
# Zwei parallel entstandene ADRs griffen dieselbe Nummer (040, Factory-Issue #123) – ein Verweis `ADR-NNN`
# löst dann nicht mehr eindeutig auf. Geprüft werden docs/factory/adr/ und die Projekt-ADRs
# in docs/adr/. Im Factory-Repo prüft CI (Self-Test-Suite) nur docs/factory/adr/, im Konsumenten keines von beiden –
# docs/adr/ deckt allein dieser Hook ab.
ADR_COLLISION_CHECK="$FACTORY_DIR/scripts/checks/adr-number-collision-check.sh"
if [ -f "$ADR_COLLISION_CHECK" ]; then
  echo -e "  ${YELLOW}→${NC} ADR-Nummern: jede Nummer in docs/factory/adr/ und docs/adr/ nur einmal vergeben?"
  if ADR_COLLISION_OUTPUT="$(FACTORY_DIR="$FACTORY_DIR" bash "$ADR_COLLISION_CHECK" 2>&1)"; then
    echo "$ADR_COLLISION_OUTPUT" | sed 's/^/  /'
  else
    echo -e "  ${RED}✗${NC} ADR-Nummern-Check rot (doppelte Nummer oder Prüfung nicht möglich) – push blockiert"
    echo "$ADR_COLLISION_OUTPUT" | sed 's/^/     /'
    FAILED=1
  fi
else
  echo -e "  ${YELLOW}⚠${NC}  ADR-Nummern-Check fehlt ($ADR_COLLISION_CHECK) – übersprungen"
fi

# ─── Check 6b: Übernommene Factory-Dateien unverändert ───────────────────────
# Lokale Stufe des Integritäts-Gates (offline, Factory-ADR-063 E8): Hashes aus factory.lock + zusammengesetzte
# Dateien == Fragmente. Im Factory-Repo (kein factory.lock) ein No-op; die CI-Stufe prüft zusätzlich das Manifest.
INTEGRITY_CHECK="$FACTORY_DIR/scripts/checks/factory-integrity-check.sh"
if [ -f "$INTEGRITY_CHECK" ]; then
  if INTEGRITY_OUTPUT="$(FACTORY_DIR="$FACTORY_DIR" bash "$INTEGRITY_CHECK" 2>&1)"; then
    echo -e "  ${GREEN}✓${NC} Factory-Integrität (übernommene Dateien)"
  else
    echo -e "  ${RED}✗${NC} Übernommene Factory-Dateien geändert – push blockiert"
    echo "$INTEGRITY_OUTPUT" | sed 's/^/     /'
    FAILED=1
  fi
else
  echo -e "  ${YELLOW}⚠${NC}  Integritäts-Check fehlt ($INTEGRITY_CHECK) – übersprungen"
fi

# ─── Check 7: Nicht auf main/master pushen ohne PR ───────────────────────────
# Mit Ref-Angaben (Hook) zählen die Ziele des Pushs, ohne sie (Handaufruf) der aktuelle Branch (ADR-070 §2, §4).
# Beide Wege klassifizieren über classify_remote_ref; danach gibt es nur einen Ausgabepfad.
if [ "$PUSH_REFS_GIVEN" -eq 1 ]; then
  CHECK7_SUBJECT="Ziele: kein main/master"
  CHECK7_SOURCE="Ziel-Ref des Pushs"
else
  CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
  CHECK7_SUBJECT="Branch: $CURRENT_BRANCH (nicht main/master)"
  CHECK7_SOURCE="aktueller Branch"
  if [ "$(classify_remote_ref "refs/heads/$CURRENT_BRANCH")" = main ]; then
    PUSH_MAIN_TARGETS="$CURRENT_BRANCH"
  fi
fi
if [ "$PUSH_REFS_INVALID" -eq 1 ]; then
  echo -e "  ${RED}✗${NC} Ref-Angaben nicht auswertbar – push blockiert (unerwartetes Zeilenformat auf stdin)"
  FAILED=1
fi
if [ -n "$PUSH_MAIN_TARGETS" ]; then
  echo -e "  ${RED}✗${NC} Direkter Push auf $PUSH_MAIN_TARGETS nicht erlaubt ($CHECK7_SOURCE)"
  echo -e "     Bitte einen Pull Request erstellen (gh pr create)"
  FAILED=1
elif [ "$PUSH_REFS_INVALID" -eq 0 ]; then
  echo -e "  ${GREEN}✓${NC} $CHECK7_SUBJECT"
fi

# ─── Ergebnis ────────────────────────────────────────────────────────────────
echo ""
if [ "$FAILED" -eq 1 ]; then
  echo -e "${RED}Pre-Push fehlgeschlagen. Push blockiert.${NC}"
  exit 1
else
  echo -e "${GREEN}Pre-Push bestanden.${NC}"
  exit 0
fi
