#!/usr/bin/env bash
# selftest-container.sh – Bibliothek des Factory-Repos: Self-Test-Suiten in einem Linux-Container (gesourct, nicht ausgeführt)
#
# Warum (Factory-Issue #55): Auf macOS autorisiert die zentral verwaltete Echtzeitprüfung jeden Prozessstart; die Suiten
# brauchen lokal ein Vielfaches der CI-Laufzeit, im Linux-Container (colima/Docker) etwa so lange wie in CI. Messwerte:
# Spec docs/specs/spec-55-suite-im-linux-container.md. Projekteigen, nicht ausgeliefert; Begründung in tasks/task-55-*.md.
#
# Stellt bereit:
#   docker_env_state                    gibt missing | stopped | running aus („läuft" = `docker info` gelingt in der
#                                       Zeitgrenze SELFTEST_DOCKER_INFO_TIMEOUT; verweigerter Socket = stopped)
#   run_with_timeout <s> <befehl…>      Befehl mit Zeitgrenze (macOS hat kein `timeout`); Exit des Befehls, sonst ≠ 0
#   selftest_image_ref                  Tag factory-selftest:<12 Zeichen SHA-256 über Dockerfile + install-yq.sh>
#   ensure_selftest_image <ref>         baut nur, wenn der Tag fehlt (Build-Kontext: genau diese zwei Dateien)
#   selftest_worktree_files             NUL-getrennte Dateiliste des Arbeitsstands (Grundlage der Kopie)
#   run_in_selftest_container <skript>  führt <skript> (relativ zur Wurzel) im Container auf einer Kopie des Arbeitsstands aus;
#                                       Exit-Code = der des Skripts, Startfehler ≠ 0 mit genanntem Schritt
#   selftest_direct_mode                Exit 0 im Container, in CI oder innerhalb der ausgelieferten Suite (nie verschachteln)
#   run_suite_in_container_or_warn <skript> <bezeichnung>
#                                       Weiche für Gate und pre-push-Hook: Direktmodus → exec; Docker läuft → Container;
#                                       sonst Warnung und Exit 0
#   selftest_skip_warning <suite> <zustand>
#                                       mehrzeilige Warnung für den Rückfall ohne Docker
#
# Defaults, einmal hier aufgelöst (Gate, Hook und preflight.d lesen nur diese Variablen):
#   SELFTEST_DOCKER_INFO_TIMEOUT   ← FACTORY_DOCKER_INFO_TIMEOUT, Default 5 s je `docker info`
#   SELFTEST_DOCKER_START_COMMAND  ← FACTORY_DOCKER_START_COMMAND, Default colima start
#   SELFTEST_DOCKER_START_TIMEOUT  ← FACTORY_DOCKER_START_TIMEOUT, Default 90 s für Start und Warten zusammen
#
# Erwartet ROOT (absolute Wurzel des getesteten Worktrees). Naht für Tests: FACTORY_DOCKER_CMD (Default docker).
# Liest nie vom Terminal: Gate und Hook fragen nichts (AK-C2); das Startangebot steht in preflight.d/10-docker-env.sh.

SELFTEST_DOCKER="${FACTORY_DOCKER_CMD:-docker}"
SELFTEST_DOCKER_INFO_TIMEOUT="${FACTORY_DOCKER_INFO_TIMEOUT:-5}"
SELFTEST_DOCKER_START_COMMAND="${FACTORY_DOCKER_START_COMMAND:-colima start}"
SELFTEST_DOCKER_START_TIMEOUT="${FACTORY_DOCKER_START_TIMEOUT:-90}"

SELFTEST_DOCKERFILE_REL="scripts/project/container/Dockerfile"
SELFTEST_INSTALL_YQ_REL="scripts/install-yq.sh"
# docker run meldet mit 125 einen Fehler des Docker-Clients/-Daemons selbst, nicht des Kommandos im Container.
SELFTEST_DOCKER_RUN_START_FAILURE=125
# Zustand für das Aufräumen bei Strg-C/TERM (_selftest_abort)
SELFTEST_CONTAINER_NAME=""
SELFTEST_CLIENT_PID=""
SELFTEST_TEMP_PATHS=()

