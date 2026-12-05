#!/usr/bin/env bash
# content-guard.sh – sourcebare Bibliothek: Inhaltsprüfung vor dem Übertragen eines Funds (Factory-ADR-063, Nachtrag
# 2026-12-05 E46).
#
# Stellt bereit:
#   CONTENT_GUARD_CREDENTIAL_RE      Credential-Muster (grep -iE), die EINZIGE Quelle der Heuristik: pre-commit.sh (Check 4)
#                                    präfixiert es mit `^\+.*` für Diff-Zeilen, damit Gate und Seam nicht auseinanderlaufen.
#   content_guard_check <text> <wurzel>
#                                    0 = unbedenklich (keine Ausgabe); 1 = abgelehnt, die Kategorie steht auf stdout:
#                                    `credential`, `email`, `env-wert` oder `pruefung-fehlgeschlagen` (fail-closed).
#
# Env-Werte (AK2.13b, präzisiert 2026-12-05): nur Werte ≥ CONTENT_GUARD_MIN_ENV_VALUE Zeichen von Schlüsseln mit
# Secret-Namen (CONTENT_GUARD_SECRET_KEY_RE); Platzhalter-Dateien (.env.example/.sample/.template/.dist) zählen nicht.
#
# Meldungen nennen nur die Kategorie, nie den Treffer. Werte aus Env-Dateien gelangen nie in die Prozessliste und nie in
# eine Ausgabe: sie werden mit Builtins gelesen und grep per Prozess-Substitution als Musterdatei übergeben.

CONTENT_GUARD_CREDENTIAL_RE="(password|secret|api_key|apikey|private_key)[[:space:]]*=[[:space:]]*['\"][^'\"]{8,}['\"]"
CONTENT_GUARD_EMAIL_RE='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
CONTENT_GUARD_MIN_ENV_VALUE=8
CONTENT_GUARD_SECRET_KEY_RE='(TOKEN|SECRET|PASS|KEY|AUTH|CREDENTIAL|PRIVATE|DSN|_URL$)'

_CG_ENV_ASSIGN_RE='^([A-Za-z_][A-Za-z0-9_]*)[[:space:]]*=(.*)$'

# _cg_grep <text> <grep-optionen…> – grep auf den Text (Here-String, nie Pipe); 0 Treffer, 1 kein Treffer, 2 Fehler
_cg_grep() {
  local text="$1" rc=0
  shift
  grep -q "$@" <<< "$text" || rc=$?
  [ "$rc" -le 1 ] || rc=2
  return "$rc"
}

# _cg_secret_key <schluessel> – 0, wenn der Schlüssel (Großschreibung egal) CONTENT_GUARD_SECRET_KEY_RE trifft. Ohne
# `${var^^}` (bash 3.2) und ohne `nocasematch`, damit die Shell-Optionen des Aufrufers unberührt bleiben.
_cg_secret_key() {
  local upper
  upper="$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')"
  [[ "$upper" =~ $CONTENT_GUARD_SECRET_KEY_RE ]]
}

# _cg_env_line_value <zeile> – nackter Wert einer `KEY=VALUE`-Zeile (auch `export KEY = VALUE`, beliebiger Leerraum nach
# `export`), sofern der Schlüssel (Großschreibung egal) CONTENT_GUARD_SECRET_KEY_RE trifft; sonst nichts. Wert in
# Anführungszeichen: bis zum nächsten gleichen Zeichen (ein escaptes Anführungszeichen kürzt den Wert – bewusst nicht
# ausgewertet); sonst ohne `#…`-Kommentar und ohne Leerraum am Ende. `#` direkt nach `=` gehört zum Wert, erst Leerraum
# davor macht es zum Kommentar (`KEY= # x` ist leer, `KEY=#x` nicht). Der Wert selbst wird nur mit
# Builtins verarbeitet.
_cg_env_line_value() {
  local line="${1%$'\r'}" key value
  line="${line#"${line%%[![:space:]]*}"}"
  [[ "$line" =~ ^export[[:space:]]+(.*)$ ]] && line="${BASH_REMATCH[1]}"
  [[ "$line" =~ $_CG_ENV_ASSIGN_RE ]] || return 0
  key="${BASH_REMATCH[1]}"; value="${BASH_REMATCH[2]}"
  _cg_secret_key "$key" || return 0
  case "$value" in
    [[:space:]]*) value="${value#"${value%%[![:space:]]*}"}"; case "$value" in \#*) value="" ;; esac ;;
  esac
  case "$value" in
    \"*) value="${value#\"}"; value="${value%%\"*}" ;;
    \'*) value="${value#\'}"; value="${value%%\'*}" ;;
    *)   value="${value%%[[:space:]]#*}"; value="${value%"${value##*[![:space:]]}"}" ;;
  esac
  printf '%s' "$value"
}

# _cg_env_files <wurzel> – .env und .env.* (ohne Platzhalter .env.example/.sample/.template/.dist) im
# Wurzelverzeichnis, je Zeile ein Pfad
_cg_env_files() {
  local file
  for file in "$1"/.env "$1"/.env.*; do
    [ -f "$file" ] || continue
    case "${file##*/}" in .env.example|.env.sample|.env.template|.env.dist) continue ;; esac
    printf '%s\n' "$file"
  done
}

# _cg_env_readable <wurzel> – 0, wenn jede vorhandene Env-Datei lesbar ist (eine unlesbare ist keine fehlende: fail-closed)
_cg_env_readable() {
  local file
  while IFS= read -r file; do
    [ -r "$file" ] || return 1
  done < <(_cg_env_files "$1")
}

# _cg_env_values <wurzel> – Werte (≥ CONTENT_GUARD_MIN_ENV_VALUE Zeichen) aus `KEY=VALUE`-Zeilen der Env-Dateien
# (_cg_env_files), je Zeile ein Wert. Nur Builtins.
_cg_env_values() {
  local file line value
  while IFS= read -r file; do
    while IFS= read -r line || [ -n "$line" ]; do
      value="$(_cg_env_line_value "$line")"
      [ "${#value}" -ge "$CONTENT_GUARD_MIN_ENV_VALUE" ] && printf '%s\n' "$value"
    done < "$file"
  done < <(_cg_env_files "$1")
}

# _cg_verdict <grep-status> <kategorie> – Treffer → Kategorie, Fehler der Prüfung → pruefung-fehlgeschlagen
_cg_verdict() {
  if [ "$1" -eq 0 ]; then printf '%s\n' "$2"; else printf '%s\n' pruefung-fehlgeschlagen; fi
}

content_guard_check() {
  local text="$1" root="${2:-.}" rc
  rc=0; _cg_grep "$text" -iE -- "$CONTENT_GUARD_CREDENTIAL_RE" || rc=$?
  [ "$rc" -eq 1 ] || { _cg_verdict "$rc" credential; return 1; }
  rc=0; _cg_grep "$text" -E -- "$CONTENT_GUARD_EMAIL_RE" || rc=$?
  [ "$rc" -eq 1 ] || { _cg_verdict "$rc" email; return 1; }
  _cg_env_readable "$root" || { _cg_verdict 2 env-wert; return 1; }
  # Leere Musterdatei trifft nichts (keine Env-Datei → Teilprüfung entfällt); leere Zeilen schließt _cg_env_values aus.
  rc=0; _cg_grep "$text" -F -f <(_cg_env_values "$root") || rc=$?
  [ "$rc" -eq 1 ] || { _cg_verdict "$rc" env-wert; return 1; }
  return 0
}
