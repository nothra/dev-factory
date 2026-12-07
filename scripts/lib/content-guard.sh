#!/usr/bin/env bash
# content-guard.sh – sourcebare Bibliothek: Inhaltsprüfung vor dem Übertragen eines Funds (Factory-ADR-063, Nachträge
# 2026-12-05 E46 und 2026-12-07 E60–E66).
#
# Stellt bereit:
#   CONTENT_GUARD_CREDENTIAL_RE      Credential-Muster (grep -iE) für Gate UND Seam, die einzige Quelle dieses Teils: quotierte
#                                    Schlüsselwort-Zuweisung plus präzise Formate (Token-Präfixe mit Mindestlänge, Kopfzeile
#                                    eines privaten Schlüssels, Bearer mit Literalwert samt Ziffer; E61). pre-commit.sh (Check 4)
#                                    präfixiert es mit `^\+.*` für Diff-Zeilen (E60, Spalte 1: E66).
#   CONTENT_GUARD_SEAM_CREDENTIAL_RE nur content_guard_check: Schlüsselwort-Zuweisung mit erweiterten Schlüsselwörtern,
#                                    Wert quotiert oder unquotiert (E62). Unscharf – im Gate träfe es Testzeilen, daher
#                                    nur an der Grenze zum öffentlichen Factory-Repo, wo Fund-Texte umformulierbar sind.
#   content_guard_check <text> <wurzel>
#                                    0 = unbedenklich (keine Ausgabe); 1 = abgelehnt, die Kategorie steht auf stdout:
#                                    `credential`, `email`, `env-wert` oder `pruefung-fehlgeschlagen` (fail-closed).
#   content_guard_env_files <wurzel> zählende Env-Dateien, je Zeile ein Pfad (nie Inhalte); leer heißt: der Env-Abgleich
#                                    entfällt – melden muss das der Aufrufer, die Bibliothek schreibt nie auf stderr (E64).
#
# Env-Werte (AK2.13b, präzisiert 2026-12-05): nur Werte ≥ CONTENT_GUARD_MIN_ENV_VALUE Zeichen von Schlüsseln mit
# Secret-Namen (CONTENT_GUARD_SECRET_KEY_RE); Platzhalter-Dateien (.env.example/.sample/.template/.dist) zählen nicht.
# Abgeglichen werden die Env-Dateien der übergebenen Wurzel und – in einem zusätzlichen Worktree – die des Haupt-Worktrees
# (E63), keine Unterverzeichnisse. Ohne Git oder außerhalb eines Worktrees zählt nur die übergebene Wurzel.
#
# Meldungen nennen nur die Kategorie, nie den Treffer. Werte aus Env-Dateien gelangen nie in die Prozessliste und nie in
# eine Ausgabe: sie werden mit Builtins gelesen und grep per Prozess-Substitution als Musterdatei übergeben.

# _cg_digit_run_re <zeichenklasse> <mindestlaenge> – ERE-Alternativen für eine Folge aus <zeichenklasse> mit mindestens
# <mindestlaenge> = n Zeichen, darunter eine Ziffer (ERE kennt kein Lookahead): je Ziffernposition p < n-1 genau
# `K{p}[0-9]K{n-1-p}`, dazu `K{n-1,}[0-9]` für eine Ziffer weiter hinten. Die Zeichenklasse muss die Ziffern enthalten.
_cg_digit_run_re() {
  local class="$1" length="$2" pos alternatives
  alternatives="[0-9]${class}{$((length - 1))}"   # p = 0: ohne Präfix statt `K{0}`
  for ((pos = 1; pos < length - 1; pos++)); do
    alternatives+="|${class}{${pos}}[0-9]${class}{$((length - 1 - pos))}"
  done
  printf '%s' "${alternatives}|${class}{$((length - 1)),}[0-9]"
}

