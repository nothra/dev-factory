#!/usr/bin/env bash
# 10-docker-env.sh – Preflight des Factory-Repos: läuft die Docker-Umgebung für die Self-Test-Suiten? (Factory-Issue #55)
#
# Aufgerufen über den Erweiterungspunkt scripts/project/checks/preflight.d/ (Factory-ADR-067) von start-work.sh und
# vom Preflight von run-pipeline.sh – nur warnend: Exit immer 0, der Aufrufer läuft in jedem Fall weiter.
# Beide Suiten laufen lokal im Linux-Container (scripts/project/lib/selftest-container.sh); ohne Docker werden sie beim
# Push übersprungen. Darum der Hinweis schon beim Start, mit Startangebot, solange die Arbeit noch nicht getan ist.
#
# Fragen nur über ein Terminal (FACTORY_TTY, Default /dev/tty; les- und schreibbar und öffnbar). Ohne Terminal
# (Claude-Session, GUI-Client, CI) nur die Warnung – nie ein Start. Variablen:
#   FACTORY_DOCKER_START_COMMAND   Startbefehl (Default in der Bibliothek: colima start)
#   FACTORY_DOCKER_START_TIMEOUT   EINE Frist für Startbefehl und Warten auf `docker info` zusammen (Default: 90 s);
#                                  danach geht der Ablauf weiter, der Startbefehl läuft im Hintergrund weiter
#   FACTORY_DOCKER_PROMPT_TIMEOUT  Wartezeit auf die Antwort (Default: 30 s)
#   FACTORY_DOCKER_INFO_TIMEOUT    Zeitgrenze je `docker info` (Default in der Bibliothek: 5 s)

set -uo pipefail

# Aus einer Hintergrund-Prozessgruppe (z. B. `run-pipeline.sh 55 &`) hielte SIGTTIN das Skript beim Lesen vom Terminal
# an, `read -t` griffe nie (AK-D8). Ignoriert scheitert das Lesen mit EIO, und der Rückfall-Hinweis greift.
trap '' TTIN TTOU

YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m'
TTY="${FACTORY_TTY:-/dev/tty}"
PROMPT_TIMEOUT="${FACTORY_DOCKER_PROMPT_TIMEOUT:-30}"

# shellcheck source=../../lib/selftest-container.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/selftest-container.sh" || exit 0

# Farb-Reset am Zeilenende: die Zeile „✓ Docker-Umgebung läuft" (AK-D1) bleibt zusammenhängend
ok() { echo -e "  ${GREEN}✓ Docker-Umgebung läuft${NC}"; }
warn() { echo -e "  ${YELLOW}⚠${NC}  $*"; }
fallback_hint() {
  warn "Ohne Docker überspringt git push beide Self-Test-Suiten (CI prüft); Host-Lauf erzwingen: FACTORY_FORCE_FULL_SUITE=1"
}

# terminal_available – les- und schreibbar UND öffnbar: ohne steuerndes Terminal scheitert das Öffnen trotz Rechten.
terminal_available() {
  [ -r "$TTY" ] && [ -w "$TTY" ] && { exec 3< "$TTY"; } 2> /dev/null && exec 3<&-
}

# is_yes <antwort> – j/ja/y/yes in beliebiger Groß-/Kleinschreibung (bash 3.2: kein ${var,,})
is_yes() {
  case "$1" in
    [jJ] | [jJ][aA] | [yY] | [yY][eE][sS]) return 0 ;;
    *) return 1 ;;
  esac
}

# start_docker – startet den Startbefehl im Hintergrund und wartet bis zur EINEN Frist, dass `docker info` antwortet.
# Der Startbefehl wird nach Ablauf nicht beendet (ein erster colima-Start lädt ggf. ein VM-Image); seine Ausgabe geht in
# eine Logdatei, damit er weder die Ausgabe des Aufrufers noch eine Befehlsersetzung offen hält.
start_docker() {
  local deadline=$((SECONDS + SELFTEST_DOCKER_START_TIMEOUT)) log pid start_rc=""
  log="$(mktemp "${TMPDIR:-/tmp}/factory-docker-start.XXXXXX")" || log=/dev/null
  echo "  → Starte Docker-Umgebung: $SELFTEST_DOCKER_START_COMMAND (Ausgabe: $log)"
  bash -c "$SELFTEST_DOCKER_START_COMMAND" < /dev/null > "$log" 2>&1 &
  pid=$!
  while [ "$SECONDS" -lt "$deadline" ]; do
    [ "$(docker_env_state)" = running ] && { ok; return 0; }
    if [ -z "$start_rc" ] && ! kill -0 "$pid" 2> /dev/null; then
      start_rc=0
      wait "$pid" || start_rc=$?
      if [ "$start_rc" -ne 0 ]; then
        warn "Startbefehl '$SELFTEST_DOCKER_START_COMMAND' ist fehlgeschlagen (Exit $start_rc, FACTORY_DOCKER_START_COMMAND; Ausgabe: $log)."
        fallback_hint
        return 0
      fi
    fi
    sleep 1
  done
  [ "$(docker_env_state)" = running ] && { ok; return 0; }
  warn "Zeitgrenze ${SELFTEST_DOCKER_START_TIMEOUT} s abgelaufen: die Docker-Umgebung antwortet noch nicht."
  [ -n "$start_rc" ] || warn "Der Startbefehl läuft im Hintergrund weiter (Ausgabe: $log)."
  fallback_hint
}

main() {
  local state answer=""
  state="$(docker_env_state)"
  case "$state" in
    running) ok; return 0 ;;
    missing)
      warn "docker ist nicht installiert – die Self-Test-Suiten laufen lokal im Linux-Container (z. B. colima)."
      fallback_hint
      return 0 ;;
  esac
  warn "Docker-Umgebung läuft nicht – die Self-Test-Suiten laufen lokal im Linux-Container."
  if ! terminal_available; then
    warn "Starten mit: $SELFTEST_DOCKER_START_COMMAND"
    fallback_hint
    return 0
  fi
  printf 'Docker-Umgebung jetzt starten? [j/N] ' 2> /dev/null >> "$TTY"
  read -r -t "$PROMPT_TIMEOUT" answer < "$TTY" 2> /dev/null || answer=""
  if is_yes "$answer"; then start_docker; else fallback_hint; fi
}

main
exit 0
