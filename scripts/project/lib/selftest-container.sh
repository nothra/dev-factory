#!/usr/bin/env bash
# selftest-container.sh – Bibliothek des Factory-Repos: Self-Test-Suiten in einem Linux-Container (gesourct, nicht ausgeführt)
#
# Warum (Factory-Issue #55, Spec docs/specs/spec-55-suite-im-linux-container.md): Auf macOS autorisiert die zentral
# verwaltete Echtzeitprüfung jeden Prozessstart; beide Suiten brauchen lokal ~48 min statt ~3 min in CI. In einem
# Linux-Container (colima/Docker) laufen sie in ~97 s. Projekteigen, nicht ausgeliefert; Begründung in tasks/task-55-*.md.
#
# Stellt bereit:
#   docker_env_state                    gibt missing | stopped | running aus („läuft" = `docker info` gelingt in der
#                                       Zeitgrenze FACTORY_DOCKER_INFO_TIMEOUT, Default 5 s; verweigerter Socket = stopped)
#   run_with_timeout <s> <befehl…>      Befehl mit Zeitgrenze (macOS hat kein `timeout`); Exit des Befehls, sonst ≠ 0
#   selftest_image_ref                  Tag factory-selftest:<12 Zeichen SHA-256 über Dockerfile + install-yq.sh>
#   ensure_selftest_image <ref>         baut nur, wenn der Tag fehlt (Build-Kontext: genau diese zwei Dateien)
#   run_in_selftest_container <skript>  führt <skript> (relativ zur Wurzel) im Container auf einer Kopie des Arbeitsstands aus;
#                                       Exit-Code = der des Skripts, Startfehler ≠ 0 mit genanntem Schritt
#   selftest_skip_warning <suite> <zustand>
#                                       mehrzeilige Warnung für den Rückfall ohne Docker
#
# Erwartet ROOT (Wurzel des getesteten Worktrees). Nähte für Tests: FACTORY_DOCKER_CMD (Default docker).
# Liest nie vom Terminal: Gate und Hook fragen nichts (AK-C2); das Startangebot steht in preflight.d/10-docker-env.sh.

SELFTEST_DOCKERFILE_REL="scripts/project/container/Dockerfile"
SELFTEST_INSTALL_YQ_REL="scripts/install-yq.sh"
SELFTEST_CONTAINER_NAME=""
SELFTEST_CLIENT_PID=""

_docker() { "${FACTORY_DOCKER_CMD:-docker}" "$@"; }

run_with_timeout() {
  local seconds="$1" pid watchdog rc
  shift
  "$@" &
  pid=$!
  # Ausgabe des Wächters umgeleitet: ein übrig bleibendes `sleep` hält sonst eine Befehlsersetzung des Aufrufers offen.
  ( sleep "$seconds" && kill -TERM "$pid" ) > /dev/null 2>&1 &
  watchdog=$!
  wait "$pid"
  rc=$?
  kill "$watchdog" 2>/dev/null
  wait "$watchdog" 2>/dev/null
  return "$rc"
}

docker_env_state() {
  if ! command -v "${FACTORY_DOCKER_CMD:-docker}" > /dev/null 2>&1; then
    echo missing
  elif run_with_timeout "${FACTORY_DOCKER_INFO_TIMEOUT:-5}" _docker info > /dev/null 2>&1; then
    echo running
  else
    echo stopped
  fi
}

_sha256_stdin() {
  if command -v sha256sum > /dev/null 2>&1; then sha256sum; else shasum -a 256; fi
}

selftest_image_ref() {
  local hash
  hash="$(cat "$ROOT/$SELFTEST_DOCKERFILE_REL" "$ROOT/$SELFTEST_INSTALL_YQ_REL" | _sha256_stdin)" || return 1
  printf 'factory-selftest:%s' "${hash:0:12}"
}

# _selftest_fail <schritt> [detail] – rote Meldung mit dem gescheiterten Schritt (AK-A8), Rückgabe 1
_selftest_fail() {
  echo -e "  ${RED:-}✗${NC:-} Self-Test-Container: $1 fehlgeschlagen${2:+ – $2}" >&2
  return 1
}

ensure_selftest_image() {
  local ref="$1" context rc
  _docker image inspect "$ref" > /dev/null 2>&1 && return 0
  echo "Self-Test-Container: baue Image $ref (einmalig je Image-Definition) …"
  context="$(mktemp -d)" || { _selftest_fail "Image-Bau" "kein temporäres Verzeichnis"; return 1; }
  cp "$ROOT/$SELFTEST_DOCKERFILE_REL" "$ROOT/$SELFTEST_INSTALL_YQ_REL" "$context/" \
    || { rm -rf "$context"; _selftest_fail "Image-Bau" "Image-Definition nicht kopierbar"; return 1; }
  _docker build -t "$ref" "$context" >&2
  rc=$?
  rm -rf "$context"
  [ "$rc" -eq 0 ] || { _selftest_fail "Image-Bau" "docker build endete mit $rc"; return 1; }
}