# Präzise Formate (E61), je Format eine Konstante; POSIX-ERE ohne Rückwärtsreferenzen, portabel für GNU- und BSD-grep.
_CG_FMT_GITHUB='gh[pousr]_[A-Za-z0-9]{30,}'
_CG_FMT_GITHUB_PAT='github_pat_[A-Za-z0-9_]{30,}'
_CG_FMT_ANTHROPIC='sk-ant-[A-Za-z0-9_-]{20,}'
# Optionales Segment: OpenAI-Projekt- und Dienstkonto-Schlüssel (`sk-proj-…`, `sk-svcacct-…`).
_CG_FMT_SK='sk-([a-z]+-)?[A-Za-z0-9]{20,}'
_CG_FMT_AWS='AKIA[A-Z0-9]{16}([^A-Za-z0-9]|$)'
_CG_FMT_SLACK='xox[abprs]-[A-Za-z0-9-]{10,}'
# Name ohne `PRIVATE_KEY`: sonst träfe die Zuweisung selbst die quotierte Schlüsselwort-Regel (Check 4 auf diese Zeile).
_CG_FMT_PEM_KEY='[-]{5}BEGIN ([A-Z0-9]+ )*PRIVATE KEY[-]{5}'
# Bearer-Wert: ≥ 20 Zeichen, darunter eine Ziffer – sonst träfen Prosa („Bearer Authentifizierungsschema") und
# Doku-Platzhalter aus Großbuchstaben und Bindestrichen.
_CG_FMT_BEARER="bearer[[:space:]]+($(_cg_digit_run_re '[A-Za-z0-9._~+/=-]' 20))"
# Linke Grenze statt `\b` (verhält sich in GNU- und BSD-grep unterschiedlich); `-` und `_` gelten als Wortzeichen.
_CG_LEFT_EDGE='(^|[^A-Za-z0-9_-])'
_CG_QUOTED_KEYWORD_RE="(password|secret|api_key|apikey|private_key)[[:space:]]*=[[:space:]]*['\"][^'\"]{8,}['\"]"
_CG_SEAM_KEYWORDS='password|passwd|secret|token|auth|api_key|apikey|private_key|access_key|credential'
# Optionales Anführungszeichen hinter dem Schlüssel: JSON- und Python-Schlüssel (`"passwd": …`, `'token': …`).
_CG_SEAM_KEY_QUOTE="['\"]?"
# Quotierter Wert ≥ 8 Zeichen, nicht mit `$` (Verweis) oder `<` (Platzhalter) beginnend – wie der unquotierte Zweig.
_CG_SEAM_QUOTED_VALUE="['\"][^'\"\$<][^'\"]{7,}['\"]"

# Als Ganzes geklammert: Check 4 stellt `^\+.*` voran, das muss für jede Alternative gelten.
CONTENT_GUARD_CREDENTIAL_RE="(${_CG_QUOTED_KEYWORD_RE}|${_CG_LEFT_EDGE}(${_CG_FMT_GITHUB}|${_CG_FMT_GITHUB_PAT}|${_CG_FMT_ANTHROPIC}|${_CG_FMT_SK}|${_CG_FMT_AWS}|${_CG_FMT_SLACK}|${_CG_FMT_PEM_KEY}|${_CG_FMT_BEARER}))"
# Schlüssel = Schlüsselwort allein oder als letztes Segment hinter `_`, `-`, `.`; das Wortende erzwingt das folgende `:`/`=`
# bzw. Leerraum (`author:`, `tokens_used=` treffen nicht). Wert: quotiert oder unquotiert ≥ 8 Zeichen, in beiden Fällen
# nicht mit `$` (Variable) oder `<` (Platzhalter) beginnend. Die linke Grenze steht vor dem GANZEN Schlüssel (Trenner
# `_.-` gehören zur Präfix-Gruppe) und ist nie `{`: `${OTEL_TOKEN:-…}` ist ein Verweis, kein Wert.
CONTENT_GUARD_SEAM_CREDENTIAL_RE="(^|[^A-Za-z0-9_.{-])([A-Za-z0-9_.-]*[_.-])?(${_CG_SEAM_KEYWORDS})${_CG_SEAM_KEY_QUOTE}[[:space:]]*[:=][[:space:]]*(${_CG_SEAM_QUOTED_VALUE}|[^'\"\$<[:space:]][^[:space:]]{7,})"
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