_docker() { "$SELFTEST_DOCKER" "$@"; }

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
  if ! command -v "$SELFTEST_DOCKER" > /dev/null 2>&1; then
    echo missing
  # Die Binärdatei direkt, keine Shell-Funktion: das TERM des Wächters trifft so `docker info` selbst, keine Subshell.
  elif run_with_timeout "$SELFTEST_DOCKER_INFO_TIMEOUT" "$SELFTEST_DOCKER" info > /dev/null 2>&1; then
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

# _selftest_mktemp <variable> [-d] – legt eine temporäre Datei (bzw. ein Verzeichnis) an, merkt sie für _selftest_abort
# vor und schreibt den Pfad in <variable>
_selftest_mktemp() {
  local path
  path="$(mktemp ${2:+"$2"})" || return 1
  SELFTEST_TEMP_PATHS+=("$path")
  printf -v "$1" '%s' "$path"
}

ensure_selftest_image() {
  local ref="$1" context rc
  _docker image inspect "$ref" > /dev/null 2>&1 && return 0
  echo "Self-Test-Container: baue Image $ref (einmalig je Image-Definition) …"
  _selftest_mktemp context -d || { _selftest_fail "Image-Bau" "kein temporäres Verzeichnis"; return 1; }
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

_selftest_remove_temp_paths() {
  [ "${#SELFTEST_TEMP_PATHS[@]}" -eq 0 ] || rm -rf "${SELFTEST_TEMP_PATHS[@]}"
  SELFTEST_TEMP_PATHS=()
}

# _selftest_abort <signal> – Strg-C/TERM: Container entfernen, Client beenden, Temp-Dateien löschen, dann am selben
# Signal sterben. Kein `exit 130`: der Aufrufer (pre-push.sh wartet auf das Gate als Vordergrund-Kind) bricht nach der
# bash-Regel „wait and cooperative exit" nur ab, wenn das Kind am Signal gestorben ist – sonst liefe danach noch
# pre-push.d mit der Projekt-Suite in einem zweiten Container.
_selftest_abort() {
  local sig="$1" removed="entfernt"
  [ -z "$SELFTEST_CLIENT_PID" ] || kill "$SELFTEST_CLIENT_PID" 2>/dev/null
  if [ -n "$SELFTEST_CONTAINER_NAME" ]; then
    _docker rm -f "$SELFTEST_CONTAINER_NAME" > /dev/null 2>&1 || removed="NICHT entfernt (docker rm -f fehlgeschlagen)"
  fi
  _selftest_remove_temp_paths
  echo "Self-Test-Container: abgebrochen, Container $SELFTEST_CONTAINER_NAME $removed" >&2
  trap - "$sig"
  kill -s "$sig" "$$"
  exit 130   # nur falls das Signal nicht zustellbar war
}

# _selftest_branch_name – Branch des Arbeitsstands für den Snapshot; „selftest" bei losgelöstem HEAD oder Git-Fehler
_selftest_branch_name() {
  local branch
  branch="$(git -C "$ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null)" || branch=selftest
  [ "$branch" != HEAD ] || branch=selftest
  printf '%s' "$branch"
}

# _selftest_result <rc docker run> <rc kopie> – fasst beide Exit-Codes zusammen; Startfehler und Kopierfehler mit Schritt
_selftest_result() {
  local rc="$1" copy_rc="$2"
  if [ "$rc" -eq "$SELFTEST_DOCKER_RUN_START_FAILURE" ]; then
    _selftest_fail "Container-Start" "docker run endete mit $rc"
    return "$rc"
  fi
  if [ "${copy_rc:-1}" != 0 ]; then
    _selftest_fail "Kopieren des Arbeitsstands" "Dateiliste/tar endete mit ${copy_rc:-unbekannt}"
    [ "$rc" -ne 0 ] || rc=1
  fi
  return "$rc"
}

