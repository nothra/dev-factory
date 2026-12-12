#!/usr/bin/env bash
# create-issue.sh – sourcebare Bibliothek: zentraler Seam für die Issue-Anlage (ADR-018).
#
# Diese Datei wird per `source`/`.` eingebunden und stellt ZWEI öffentliche Funktionen bereit:
#
#   create_issue <title> <body> <art-label> [aspekt-csv]
#     → legt ein GitHub-Issue an, setzt Art-Label + optionale Aspekt-Labels
#     → gibt die Issue-Nummer AUSSCHLIESSLICH auf stdout zurück (Exit 0)
#     → alle Warnungen/Diagnostik gehen auf stderr, damit `num=$(create_issue …)`
#       ausschließlich die reine Nummer erhält (stdout-Hygiene, ADR-018 §2)
#     → Exit ≠ 0 nur, wenn gar kein Issue entsteht (fail-closed auf die Anlage)
#
#   create_issue_idempotent <title> <body> <art-label> [aspekt-csv]   (ADR-040, nothra/tch-gastro-services#207)
#     → opt-in-Idempotenz-Variante NUR für die autonomen Pipeline-Aufrufer (`/codify`,
#       `/review`, `/security-review`): findet ein OFFENES Issue mit exakt gleichem Titel →
#       dessen Nummer auf stdout (keine Anlage), sonst DELEGATION an das unveränderte
#       `create_issue`. Gleiche Signatur + gleicher stdout/stderr-Kontrakt. Verhindert
#       Duplikat-Issues, wenn ein gedächtnisloser Retry denselben Fund erneut anlegen würde.
#
#   create_factory_issue <title> <body> <art-label> [aspekt-csv]   (Factory-ADR-063, Nachtrag 2026-12-05 E44–E48)
#     → legt einen Factory-Fund ab: im Eigenbetrieb (kein factory.lock) unverändert über create_issue_idempotent im
#       eigenen Repo; im Konsumenten im Factory-Repo (`upstream.repo`) mit vorangestelltem Herkunftsblock.
#       Vorher Inhaltsprüfung (scripts/lib/content-guard.sh). Exit-Codes: 0 angelegt/vorhanden (Nummer auf stdout)
#       oder Fallback F8 in die Task-Datei (stdout leer); 1 nichts angelegt und nichts gesichert (Konsument: F8b, Fund
#       auf stderr; Eigenbetrieb: Anlage gescheitert wie bei create_issue_idempotent); 3 Inhaltsprüfung lehnt Titel oder
#       Body ab (nichts gesendet, nichts geschrieben). Ein abgelehntes Herkunftsfeld wird `unbekannt` (kein Exit 3).
#     → Token (Factory-ADR-063, Nachtrag 2026-12-08 E67–E69): Ist FACTORY_CREATE_ISSUE_TOKEN gesetzt und nicht leer, laufen
#       im Konsumenten Duplikat-Suche und Anlage im Factory-Repo mit GH_TOKEN=<dieses Token>; alle übrigen gh-Aufrufe und die
#       Aufrufer-Shell behalten ihr GH_TOKEN. Scheitert die Anlage damit, folgt kein Rückfall auf den Login, sondern F8/F8b.
#       Der Eigenbetrieb liest die Variable nie. Einrichtung: docs/factory/OPERATING.md §0.6.
#
# Label-Degradation (fail-open aufs Label, ADR-018 §3) – das verpflichtende Art-Label
# wird nie durch ein fehlendes Aspekt-Label mitgerissen:
#
#   create mit  Art + allen Aspekt-Labels
#     └─ scheitert? → create nur mit Art-Label     (Warnung nennt die weggefallenen Aspekte)
#          └─ scheitert? → create ohne Label        (Warnung; die Anlage darf nicht scheitern)
#
# Robustheit gegen die Aufrufer-Shell-Optionen: Der Seam wird in Skripte mit
# `set -euo pipefail` gesourct. `set -u` (nounset) gilt auch innerhalb von `$(create_issue …)`,
# darum werden ALLE Array-Expansionen mit dem `+`-Guard abgesichert. `set -e` (errexit) wird
# innerhalb der Stufen bewusst über `if num=$(…)` neutralisiert, damit die Degradation auch
# bei einem bloßen (nicht via `$(…)` gefangenen) Aufruf durchläuft.
#
# Annahme (bewusst): `gh issue create` ist bzgl. der Anlage atomar – es löst Label-Namen VOR
# dem Anlegen zu IDs auf und scheitert bei fehlendem Label, BEVOR ein Issue entsteht. Nur
# unter dieser Annahme ist der Retry der nächsten Stufe kein Duplikat-Risiko.
#
# Repo-Bezug (ADR-018 §4): der Seam leitet den Slug NICHT selbst ab. Er nutzt
# `--repo "$FACTORY_REPO"` (sonst den vom Aufrufer gesetzten `$REPO`); ist beides leer,
# überlässt er `gh` die Auto-Erkennung aus dem Arbeitsverzeichnis.
#
# Die kanonische Label-Liste (genau ein Art-Label + null..n Aspekt-Labels) lebt allein in
# `docs/factory/guidelines/git-workflow.md` → „GitHub-Labels". Der Seam validiert bewusst
# nicht dagegen (keine Duplikation, kein Drift).