# _cg_env_roots <wurzel> – die Wurzel und, falls verschieden, den Haupt-Worktree (erster Eintrag von
# `git worktree list --porcelain`), beide physisch normalisiert, je Zeile ein Pfad (E63). Scheitert git oder ist die Wurzel
# kein Worktree, nur die Wurzel. GIT_DIR/GIT_WORK_TREE des Aufrufers (z. B. in einem Hook) lenken die Ermittlung nicht um.
_cg_env_roots() {
  local root main list first
  root="$(cd -P "$1" 2>/dev/null && pwd)" || { printf '%s\n' "$1"; return 0; }
  printf '%s\n' "$root"
  list="$(unset GIT_DIR GIT_WORK_TREE; git -C "$root" worktree list --porcelain 2>/dev/null)" || return 0
  first="${list%%$'\n'*}"
  case "$first" in "worktree "*) main="${first#worktree }" ;; *) return 0 ;; esac
  main="$(cd -P "$main" 2>/dev/null && pwd)" || return 0
  [ "$main" = "$root" ] || printf '%s\n' "$main"
}

# _cg_root_env_files <verzeichnis> – .env und .env.* (ohne Platzhalter .env.example/.sample/.template/.dist) direkt im
# Verzeichnis, je Zeile ein Pfad
_cg_root_env_files() {
  local file
  for file in "$1"/.env "$1"/.env.*; do
    [ -f "$file" ] || continue
    case "${file##*/}" in .env.example|.env.sample|.env.template|.env.dist) continue ;; esac
    printf '%s\n' "$file"
  done
}

# content_guard_env_files <wurzel> – zählende Env-Dateien der Wurzel und des Haupt-Worktrees (_cg_env_roots), je Zeile
# ein Pfad; nie Inhalte
content_guard_env_files() {
  local dir
  while IFS= read -r dir; do
    _cg_root_env_files "$dir"
  done < <(_cg_env_roots "$1")
}

# _cg_env_readable <wurzel> – 0, wenn jede vorhandene Env-Datei lesbar ist (eine unlesbare ist keine fehlende: fail-closed)
_cg_env_readable() {
  local file
  while IFS= read -r file; do
    [ -r "$file" ] || return 1
  done < <(content_guard_env_files "$1")
}

# _cg_env_values <wurzel> – Werte (≥ CONTENT_GUARD_MIN_ENV_VALUE Zeichen) aus `KEY=VALUE`-Zeilen der Env-Dateien
# (content_guard_env_files), je Zeile ein Wert. Nur Builtins.
_cg_env_values() {
  local file line value
  while IFS= read -r file; do
    while IFS= read -r line || [ -n "$line" ]; do
      value="$(_cg_env_line_value "$line")"
      [ "${#value}" -ge "$CONTENT_GUARD_MIN_ENV_VALUE" ] && printf '%s\n' "$value"
    done < "$file"
  done < <(content_guard_env_files "$1")
}

# _cg_verdict <grep-status> <kategorie> – Treffer → Kategorie, Fehler der Prüfung → pruefung-fehlgeschlagen
_cg_verdict() {
  if [ "$1" -eq 0 ]; then printf '%s\n' "$2"; else printf '%s\n' pruefung-fehlgeschlagen; fi
}

content_guard_check() {
  local text="$1" root="${2:-.}" rc
  rc=0; _cg_grep "$text" -iE -- "$CONTENT_GUARD_CREDENTIAL_RE" || rc=$?
  [ "$rc" -eq 1 ] || { _cg_verdict "$rc" credential; return 1; }
  rc=0; _cg_grep "$text" -iE -- "$CONTENT_GUARD_SEAM_CREDENTIAL_RE" || rc=$?
  [ "$rc" -eq 1 ] || { _cg_verdict "$rc" credential; return 1; }
  rc=0; _cg_grep "$text" -E -- "$CONTENT_GUARD_EMAIL_RE" || rc=$?
  [ "$rc" -eq 1 ] || { _cg_verdict "$rc" email; return 1; }
  _cg_env_readable "$root" || { _cg_verdict 2 env-wert; return 1; }
  # Leere Musterdatei trifft nichts (keine Env-Datei → Teilprüfung entfällt); leere Zeilen schließt _cg_env_values aus.
  rc=0; _cg_grep "$text" -F -f <(_cg_env_values "$root") || rc=$?
  [ "$rc" -eq 1 ] || { _cg_verdict "$rc" env-wert; return 1; }
  return 0
}
