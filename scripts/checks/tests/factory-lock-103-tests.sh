#!/usr/bin/env bash
# factory-lock-103-tests.sh – Testgruppe Factory-Issue #103: eigenes Token FACTORY_CREATE_ISSUE_TOKEN für die Aufrufe von
# create_factory_issue gegen das Factory-Repo (Factory-ADR-063, Nachtrag 2026-12-08 E67–E72) – Override nur um Duplikat-Suche
# und Anlage, kein Rückfall auf den Login, Wert tritt nie aus, Eigenbetrieb ignoriert das Token; Doku in OPERATING.md §0.6.
# Der Strukturtest für factory-poll.yml (AK103.6) steht in run-tests.sh neben poll_yaml_block.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-103-tests.sh
# Offline: `gh` ist ein Stub auf PATH, der je Aufruf Unterbefehl, `--repo` und den gesehenen GH_TOKEN protokolliert. Der
# Token-Wert entsteht zur Laufzeit (E72).

set -uo pipefail

TESTS_DIR_103="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_103 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_103/lib/$lib_103.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_103.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_103="$(cd "$TESTS_DIR_103/../../.." && pwd)"
LIB_103="$FACTORY_ROOT_103/scripts/lib/create-issue.sh"

echo ""
echo "Factory-Issue #103: eigenes Token FACTORY_CREATE_ISSUE_TOKEN für create_factory_issue:"

# Die Ziel-Ermittlung im Konsumenten liest upstream.repo über yq (fl_upstream_repo); ohne yq entfällt die Gruppe.
if [ "$HAS_YQ" -ne 1 ]; then
  skip_yq "#103: create_factory_issue mit FACTORY_CREATE_ISSUE_TOKEN"
  test_group_finish; exit $?
fi

TMP_103="$(mktemp -d)"
trap 'chmod -R u+w "$TMP_103" 2>/dev/null; rm -rf "$TMP_103"' EXIT
BIN_103="$TMP_103/bin"; mkdir -p "$BIN_103"

# Token-Werte zur Laufzeit: erkennbar unecht, als Literal träfen sie keine Prüfung, sind aber eindeutig suchbar (FS103.2)
TOKEN_103="fci-$$-"; TOKEN_103+="probe-$(date +%s)"
LOGIN_103="login-$$-"; LOGIN_103+="ursprung"

# gh-Stub: je Aufruf eine Zeile nach GH_LOG mit `tok=<GH_TOKEN>` bzw. `tok=<ungesetzt>` (Body nach GH_BODY).
# FAKE_REJECT_TOKEN=<wert>: jede Anlage und Suche mit genau diesem GH_TOKEN scheitert (abgelaufenes Token); mit jedem
# anderen Token gelänge sie – ein Rückfall auf den Login würde also sichtbar (FS103.1). FAKE_FAIL_ALL=1: jede Anlage scheitert.
# FAKE_OPEN liefert offene Kandidaten für die Duplikat-Suche (Nummer-Zeile, Titel-Zeile).
cat > "$BIN_103/gh" <<'GHEOF'
#!/bin/sh
if [ -n "${GH_TOKEN+x}" ]; then tok="tok=$GH_TOKEN"; else tok="tok=<ungesetzt>"; fi
rejected=""
[ -n "${FAKE_REJECT_TOKEN:-}" ] && [ "${GH_TOKEN:-}" = "$FAKE_REJECT_TOKEN" ] && rejected=1
case "$1 $2" in
  "pr view")
    echo "prview $tok" >> "$GH_LOG"
    printf '%s\n' "https://github.com/acme/app/pull/5"; exit 0 ;;
  "issue list")
    line="list"; shift 2
    while [ $# -gt 0 ]; do [ "$1" = "--repo" ] && line="$line repo=$2"; shift; done
    echo "$line $tok" >> "$GH_LOG"
    [ -n "$rejected" ] && exit 1
    printf '%s' "${FAKE_OPEN:-}"; exit 0 ;;
  "issue create")
    line="create"; shift 2
    while [ $# -gt 0 ]; do
      case "$1" in
        --body)  printf '%s' "$2" > "$GH_BODY"; shift 2 ;;
        --repo)  line="$line repo=$2"; shift 2 ;;
        --label) line="$line label=$2"; shift 2 ;;
        *) shift ;;
      esac
    done
    if [ -n "$rejected" ] || [ -n "${FAKE_FAIL_ALL:-}" ]; then echo "$line $tok FAIL" >> "$GH_LOG"; exit 1; fi
    echo "$line $tok" >> "$GH_LOG"
    echo "https://github.com/x/y/issues/321"; exit 0 ;;
