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
#   FACTORY_DOCKER_START_COMMAND   Startbefehl (Default: colima start)
#   FACTORY_DOCKER_START_TIMEOUT   Wartezeit nach dem Start bis `docker info` antwortet (Default: 90 s)
#   FACTORY_DOCKER_PROMPT_TIMEOUT  Wartezeit auf die Antwort (Default: 30 s)
#   FACTORY_DOCKER_INFO_TIMEOUT    Zeitgrenze je `docker info` (Default: 5 s, siehe Bibliothek)

set -uo pipefail

YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m'
TTY="${FACTORY_TTY:-/dev/tty}"
START_COMMAND="${FACTORY_DOCKER_START_COMMAND:-colima start}"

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

# wait_until_running – pollt `docker info` bis zur Zeitgrenze; Exit 0, sobald die Umgebung läuft
wait_until_running() {
  local deadline=$((SECONDS + ${FACTORY_DOCKER_START_TIMEOUT:-90}))
  while [ "$SECONDS" -lt "$deadline" ]; do
    [ "$(docker_env_state)" = running ] && return 0
    sleep 1
  done
  [ "$(docker_env_state)" = running ]
}

start_docker() {
  echo "  → Starte Docker-Umgebung: $START_COMMAND"
  if ! run_with_timeout "${FACTORY_DOCKER_START_TIMEOUT:-90}" bash -c "$START_COMMAND" < /dev/null; then
    warn "Startbefehl '$START_COMMAND' ist fehlgeschlagen oder fehlt (FACTORY_DOCKER_START_COMMAND)."
    fallback_hint
    return 0
  fi
  if wait_until_running; then
    ok
  else
    warn "Docker-Umgebung antwortet nach ${FACTORY_DOCKER_START_TIMEOUT:-90} s noch nicht."
    fallback_hint
  fi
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
    warn "Starten mit: $START_COMMAND"
    fallback_hint
    return 0
  fi
  printf 'Docker-Umgebung jetzt starten? [j/N] ' >> "$TTY"
  read -r -t "${FACTORY_DOCKER_PROMPT_TIMEOUT:-30}" answer < "$TTY" || answer=""
  case "$answer" in
    j|J|ja|Ja|JA|y|Y|yes) start_docker ;;
    *) fallback_hint ;;
  esac
}

main
exit 0