# _selftest_build_and_run <skript> – Image sicherstellen, Arbeitsstand kopieren, Skript im Container ausführen
_selftest_build_and_run() {
  local script="$1" ref branch copy_rc_file rc copy_rc=""
  ref="$(selftest_image_ref)" || { _selftest_fail "Image-Bau" "Image-Definition nicht lesbar"; return 1; }
  ensure_selftest_image "$ref" || return 1
  branch="$(_selftest_branch_name)"
  _selftest_mktemp copy_rc_file || { _selftest_fail "Kopieren des Arbeitsstands" "keine temporäre Datei"; return 1; }
  echo "Self-Test-Container: $script im Container ($ref, Branch $branch)"
  # Kopie über stdin statt Bind-Mount (AK-A5). Im Hintergrund + wait, damit ein Signal sofort den Trap auslöst; der
  # docker-Client steht als letztes Pipeline-Glied direkt da (keine Funktion), damit das kill ihn selbst trifft.
  { (cd "$ROOT" && selftest_worktree_files | COPYFILE_DISABLE=1 tar -cf - --null --no-xattrs -T -); echo $? > "$copy_rc_file"; } \
    | "$SELFTEST_DOCKER" run -i --rm --init --name "$SELFTEST_CONTAINER_NAME" "$ref" \
        bash -c "$SELFTEST_CONTAINER_SCRIPT" _ "$branch" "$script" &
  SELFTEST_CLIENT_PID=$!
  wait "$SELFTEST_CLIENT_PID"
  rc=$?
  read -r copy_rc < "$copy_rc_file" 2>/dev/null || copy_rc=""
  _selftest_result "$rc" "$copy_rc"
}

run_in_selftest_container() {
  local rc=0
  # Eindeutiger Name: parallele Worktrees stören sich nicht; der Name erlaubt das Aufräumen bei Strg-C.
  SELFTEST_CONTAINER_NAME="factory-selftest-$$-$RANDOM$RANDOM"
  trap '_selftest_abort INT' INT
  trap '_selftest_abort TERM' TERM
  _selftest_build_and_run "$1" || rc=$?
  trap - INT TERM
  SELFTEST_CLIENT_PID=""
  _selftest_remove_temp_paths
  return "$rc"
}

selftest_direct_mode() {
  [ -n "${FACTORY_IN_SELFTEST_CONTAINER:-}${CI:-}${FACTORY_SELF_TEST_RUN:-}" ]
}

run_suite_in_container_or_warn() {
  local script="$1" label="$2" state rc=0
  selftest_direct_mode && exec bash "$ROOT/$script"
  state="$(docker_env_state)"
  if [ "$state" = running ]; then
    run_in_selftest_container "$script" || rc=$?
    return "$rc"
  fi
  selftest_skip_warning "$label" "$state"
  return 0
}

selftest_skip_warning() {
  local suite="$1" state="$2" reason
  case "$state" in
    missing) reason="docker ist nicht installiert" ;;
    *) reason="die Docker-Umgebung läuft nicht (docker info nicht erfolgreich, Zeitgrenze ${SELFTEST_DOCKER_INFO_TIMEOUT} s)" ;;
  esac
  local border="⚠ ══════════════════════════════════════════════════════════════════════"
  _selftest_warn_line "$border"
  _selftest_warn_line "⚠  $suite lokal NICHT getestet: $reason."
  _selftest_warn_line "⚠  CI prüft weiterhin (Jobs factory-self-test, project-self-test)."
  _selftest_warn_line "⚠  Docker starten: ${SELFTEST_DOCKER_START_COMMAND}"
  _selftest_warn_line "⚠  Host-Lauf erzwingen (langsam): FACTORY_FORCE_FULL_SUITE=1 git push"
  _selftest_warn_line "$border"
}

# _selftest_warn_line <text> – eine gelbe Zeile der Rückfall-Warnung
_selftest_warn_line() {
  echo -e "${YELLOW:-}$1${NC:-}"
}