esac
echo "other $tok" >> "$GH_LOG"
exit 0
GHEOF
chmod +x "$BIN_103/gh"

TASK_HEAD_103='# Task 77: probe

## Status
- [x] In Bearbeitung
'

# mk_repo_103 <name> <konsument: 1|0> – Wegwerf-Repo auf feature/77-probe mit Task-Datei, upstream.repo und Remote origin;
# konsument=1 legt factory.lock an (E42). Setzt R103.
N_103=0
mk_repo_103() {
  N_103=$((N_103 + 1)); R103="$TMP_103/r$N_103-$1"
  mkdir -p "$R103/tasks"
  git -C "$R103" init -q -b main 2>/dev/null || { git -C "$R103" init -q && git -C "$R103" checkout -q -b main; }
  git -C "$R103" config user.email t@example.invalid; git -C "$R103" config user.name t
  git -C "$R103" remote add origin git@github.com:acme/app.git
  printf 'upstream:\n  repo: nothra/dev-factory\n' > "$R103/factory.defaults.yml"
  [ "$2" = 1 ] && printf '{"schema":1}\n' > "$R103/factory.lock"
  printf '%s' "$TASK_HEAD_103" > "$R103/tasks/task-77-probe.md"
  git -C "$R103" add -A && git -C "$R103" commit -q -m init
  git -C "$R103" checkout -q -b feature/77-probe
}