# _cri_is_reserved_label <label> – 0, wenn das Label dem Maschinen-Kontroll-Plane vorbehalten
# ist (`factory::`-Präfix, git-workflow.md → „factory::-Labels"). Eine Definition für Art- UND
# Aspekt-Guard, damit der reservierte Präfix sich nicht an zwei Stellen auseinanderentwickelt.
_cri_is_reserved_label() {
  case "$1" in
    factory::*) return 0 ;;
    *)          return 1 ;;
  esac
}

# _cri_try_create <gh-issue-create-args…> – versucht EINE Anlage. Druckt bei Erfolg die reine
# Issue-Nummer auf stdout und gibt 0 zurück; sonst 1 (keine Ausgabe). Bewusst robust gegen
# set -e/pipefail des Aufrufers (`|| …` statt Verlass auf errexit).
_cri_try_create() {
  local url num
  url=$(gh issue create "$@" 2>/dev/null) || url=""
  num=$(printf '%s' "$url" | grep -oE '[0-9]+$' | tail -n1) || num=""
  [ -n "$num" ] || return 1
  printf '%s\n' "$num"
}

# create_issue <title> <body> <art-label> [aspekt-csv]
create_issue() {
  local title="$1" body="$2" art_label="${3:-}" aspect_csv="${4:-}"

  command -v gh >/dev/null 2>&1 || {
    echo "create_issue: 'gh' nicht gefunden – Issue-Anlage nicht möglich." >&2
    return 1
  }
  # Sicherheits-Guard (defense-in-depth, Security-Review nothra/tch-gastro-services#82 H-1): der 'factory::'-Präfix ist
  # der Maschinen-Kontroll-Plane vorbehalten (Auto-Pipeline-Trigger/Status, git-workflow.md →
  # „factory::-Labels") und wird ausschließlich von der Pipeline via 'gh issue edit' gesetzt –
  # NIE über den allgemeinen Anlage-Seam. Käme ein solches Label hier durch (etwa aus einem
  # Skill, das es fälschlich aus untrusted Inhalt ableitet), könnte 'factory::run' einen
  # ungewollten Pipeline-Lauf auslösen → hart abweisen. Das ist eine schmale Denylist EINES
  # reservierten Präfix, NICHT die vom ADR-018 §3 abgelehnte Taxonomie-Allowlist.
  if _cri_is_reserved_label "$art_label"; then
    echo "create_issue: reserviertes Art-Label '$art_label' (factory::-Präfix) verworfen – diese Labels setzt nur die Pipeline." >&2
    art_label=""
  fi

  [ -n "$art_label" ] || \
    echo "create_issue: kein Art-Label übergeben – Issue entsteht ohne Art-Label (Konvention: genau ein Art-Label)." >&2

  # Repo-Slug aus der Umgebung (nicht selbst ableiten, ADR-018 §4).
  local repo="${FACTORY_REPO:-${REPO:-}}"
  local -a repo_args=()
  [ -n "$repo" ] && repo_args=(--repo "$repo")

  # Aspekt-CSV portabel in einzelne Labels zerlegen (leere Felder überspringen) –
  # ohne IFS-Spielereien, damit der Aufrufer-Kontext unberührt bleibt.
  local -a aspects=()
  local remaining="$aspect_csv" token
  while [ -n "$remaining" ]; do
    token="${remaining%%,*}"
    if [ -n "$token" ]; then
      # Reservierter Maschinen-Präfix (siehe Guard oben) – auch als Aspekt verwerfen.
      if _cri_is_reserved_label "$token"; then
        echo "create_issue: reserviertes Aspekt-Label '$token' (factory::-Präfix) verworfen – diese Labels setzt nur die Pipeline." >&2
      else
        aspects+=("$token")
      fi
    fi
    [ "$token" = "$remaining" ] && break
    remaining="${remaining#*,}"
  done

  # Label-Arg-Sätze gestuft aufbauen: voll (Art + Aspekte) und nur-Art.
  local -a labels_full=() labels_art=()
  local label
  if [ -n "$art_label" ]; then
    labels_full+=(--label "$art_label")
    labels_art+=(--label "$art_label")
  fi
  for label in ${aspects[@]+"${aspects[@]}"}; do
    labels_full+=(--label "$label")
  done

  # Gemeinsame Argumente; repo_args set-u-sicher expandieren (leer im gh-Auto-Pfad).
  local -a common_args=(${repo_args[@]+"${repo_args[@]}"} --title "$title" --body "$body")

  local num

  # Stufe 1: Art + alle Aspekt-Labels (nur, wenn überhaupt Labels vorhanden sind).
  if [ "${#labels_full[@]}" -gt 0 ]; then
    if num=$(_cri_try_create "${common_args[@]}" "${labels_full[@]}"); then
      printf '%s\n' "$num"; return 0
    fi
  fi

  # Stufe 2: nur Art-Label (Aspekte fallen weg) – nur sinnvoll, wenn es Aspekte UND ein
  # Art-Label gab (sonst identisch zu Stufe 1 bzw. Stufe 3). `gh` verrät nicht, welches Label
  # es ablehnte, daher neutrale Formulierung.
  if [ "${#aspects[@]}" -gt 0 ] && [ "${#labels_art[@]}" -gt 0 ]; then
    echo "create_issue: mind. ein Label wurde abgelehnt (im Repo nicht vorhanden?) – versuche nur mit Art-Label '${art_label}' (Aspekte '${aspects[*]}' fallen weg)." >&2
    if num=$(_cri_try_create "${common_args[@]}" "${labels_art[@]}"); then
      printf '%s\n' "$num"; return 0
    fi
  fi

  # Stufe 3: ohne jedes Label – die Anlage darf nicht an Label-Kosmetik scheitern.
  if [ "${#labels_full[@]}" -gt 0 ]; then
    echo "create_issue: Label(s) abgelehnt – lege Issue ohne Label an; bitte manuell klassifizieren." >&2
  fi
  if num=$(_cri_try_create "${common_args[@]}"); then
    printf '%s\n' "$num"; return 0
  fi

  echo "create_issue: Issue-Anlage fehlgeschlagen (keine Issue-Nummer erhalten)." >&2
  return 1
}