# selftest_worktree_files – NUL-getrennt: getrackte (ohne gelöschte) und untracked, nicht ignorierte Dateien des
# Arbeitsstands. Die Existenzprüfung ersetzt einen Abgleich mit `git ls-files --deleted` (bash 3.2 ohne assoziative Arrays).
selftest_worktree_files() {
  local path
  git -C "$ROOT" rev-parse --git-dir > /dev/null 2>&1 || return 1
  while IFS= read -r -d '' path; do
    if [ -e "$ROOT/$path" ] || [ -L "$ROOT/$path" ]; then printf '%s\0' "$path"; fi
  done < <(git -C "$ROOT" ls-files -z --cached --others --exclude-standard)
}

# Läuft im Container als Benutzer des Images (unprivilegiert); $1 = Branchname, $2 = Skript relativ zur Wurzel.
# Ein frisches Repo mit genau einem Commit bildet den Arbeitsstand ab wie ein CI-Checkout (AK-A4).
# shellcheck disable=SC2016
SELFTEST_CONTAINER_SCRIPT='
fail() { echo "✗ Self-Test-Container: $1 fehlgeschlagen" >&2; exit 1; }
mkdir -p "$HOME/work" && cd "$HOME/work" || fail "Anlegen des Arbeitsverzeichnisses"
tar -xf - || fail "Entpacken des Arbeitsstands"
{ git init -q -b "$1" 2>/dev/null || git init -q -b selftest; } || fail "git init"
{ git add -A -f && git -c commit.gpgsign=false commit -q --no-verify -m "Arbeitsstand (Self-Test-Container)"; } \
  || fail "Snapshot-Commit"
bash scripts/install-hooks.sh > /dev/null || fail "Hook-Installation (scripts/install-hooks.sh)"
exec bash "$2"
'

# _selftest_abort – Strg-C/TERM: Container entfernen, Client beenden, Exit ≠ 0
_selftest_abort() {
  [ -z "$SELFTEST_CLIENT_PID" ] || kill "$SELFTEST_CLIENT_PID" 2>/dev/null
  [ -z "$SELFTEST_CONTAINER_NAME" ] || _docker rm -f "$SELFTEST_CONTAINER_NAME" > /dev/null 2>&1
  echo "Self-Test-Container: abgebrochen, Container $SELFTEST_CONTAINER_NAME entfernt" >&2
  exit 130
}

run_in_selftest_container() {
  local script="$1" ref branch copy_rc_file rc copy_rc
  ref="$(selftest_image_ref)" || { _selftest_fail "Image-Bau" "Image-Definition nicht lesbar"; return 1; }
  ensure_selftest_image "$ref" || return 1
  branch="$(git -C "$ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null)" || branch=selftest
  [ "$branch" != HEAD ] || branch=selftest
  copy_rc_file="$(mktemp)" || { _selftest_fail "Kopieren des Arbeitsstands" "keine temporäre Datei"; return 1; }
  # Eindeutiger Name: parallele Worktrees stören sich nicht; der Name erlaubt das Aufräumen bei Strg-C.
  SELFTEST_CONTAINER_NAME="factory-selftest-$$-$RANDOM$RANDOM"
  trap _selftest_abort INT TERM
  echo "Self-Test-Container: $script im Container ($ref, Branch $branch)"
  # Kopie über stdin statt Bind-Mount (AK-A5). Im Hintergrund + wait, damit ein Signal sofort den Trap auslöst.
  { (cd "$ROOT" && selftest_worktree_files | COPYFILE_DISABLE=1 tar -cf - --null --no-xattrs -T -); echo $? > "$copy_rc_file"; } \
    | _docker run -i --rm --init --name "$SELFTEST_CONTAINER_NAME" "$ref" bash -c "$SELFTEST_CONTAINER_SCRIPT" _ "$branch" "$script" &
  SELFTEST_CLIENT_PID=$!
  wait "$SELFTEST_CLIENT_PID"
  rc=$?
  trap - INT TERM
  SELFTEST_CLIENT_PID=""
  copy_rc="$(cat "$copy_rc_file" 2>/dev/null)"
  rm -f "$copy_rc_file"
  if [ "$rc" -eq 125 ]; then
    _selftest_fail "Container-Start" "docker run endete mit 125"
    return 125
  fi
  if [ "${copy_rc:-1}" != 0 ]; then
    _selftest_fail "Kopieren des Arbeitsstands" "Dateiliste/tar endete mit ${copy_rc:-unbekannt}"
    [ "$rc" -ne 0 ] || rc=1
  fi
  return "$rc"
}

selftest_skip_warning() {
  local suite="$1" state="$2" reason
  case "$state" in
    missing) reason="docker ist nicht installiert" ;;
    *) reason="die Docker-Umgebung läuft nicht (docker info ohne Antwort in ${FACTORY_DOCKER_INFO_TIMEOUT:-5} s)" ;;
  esac
  echo -e "${YELLOW:-}⚠ ══════════════════════════════════════════════════════════════════════${NC:-}"
  echo -e "${YELLOW:-}⚠  $suite lokal NICHT getestet: $reason.${NC:-}"
  echo -e "${YELLOW:-}⚠  CI prüft weiterhin (Jobs factory-self-test, project-self-test).${NC:-}"
  echo -e "${YELLOW:-}⚠  Docker starten: ${FACTORY_DOCKER_START_COMMAND:-colima start}${NC:-}"
  echo -e "${YELLOW:-}⚠  Host-Lauf erzwingen (langsam): FACTORY_FORCE_FULL_SUITE=1 git push${NC:-}"
  echo -e "${YELLOW:-}⚠ ══════════════════════════════════════════════════════════════════════${NC:-}"
}