# cfi_103 <repo> [NAME=wert … --] <args…> – create_factory_issue mit gh-Stub in einer Umgebung ohne GH_TOKEN, GITHUB_TOKEN
# und FACTORY_CREATE_ISSUE_TOKEN der umgebenden Shell; Zuweisungen vor `--` gelten nur für diesen Aufruf. Die Aufrufer-Shell
# gibt nach der Rückkehr ihren GH_TOKEN-Zustand nach POST_103 aus (AK103.2). Setzt out_103, rc_103, ERR_103, LOG_103, BODY_103.
cfi_103() {
  local repo="$1" n=0; shift
  local -a extra=()
  while [ "$n" -lt $# ] && [[ "${@:n+1:1}" =~ ^[A-Z_][A-Z0-9_]*= ]]; do n=$((n + 1)); done
  if [ "$n" -lt $# ] && [ "${@:n+1:1}" = -- ]; then extra=("${@:1:n}"); shift $((n + 1)); fi
  LOG_103="$repo.gh.log"; BODY_103="$repo.gh.body"; ERR_103="$repo.err"; POST_103="$repo.post"
  : > "$LOG_103"; rm -f "$BODY_103" "$POST_103"
  out_103="$(cd "$repo" && env -u REPO -u FACTORY_REPO -u FACTORY_DIR -u FACTORY_TASK_ID -u GITHUB_REPOSITORY \
      -u GH_TOKEN -u GITHUB_TOKEN -u FACTORY_CREATE_ISSUE_TOKEN \
      PATH="$BIN_103:$PATH" GH_LOG="$LOG_103" GH_BODY="$BODY_103" POST="$POST_103" ${extra[@]+"${extra[@]}"} \
      bash -c 'source "$0"; create_factory_issue "$@"; rc=$?
        if [ -n "${GH_TOKEN+x}" ]; then printf "gesetzt:%s" "$GH_TOKEN" > "$POST"; else printf "ungesetzt" > "$POST"; fi
        exit "$rc"' "$LIB_103" "$@" 2>"$ERR_103")"; rc_103=$?
}
log_has_103() { grep -qF -- "$1" "$LOG_103"; }
# log_tokens_103 <präfix> – die gesehenen Token aller Log-Zeilen mit diesem Präfix, je Zeile eines, ohne Dubletten
log_tokens_103() { grep -E "^$1( |$)" "$LOG_103" | grep -oE 'tok=[^ ]+' | sort -u; }

# ── AK103.1 · Token gesetzt: alle Aufrufe gegen das Factory-Repo sehen das Token ─────────────────────────────────────────
mk_repo_103 token 1
cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" -- "Fund mit Token" "B" enhancement kleinfund
assert_true "$([ "$rc_103" -eq 0 ] && [ "$out_103" = 321 ]; echo $?)" "#103 AK103.1: Token gesetzt → exit 0, stdout nur die Issue-Nummer"
assert_true "$([ "$(log_tokens_103 list)" = "tok=$TOKEN_103" ] && log_has_103 'list repo=nothra/dev-factory'; echo $?)" \
  "#103 AK103.1: die Duplikat-Suche im Factory-Repo sieht GH_TOKEN = FACTORY_CREATE_ISSUE_TOKEN"
assert_true "$([ "$(log_tokens_103 create)" = "tok=$TOKEN_103" ] && log_has_103 'create repo=nothra/dev-factory'; echo $?)" \
  "#103 AK103.1: die Anlage im Factory-Repo sieht GH_TOKEN = FACTORY_CREATE_ISSUE_TOKEN"
# Jede Label-Stufe: FAKE_FAIL_ALL lässt alle drei Stufen (Art+Aspekt, nur Art, ohne Label) scheitern, jede sieht das Token
cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" FAKE_FAIL_ALL=1 -- "Fund alle Stufen" "B" enhancement kleinfund
assert_true "$([ "$(grep -c '^create ' "$LOG_103")" -eq 3 ] && [ "$(log_tokens_103 create)" = "tok=$TOKEN_103" ]; echo $?)" \
  "#103 AK103.1: jede Label-Stufe der Anlage (3 Versuche) sieht das Token"

# ── AK103.2 · Override nur für das Factory-Repo, Aufrufer-Shell unverändert ────────────────────────────────────────────
cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" -- "Fund Herkunft" "B" enhancement
assert_true "$([ "$(log_tokens_103 prview)" = "tok=$LOGIN_103" ]; echo $?)" \
  "#103 AK103.2: gh pr view (Herkunftsblock) sieht das ursprüngliche GH_TOKEN"
assert_true "$([ "$(cat "$POST_103")" = "gesetzt:$LOGIN_103" ]; echo $?)" \
  "#103 AK103.2: Aufrufer-Shell behält ihr GH_TOKEN (Wert)"
cfi_103 "$R103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" -- "Fund ohne Login-Token" "B" enhancement
assert_true "$([ "$(log_tokens_103 prview)" = "tok=<ungesetzt>" ] && [ "$(log_tokens_103 create)" = "tok=$TOKEN_103" ]; echo $?)" \
  "#103 AK103.2: ohne GH_TOKEN sieht gh pr view keins, die Anlage das Token"
assert_true "$([ "$(cat "$POST_103")" = ungesetzt ]; echo $?)" \
  "#103 AK103.2: Aufrufer-Shell ohne GH_TOKEN hat danach weiterhin keins (Gesetzt-Zustand)"

# ── AK103.3 / FS103.3 · Ohne Token (ungesetzt oder leer) unverändert ──────────────────────────────────────────────────
for case_103 in ungesetzt leer; do
  extra_103=()
  [ "$case_103" = leer ] && extra_103=("FACTORY_CREATE_ISSUE_TOKEN=")
  cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" ${extra_103[@]+"${extra_103[@]}"} -- "Fund ohne Token $case_103" "B" enhancement
  assert_true "$([ "$rc_103" -eq 0 ] && [ "$out_103" = 321 ] && [ "$(log_tokens_103 '(list|create)')" = "tok=$LOGIN_103" ]; echo $?)" \
    "#103 AK103.3/FS103.3: Token $case_103 → Aufrufe gegen das Factory-Repo mit unverändertem GH_TOKEN"
  cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" ${extra_103[@]+"${extra_103[@]}"} FAKE_FAIL_ALL=1 -- "F8 ohne Token $case_103" "B" enhancement
  assert_true "$([ "$rc_103" -eq 0 ] && [ -z "$out_103" ] && grep -qxF "### F8 ohne Token $case_103" "$R103/tasks/task-77-probe.md" \
      && ! grep -qF FACTORY_CREATE_ISSUE_TOKEN "$ERR_103"; echo $?)" \
    "#103 AK103.3/FS103.3: Token $case_103 → F8 wie vor #103, die Meldung nennt kein Token"
done
cfi_103 "$R103" -- "Fund ganz ohne Token" "B" enhancement
assert_true "$([ "$rc_103" -eq 0 ] && [ "$(log_tokens_103 '(list|create|prview)')" = "tok=<ungesetzt>" ]; echo $?)" \
  "#103 AK103.3: weder GH_TOKEN noch Token → alle Aufrufe ohne GH_TOKEN (aktiver Login)"

# ── AK103.4 · Eigenbetrieb ignoriert das Token ─────────────────────────────────────────────────────────────────────────
mk_repo_103 eigen 0
cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" -- "Fund Eigenbetrieb" "B" enhancement
assert_true "$([ "$rc_103" -eq 0 ] && [ "$out_103" = 321 ] && [ "$(log_tokens_103 '(list|create)')" = "tok=$LOGIN_103" ] \
    && ! log_has_103 'repo='; echo $?)" \
  "#103 AK103.4: Eigenbetrieb (kein factory.lock) → Anlage im eigenen Repo mit unverändertem GH_TOKEN"

# ── AK103.5 · Inhaltsprüfung bleibt davor ──────────────────────────────────────────────────────────────────────────────
mk_repo_103 guard 1
mail_103='max.muster'; mail_103+='@example.org'
task_before_103="$(cat "$R103/tasks/task-77-probe.md")"
cfi_103 "$R103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" -- "Fund" "gemeldet von $mail_103" enhancement
assert_true "$([ "$rc_103" -eq 3 ] && [ -z "$out_103" ] && [ ! -s "$LOG_103" ] \
    && [ "$(cat "$R103/tasks/task-77-probe.md")" = "$task_before_103" ]; echo $?)" \
  "#103 AK103.5: Token gesetzt, Inhaltsprüfung lehnt ab → Exit 3, kein gh-Aufruf, nichts geschrieben"
assert_true "$(! grep -qF -- "$TOKEN_103" "$ERR_103"; echo $?)" "#103 FS103.2: Exit 3 – Token-Wert nicht auf stderr"

# ── FS103.1 · Token abgelehnt → kein Rückfall auf den Login, F8/F8b, Meldung nennt die Variable ──────────────────────────
mk_repo_103 abgelehnt 1
TF_103="$R103/tasks/task-77-probe.md"
cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" "FAKE_REJECT_TOKEN=$TOKEN_103" -- \
  "Fund abgelehntes Token" "Inhalt-FS1" enhancement kleinfund
assert_true "$([ "$rc_103" -eq 0 ] && [ -z "$out_103" ] && grep -qxF '### Fund abgelehntes Token' "$TF_103"; echo $?)" \
  "#103 FS103.1: Token abgelehnt → F8 in die Task-Datei (Exit 0, stdout leer)"
assert_true "$([ "$(log_tokens_103 '(list|create)')" = "tok=$TOKEN_103" ]; echo $?)" \
  "#103 FS103.1: kein zweiter Versuch mit dem ursprünglichen Login (jeder Factory-Repo-Aufruf mit dem Token)"
assert_true "$(grep -qF FACTORY_CREATE_ISSUE_TOKEN "$ERR_103"; echo $?)" \
  "#103 FS103.1: stderr nennt FACTORY_CREATE_ISSUE_TOKEN als mögliche Ursache"
assert_true "$(! grep -qF -- "$TOKEN_103" "$ERR_103" && ! grep -qF -- "$TOKEN_103" "$TF_103" && [ -z "$out_103" ]; echo $?)" \
  "#103 FS103.2: F8 – Token-Wert weder auf stdout/stderr noch in der Task-Datei"
rm -f "$TF_103"
cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" "FAKE_REJECT_TOKEN=$TOKEN_103" -- \
  "Fund ohne Task-Datei" "Inhalt-F8b" enhancement
assert_true "$([ "$rc_103" -eq 1 ] && [ -z "$out_103" ] && grep -qF 'Inhalt-F8b' "$ERR_103" && grep -qF FACTORY_CREATE_ISSUE_TOKEN "$ERR_103"; echo $?)" \
  "#103 FS103.1: Token abgelehnt, keine Task-Datei → F8b (Exit 1), Meldung nennt die Variable"
assert_true "$(! grep -qF -- "$TOKEN_103" "$ERR_103"; echo $?)" "#103 FS103.2: F8b – Token-Wert nicht auf stderr"

# ── FS103.2 · Wert tritt bei Anlage und Duplikat nicht aus ─────────────────────────────────────────────────────────────
mk_repo_103 austritt 1
cfi_103 "$R103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" -- "Fund Austritt" "B" enhancement
assert_true "$([ "$rc_103" -eq 0 ] && ! grep -qF -- "$TOKEN_103" "$BODY_103" && ! grep -qF -- "$TOKEN_103" "$ERR_103" \
    && ! grep -qF -- "$TOKEN_103" "$R103/tasks/task-77-probe.md" && [ "$out_103" = 321 ]; echo $?)" \
  "#103 FS103.2: Anlage – Token-Wert weder im Issue-Body noch auf stdout/stderr noch in der Task-Datei"
cfi_103 "$R103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" "FAKE_OPEN=$(printf '204\nFund Duplikat\n')" -- "Fund Duplikat" "B" enhancement
assert_true "$([ "$rc_103" -eq 0 ] && [ "$out_103" = 204 ] && ! log_has_103 create && [ "$(log_tokens_103 list)" = "tok=$TOKEN_103" ] \
    && ! grep -qF -- "$TOKEN_103" "$ERR_103"; echo $?)" \
  "#103 FS103.2: Duplikat – vorhandene Nummer über das Token gefunden, Token-Wert nicht auf stdout/stderr"

# ── FS103.4 · Aufrufer-Shell mit set -euo pipefail ─────────────────────────────────────────────────────────────────────
mk_repo_103 strikt 1
for tok_case_103 in "ohne beide" "nur Token" "nur Login"; do
  # shellcheck disable=SC2016
  strict_out_103="$(cd "$R103" && env -u REPO -u FACTORY_REPO -u FACTORY_DIR -u FACTORY_TASK_ID -u GH_TOKEN -u GITHUB_TOKEN \
      -u FACTORY_CREATE_ISSUE_TOKEN PATH="$BIN_103:$PATH" GH_LOG="$R103.strict.log" GH_BODY="$R103.strict.body" \
      bash -euo pipefail -c 'source "$0"
        case "$1" in "nur Token") export FACTORY_CREATE_ISSUE_TOKEN="$2" ;; "nur Login") export GH_TOKEN="$3" ;; esac
        before="$-:$(shopt -p nullglob || true)"
        n=$(create_factory_issue "Fund strikt $1" B enhancement 2>/dev/null)
        after="$-:$(shopt -p nullglob || true)"
        [ "$before" = "$after" ] && echo "weiter $n"' "$LIB_103" "$tok_case_103" "$TOKEN_103" "$LOGIN_103" \
      2>/dev/null)" || strict_out_103="abbruch"
  assert_true "$([ "$strict_out_103" = "weiter 321" ]; echo $?)" \
    "#103 FS103.4: unter set -euo pipefail ($tok_case_103) kein Abbruch, Optionen der Aufrufer-Shell unverändert"