# _cri_find_open_issue_by_title <title> – sucht ein OFFENES Issue mit EXAKT gleichem Titel.
# Kontrakt über den Exit-Code (der Aufrufer unterscheidet Treffer / kein Treffer / fail-open):
#   0 → Treffer: die (bei mehreren exakten Treffern niedrigste/älteste) Nummer auf stdout
#   1 → kein Treffer (Lookup lief, nichts passte exakt)
#   2 → Lookup nicht durchführbar (kein gh / gh-Fehler) → Aufrufer geht fail-open
#
# Die `--search "in:title …"`-Abfrage ist eine Volltext-/Teilstring-Suche und verengt nur die
# Kandidatenmenge (ADR-040 §3); der EXAKTE Abgleich erfolgt clientseitig in der Shell. Genutzt
# wird die in `gh` eingebettete JSON-Projektion (`-q '.[] | .number, .title'`, je Kandidat
# Nummer- und Titel-Zeile) – keine externe `jq`-Abhängigkeit.
_cri_find_open_issue_by_title() {
  local title="$1"
  command -v gh >/dev/null 2>&1 || return 2

  local repo="${FACTORY_REPO:-${REPO:-}}"
  local -a repo_args=()
  [ -n "$repo" ] && repo_args=(--repo "$repo")

  # --limit 100: die `in:title`-Suche verengt bereits stark; sollten >100 offene Issues denselben
  # Titel-Teilstring tragen, ist ein übersehener älterer Treffer unkritisch (fail-open-Richtung:
  # höchstens ein Duplikat, nie ein verlorener Fund) – der frisch angelegte Retry-Kandidat ist
  # ohnehin der neueste und damit stets in der Menge.
  local raw
  raw=$(gh issue list ${repo_args[@]+"${repo_args[@]}"} \
          --state open --search "in:title $title" --limit 100 \
          --json number,title -q '.[] | .number, .title' 2>/dev/null) || return 2

  # Kandidaten paarweise lesen (Nummer-Zeile, dann Titel-Zeile) und clientseitig EXAKT
  # vergleichen. Issue-Titel sind einzeilig, daher ist das Zeilenpaar eindeutig.
  local best="" num="" cand_title expect_num=1 line
  while IFS= read -r line; do
    if [ -n "$expect_num" ]; then
      num="$line"; expect_num=""
      continue
    fi
    cand_title="$line"; expect_num=1
    [ "$cand_title" = "$title" ] || continue
    case "$num" in
      ''|*[!0-9]*) : ;;                          # keine reine Nummer → überspringen
      *) if [ -z "$best" ] || [ "$num" -lt "$best" ]; then best="$num"; fi ;;
    esac
  done <<<"$raw"

  [ -n "$best" ] || return 1
  printf '%s\n' "$best"
}