done

# ── Mutationsbelege (E72): dieselben Assert-Ausdrücke gegen mutierte Lib-Kopien ──────────────────────────────────────────
# Kopie des ganzen scripts/lib, weil create-issue.sh content-guard.sh und factory-lock.sh aus dem eigenen Verzeichnis lädt.
# mut_lib_103 <name> <awk-programm> – Lib-Verzeichnis kopieren, create-issue.sh per awk mutieren; Pfad der Mutante auf stdout
mut_lib_103() {
  local dir="$TMP_103/mut-$1"
  cp -R "$FACTORY_ROOT_103/scripts/lib" "$dir"
  awk "$2" "$LIB_103" > "$dir/create-issue.sh"
  printf '%s' "$dir/create-issue.sh"
}
LIB_REAL_103="$LIB_103"
mk_repo_103 mutation 1
# Mutante 1: Override entfernt → AK103.1 rot (Positivkontrolle: Anlage gelingt weiterhin)
LIB_103="$(mut_lib_103 ohne-override '/export GH_TOKEN="\$FACTORY_CREATE_ISSUE_TOKEN"/{print "  :"; next} 1')"
cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" -- "Fund Mutante 1" "B" enhancement
assert_true "$([ "$rc_103" -eq 0 ] && [ "$out_103" = 321 ]; echo $?)" "#103 E72: Positivkontrolle Mutante ohne Override – Anlage gelingt"
assert_true "$(! [ "$(log_tokens_103 create)" = "tok=$TOKEN_103" ]; echo $?)" \
  "#103 E72 (Mutation): ohne Override wird der AK103.1-Ausdruck (Anlage sieht das Token) rot"
# Mutante 2: Rückfall auf den Login nach gescheitertem Token-Versuch → FS103.1 rot (Positivkontrolle: Rückfall greift)
LIB_103="$(mut_lib_103 rueckfall '/^  if \[ -n "\$\{FACTORY_CREATE_ISSUE_TOKEN:-\}" \]; then$/{
  print "  if num=\"$(FACTORY_REPO=\"$upstream\" create_issue_idempotent \"$title\" \"$full_body\" \"$art_label\" \"$aspect_csv\")\"; then"
  print "    printf \"%s\\n\" \"$num\"; return 0"
  print "  fi"} 1')"
cfi_103 "$R103" "GH_TOKEN=$LOGIN_103" "FACTORY_CREATE_ISSUE_TOKEN=$TOKEN_103" "FAKE_REJECT_TOKEN=$TOKEN_103" -- "Fund Mutante 2" "B" enhancement
assert_true "$([ "$rc_103" -eq 0 ] && [ "$out_103" = 321 ]; echo $?)" "#103 E72: Positivkontrolle Mutante mit Rückfall – der Login-Versuch legt an"
assert_true "$(! [ "$(log_tokens_103 '(list|create)')" = "tok=$TOKEN_103" ]; echo $?)" \
  "#103 E72 (Mutation): ein Rückfall-Versuch macht den FS103.1-Ausdruck (jeder Aufruf mit dem Token) rot"