# create_issue_idempotent <title> <body> <art-label> [aspekt-csv]
# Idempotente Variante des Seams (ADR-040) – nur für die autonomen Pipeline-Aufrufer
# (`/codify`, `/review`, `/security-review`), damit ein Retry ohne Gedächtnis denselben
# Out-of-Scope-Fund nicht doppelt als Issue anlegt. Findet ein OFFENES Issue mit exakt gleichem
# Titel → dessen Nummer auf stdout (Exit 0, keine Anlage); sonst DELEGIERT sie unverändert an
# `create_issue`. Der stdout/stderr-Kontrakt (nur die Nummer auf stdout) bleibt unverändert.
create_issue_idempotent() {
  local title="$1" body="$2" art_label="${3:-}" aspect_csv="${4:-}"

  local existing rc=0
  existing=$(_cri_find_open_issue_by_title "$title") || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "create_issue_idempotent: offenes Issue #$existing mit exakt gleichem Titel gefunden – lege kein Duplikat an." >&2
    printf '%s\n' "$existing"
    return 0
  fi
  if [ "$rc" -eq 2 ]; then
    # fail-open (ADR-040 §4, konsistent mit der Label-Degradation): ein seltenes Duplikat
    # ist akzeptabler als ein verlorener Fund. Die Anlage selbst bleibt fail-closed.
    echo "create_issue_idempotent: Duplikat-Prüfung nicht durchführbar (gh-Lookup fehlgeschlagen) – lege regulär an (fail-open)." >&2
  fi

  create_issue "$title" "$body" "$art_label" "$aspect_csv"
}

# ─── create_factory_issue (Factory-ADR-063, Nachtrag 2026-12-05 E42–E48) ──────────────────────────────────────────────
_CRI_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_CRI_F8_SECTION='## Factory-Funde (nicht übertragen)'
_CRI_UNKNOWN='unbekannt'

# _cri_repo_root – Projektwurzel: FACTORY_DIR, sonst die Git-Wurzel, sonst das Arbeitsverzeichnis
_cri_repo_root() {
  [ -n "${FACTORY_DIR:-}" ] && { printf '%s' "$FACTORY_DIR"; return 0; }
  git rev-parse --show-toplevel 2>/dev/null || pwd
}

# _cri_upstream_repo <wurzel> – Ziel-Repo aus upstream.repo (Slug-geprüft, fl_upstream_repo); Rückgabe 1 ohne gültigen Slug.
# In einer Subshell, damit factory-lock.sh/gate-config.sh den Namensraum des Aufrufers nicht berühren.
_cri_upstream_repo() {
  ( FACTORY_DIR="$1"
    # shellcheck source=factory-lock.sh
    source "$_CRI_LIB_DIR/factory-lock.sh" >/dev/null 2>&1 || exit 1
    fl_upstream_repo 2>/dev/null )
}