LIB_103="$LIB_REAL_103"

# ── AK103.7 · Doku: OPERATING.md §0.6 und Einrichtungs-Checkliste von factory-poll.yml ───────────────────────────────────
OPERATING_103="$FACTORY_ROOT_103/docs/factory/OPERATING.md"
POLL_YML_103="$FACTORY_ROOT_103/.github/workflows/factory-poll.yml"
# Unterabschnitt „Zweites Token" in §0.6 bis zum nächsten ###-Kopf, flach gelesen: Anker ist der eigene Unterabschnitt, damit
# gleichlautende Fragmente aus dem FACTORY_SYNC_TOKEN-Teil davor die Prüfung nicht erfüllen
sec_103="$(awk '/^### /{f=0} /^### 0\.6 /{s=1} s && /^#### Zweites Token/{f=1} f' "$OPERATING_103" | tr '\n' ' ' | tr -s ' ')"
assert_true "$([ -n "$sec_103" ]; echo $?)" "#103 AK103.7: OPERATING.md §0.6 hat den Unterabschnitt 'Zweites Token'"
for frag_103 in 'FACTORY_CREATE_ISSUE_TOKEN' 'Issues' 'Read and write' 'Environment `factory-poll`' 'Regel **`main`**' \
    'Repository-Secret' 'Test-Lauf' 'Ablauf und Rotation' 'Symptom' 'F8' 'Team-Kalender' 'docs/project/betrieb.md'; do
  assert_contains_286 "$sec_103" "$frag_103" "#103 AK103.7: OPERATING.md §0.6 nennt $frag_103"
done
# Einrichtungs-Checkliste: Kopfkommentar bis zur ersten Nicht-Kommentarzeile
head_103="$(awk '!/^#/{exit} 1' "$POLL_YML_103" | tr '\n' ' ')"
assert_contains_286 "$head_103" 'Environment factory-poll' "#103 AK103.7: Einrichtungs-Checkliste von factory-poll.yml nennt das Environment"
assert_contains_286 "$head_103" 'FACTORY_CREATE_ISSUE_TOKEN' "#103 AK103.7: Einrichtungs-Checkliste von factory-poll.yml nennt das Secret"

test_group_finish; exit $?