# _cri_project_slug <wurzel> – REPO, sonst `<owner>/<repo>` aus dem GitHub-Remote origin (HTTPS/SSH), sonst unbekannt
_cri_project_slug() {
  local url re='github\.com[:/]([A-Za-z0-9._-]+/[A-Za-z0-9._-]+)$'
  if [[ "${REPO:-}" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]]; then printf '%s' "$REPO"; return 0; fi
  url="$(git -C "$1" remote get-url origin 2>/dev/null)" || url=""
  url="${url%.git}"
  if [[ "$url" =~ $re ]]; then printf '%s' "${BASH_REMATCH[1]}"; else printf '%s' "$_CRI_UNKNOWN"; fi
}

# _cri_task_id <wurzel> – FACTORY_TASK_ID, sonst die Zahl aus dem Branch <typ>/<id>-…, sonst unbekannt
_cri_task_id() {
  local branch
  if [[ "${FACTORY_TASK_ID:-}" =~ ^[0-9]+$ ]]; then printf '%s' "$FACTORY_TASK_ID"; return 0; fi
  branch="$(git -C "$1" rev-parse --abbrev-ref HEAD 2>/dev/null)" || branch=""
  if [[ "$branch" =~ ^[a-z]+/([0-9]+)- ]]; then printf '%s' "${BASH_REMATCH[1]}"; else printf '%s' "$_CRI_UNKNOWN"; fi
}

# _cri_pr_url <wurzel> – URL des PRs zum aktuellen Branch (gh pr view), sonst unbekannt
_cri_pr_url() {
  local url=""
  if command -v gh >/dev/null 2>&1; then
    url="$(cd "$1" && gh pr view --json url -q .url 2>/dev/null)" || url=""
  fi
  if [[ "$url" =~ ^https://[^[:space:]]+$ ]]; then printf '%s' "$url"; else printf '%s' "$_CRI_UNKNOWN"; fi
}

# _cri_labels_text <art> <aspekt-csv> – Labels für den F8-Eintrag (Komma-getrennt, ohne leere Felder)
_cri_labels_text() {
  local text="$1"
  [ -n "$2" ] && text="${text:+$text,}$2"
  printf '%s' "${text:-keine}"
}

# _cri_print_fund <titel> <labels> <ziel> <body> – Fund vollständig (für F8b auf stderr umgeleitet)
_cri_print_fund() {
  printf 'Titel: %s\nLabels: %s\nZiel-Repo: %s\n\n%s\n' "$1" "$2" "$3" "$4"
}

# _cri_f8_heading <titel> – Überschrift eines F8-Eintrags; zugleich der Duplikat-Schlüssel (eine Definition für beide)
_cri_f8_heading() { printf '### %s' "$1"; }

# _cri_append_f8 <datei> <titel> <labels> <ziel> <body> – Eintrag im Abschnitt „Factory-Funde (nicht übertragen)" anhängen
# (Abschnitt bei Bedarf anlegen). Body als eingerückter Codeblock mit `> `-Präfix je Zeile: Fund-Inhalt erzeugt so weder
# Markdown-Gerüst noch eine Zeile, die das Checkbox-Muster `^[[:space:]]*[-*] \[ \]` trifft (E48, FS91.2: nur printf '%s').
_cri_append_f8() {
  local file="$1" title="$2" labels="$3" target="$4" body="$5" line
  {
    grep -qxF -- "$_CRI_F8_SECTION" "$file" || printf '\n%s\n' "$_CRI_F8_SECTION"
    printf '\n%s\n\n' "$(_cri_f8_heading "$title")"
    printf 'Datum: %s · Labels: %s · Ziel-Repo: %s\n\n' "$(date +%Y-%m-%d)" "$labels" "$target"
    while IFS= read -r line || [ -n "$line" ]; do
      printf '    > %s\n' "$line"
    done <<< "$body"
  } >> "$file"
}

# _cri_fallback_f8 <wurzel> <task-id> <titel> <labels> <ziel> <body> – F8: Fund in die Task-Datei (Exit 0); F8b: Task-Datei
# fehlt, ist mehrdeutig oder nicht schreibbar → Fund vollständig auf stderr, Exit 1.
_cri_fallback_f8() {
  local root="$1" task_id="$2" title="$3" labels="$4" target="$5" body="$6" rel
  local -a files=()
  if [[ "$task_id" =~ ^[0-9]+$ ]]; then
    # nullglob nur für diesen Glob; Zustand der Aufrufer-Shell erhalten (gesourcte Lib). `shopt -q` statt `shopt -p`:
    # dessen Status 1 bei ausgeschalteter Option beendete eine Aufrufer-Shell mit `set -e`.
    if shopt -q nullglob; then
      files=("$root"/tasks/task-"$task_id"-*.md)
    else
      shopt -s nullglob; files=("$root"/tasks/task-"$task_id"-*.md); shopt -u nullglob
    fi
  fi
  if [ "${#files[@]}" -eq 1 ] && [ -w "${files[0]}" ]; then
    rel="tasks/${files[0]##*/}"
    if grep -qxF -- "$(_cri_f8_heading "$title")" "${files[0]}"; then
      echo "create_factory_issue: Fund nicht übertragen; steht bereits in $rel – kein zweiter Eintrag." >&2
      return 0
    fi
    if _cri_append_f8 "${files[0]}" "$title" "$labels" "$target" "$body" 2>/dev/null; then
      echo "create_factory_issue: Fund nicht übertragen – gesichert in $rel, Abschnitt '${_CRI_F8_SECTION#\#\# }' (F8)." >&2
      return 0
    fi
  fi
  {
    echo "create_factory_issue: Fund weder übertragen noch in einer Task-Datei gesichert (F8b) – vollständig:"
    _cri_print_fund "$title" "$labels" "$target" "$body"
  } >&2
  return 1
}

# _cri_load_guard – Inhaltsprüfung (scripts/lib/content-guard.sh) laden; jede prüfende Funktion lädt selbst (keine
# versteckte Aufruf-Reihenfolge). Rückgabe 1, wenn die Lib nicht ladbar ist.
_cri_load_guard() {
  # shellcheck source=content-guard.sh
  source "$_CRI_LIB_DIR/content-guard.sh" 2>/dev/null
}

# _cri_content_ok <text> <wurzel> – Inhaltsprüfung (E46/E47); Ablehnung oder nicht ladbare Prüfung → Meldung, Rückgabe 1.
# Läuft einmal je create_factory_issue: fehlt jede Env-Datei, steht hier genau ein Hinweis (E64), nicht je Prüfaufruf.
_cri_content_ok() {
  local category
  if ! _cri_load_guard; then
    echo "create_factory_issue: Inhaltsprüfung nicht ladbar (scripts/lib/content-guard.sh) – nichts gesendet, nichts gespeichert." >&2
    return 1
  fi
  if [ -z "$(content_guard_env_files "$2")" ]; then
    echo "create_factory_issue: Env-Abgleich entfällt: keine Env-Datei im Worktree oder Haupt-Worktree (.env, .env.*)." >&2
  fi
  if ! category="$(content_guard_check "$1" "$2")"; then
    echo "create_factory_issue: Inhaltsprüfung lehnt ab (Kategorie: $category) – nichts gesendet, nichts gespeichert." >&2
    return 1
  fi
}

# _cri_guarded_field <name> <wert> <wurzel> – Herkunftsfeld, das die Inhaltsprüfung besteht; sonst `unbekannt` mit Warnung
# (E45 fail-open: der Skill kann ein Herkunftsfeld nicht umformulieren, der Fund soll trotzdem übertragen werden)
_cri_guarded_field() {
  local category=pruefung-fehlgeschlagen
  if _cri_load_guard && category="$(content_guard_check "$2" "$3")"; then printf '%s' "$2"; return 0; fi
  echo "create_factory_issue: Herkunftsfeld '$1' von der Inhaltsprüfung abgelehnt (Kategorie: $category) – steht als '$_CRI_UNKNOWN' im Herkunftsblock." >&2
  printf '%s' "$_CRI_UNKNOWN"
}

# _cri_herkunft <wurzel> <task-id> – Herkunftsblock `Herkunft: <slug> · Task <id> · <pr-url>` (E45), jedes Feld geprüft
_cri_herkunft() {
  local root="$1" slug task pr
  slug="$(_cri_guarded_field Projekt "$(_cri_project_slug "$root")" "$root")"
  task="$(_cri_guarded_field Task "$2" "$root")"
  pr="$(_cri_guarded_field PR "$(_cri_pr_url "$root")" "$root")"
  printf 'Herkunft: %s · Task %s · %s' "$slug" "$task" "$pr"
}

# _cri_use_issue_token – setzt GH_TOKEN auf FACTORY_CREATE_ISSUE_TOKEN, wenn dieses nicht leer ist (E67). Nur in einer
# Subshell aufrufen: der Override gilt dann allein für die gh-Aufrufe gegen das Factory-Repo. Rückgabe immer 0 (set -e).
_cri_use_issue_token() {
  [ -n "${FACTORY_CREATE_ISSUE_TOKEN:-}" ] || return 0
  export GH_TOKEN="$FACTORY_CREATE_ISSUE_TOKEN"
}

# _cri_warn_upstream_failed <upstream> – Meldung für die gescheiterte Anlage im Factory-Repo. Mit Token (E69) nennt sie die
# Variable und den fehlenden Rückfall auf den Login, nie den Wert; ohne Token bleibt der Wortlaut wie vor #103.
_cri_warn_upstream_failed() {
  if [ -n "${FACTORY_CREATE_ISSUE_TOKEN:-}" ]; then
    echo "create_factory_issue: Anlage im Factory-Repo $1 mit FACTORY_CREATE_ISSUE_TOKEN gescheitert (Token abgelaufen, widerrufen oder Rechte zu knapp?) – kein Rückfall auf den Login, Fallback F8." >&2
  else
    echo "create_factory_issue: Anlage im Factory-Repo $1 gescheitert (gh fehlt, Repo nicht erreichbar oder keine Berechtigung) – Fallback F8." >&2
  fi
}

# _cri_create_upstream <wurzel> <titel> <body> <art-label> <aspekt-csv> – Konsument: Herkunftsblock voran, Anlage im
# Factory-Repo (upstream.repo); ungültiges Ziel oder gescheiterte Anlage → F8 (FS91.1: nie ein unbeabsichtigtes Repo)
_cri_create_upstream() {
  local root="$1" title="$2" body="$3" art_label="$4" aspect_csv="$5" task_id full_body labels upstream num
  task_id="$(_cri_task_id "$root")"
  full_body="$(_cri_herkunft "$root" "$task_id")"$'\n\n---\n\n'"$body"
  labels="$(_cri_labels_text "$art_label" "$aspect_csv")"
  if ! upstream="$(_cri_upstream_repo "$root")"; then
    echo "create_factory_issue: Ziel-Repo nicht ermittelbar (upstream.repo fehlt, ist kein <owner>/<repo>-Slug oder yq fehlt) – keine Anlage, Fallback F8." >&2
    _cri_fallback_f8 "$root" "$task_id" "$title" "$labels" "$_CRI_UNKNOWN" "$full_body"
    return
  fi
  # E67: Token-Override nur in dieser Befehlssubstitution – die Aufrufer-Shell und `gh pr view` (Herkunft) sehen ihn nie
  if num="$(_cri_use_issue_token
            FACTORY_REPO="$upstream" create_issue_idempotent "$title" "$full_body" "$art_label" "$aspect_csv")"; then
    printf '%s\n' "$num"
    return 0
  fi
  _cri_warn_upstream_failed "$upstream"
  _cri_fallback_f8 "$root" "$task_id" "$title" "$labels" "$upstream" "$full_body"
}

# create_factory_issue <title> <body> <art-label> [aspekt-csv] – prüfen → Eigenbetrieb → Konsument
create_factory_issue() {
  local title="$1" body="$2" art_label="${3:-}" aspect_csv="${4:-}" root
  root="$(_cri_repo_root)"
  # Titel einzeilig: er wird Überschrift des F8-Eintrags und Duplikat-Schlüssel
  title="${title//$'\n'/ }"; title="${title//$'\r'/ }"

  # Inhaltsprüfung vor jedem Netz- und Dateizugriff (E47: Ablehnung schlägt F8)
  _cri_content_ok "$title"$'\n'"$body" "$root" || return 3
  # Eigenbetrieb (E42: kein factory.lock) → unveränderter Weg im eigenen Repo
  if [ ! -f "$root/factory.lock" ]; then
    create_issue_idempotent "$title" "$body" "$art_label" "$aspect_csv"
    return
  fi
  _cri_create_upstream "$root" "$title" "$body" "$art_label" "$aspect_csv"
}
