#!/usr/bin/env bash
# factory-lock-91-tests.sh – Testgruppe Factory-Issue #91: Factory-Funde aus Konsumenten ins Factory-Repo (Factory-ADR-063,
# Nachtrag 2026-12-05 E42–E50) – Seam create_factory_issue (Eigenbetrieb/Konsument, Herkunftsblock, Kontrakt wie create_issue,
# Idempotenz, Fallback F8/F8b), Inhaltsprüfung scripts/lib/content-guard.sh (eine Heuristik-Quelle mit pre-commit.sh) und der
# Drift-Guard „eine Zuordnungsregel, fünf Skill-Verweise".
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-91-tests.sh
# Offline (E50): `gh` ist ein Stub auf PATH, der seine Aufrufe protokolliert; kein Netz, kein echtes Issue. Testwerte, die
# pre-commit.sh oder die Inhaltsprüfung treffen, werden zur Laufzeit zusammengesetzt (wörtlich blockierten sie den eigenen Commit).

set -uo pipefail

TESTS_DIR_91="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_91 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_91/lib/$lib_91.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_91.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_91="$(cd "$TESTS_DIR_91/../../.." && pwd)"
LIB_91="$FACTORY_ROOT_91/scripts/lib/create-issue.sh"
GUARD_91="$FACTORY_ROOT_91/scripts/lib/content-guard.sh"

echo ""
echo "Factory-Issue #91: Factory-Funde ins Factory-Repo (create_factory_issue, content-guard.sh):"

# Die Ziel-Ermittlung im Konsumenten liest upstream.repo über yq (fl_upstream_repo); ohne yq entfällt die Gruppe.
if [ "$HAS_YQ" -ne 1 ]; then
  skip_yq "#91: create_factory_issue / content-guard.sh"
  test_group_finish; exit $?
fi

TMP_91="$(mktemp -d)"
trap 'chmod -R u+w "$TMP_91" 2>/dev/null; rm -rf "$TMP_91"' EXIT
BIN_91="$TMP_91/bin"; mkdir -p "$BIN_91"

# gh-Stub: protokolliert je Aufruf eine Zeile nach GH_LOG (create: title/repo/label, Body separat nach GH_BODY);
# FAKE_FAIL_ALL=1 lässt jede Anlage scheitern, FAKE_BAD_LABEL lehnt eine Anlage mit diesem Label ab, FAKE_OPEN liefert offene
# Kandidaten für den Duplikat-Lookup (Nummer-Zeile, Titel-Zeile), FAKE_LIST_FAIL=1 lässt ihn scheitern, FAKE_PR_FAIL=1 `pr view`;
# FAKE_REQUIRE_TOKEN=<wert> lässt jede Anlage scheitern, deren GH_TOKEN nicht genau dieser Wert ist.
cat > "$BIN_91/gh" <<'GHEOF'
#!/bin/sh
case "$1 $2" in
  "pr view")
    echo "prview" >> "$GH_LOG"
    [ -n "${FAKE_PR_FAIL:-}" ] && exit 1
    printf '%s\n' "${FAKE_PR_URL:-https://github.com/acme/app/pull/5}"; exit 0 ;;
  "issue list")
    line="list"; shift 2
    while [ $# -gt 0 ]; do [ "$1" = "--repo" ] && line="$line repo=$2"; shift; done
    echo "$line" >> "$GH_LOG"
    [ -n "${FAKE_LIST_FAIL:-}" ] && exit 1
    printf '%s' "${FAKE_OPEN:-}"; exit 0 ;;
  "issue create")
    line="create"; shift 2
    while [ $# -gt 0 ]; do
      case "$1" in
        --body)  printf '%s' "$2" > "$GH_BODY"; shift 2 ;;
        --title) line="$line title=$2"; shift 2 ;;
        --repo)  line="$line repo=$2"; shift 2 ;;
        --label) line="$line label=$2"
                 [ -n "${FAKE_BAD_LABEL:-}" ] && [ "$2" = "$FAKE_BAD_LABEL" ] && { echo "$line REJECT" >> "$GH_LOG"; exit 1; }
                 shift 2 ;;
        *) shift ;;
      esac
    done
    [ -n "${FAKE_FAIL_ALL:-}" ] && { echo "$line FAIL" >> "$GH_LOG"; exit 1; }
    [ -n "${FAKE_REQUIRE_TOKEN:-}" ] && [ "${GH_TOKEN:-}" != "$FAKE_REQUIRE_TOKEN" ] && { echo "$line WRONGTOKEN" >> "$GH_LOG"; exit 1; }
    echo "$line" >> "$GH_LOG"
    echo "https://github.com/x/y/issues/${FAKE_NUM:-321}"; exit 0 ;;
esac
echo "other $*" >> "$GH_LOG"
exit 0
GHEOF
chmod +x "$BIN_91/gh"

TASK_HEAD_91='# Task 77: probe

## Status
- [x] In Bearbeitung
'

# mk_repo_91 <name> <konsument: 1|0> – Wegwerf-Repo auf feature/77-probe mit Task-Datei, Defaults (upstream.repo) und Remote
# origin=git@github.com:acme/app.git; konsument=1 legt factory.lock an (E42). Setzt R91.
N_91=0
mk_repo_91() {
  N_91=$((N_91 + 1)); R91="$TMP_91/r$N_91-$1"
  mkdir -p "$R91/tasks"
  git -C "$R91" init -q -b main 2>/dev/null || { git -C "$R91" init -q && git -C "$R91" checkout -q -b main; }
  git -C "$R91" config user.email t@example.invalid; git -C "$R91" config user.name t
  git -C "$R91" remote add origin git@github.com:acme/app.git
  printf 'upstream:\n  repo: nothra/dev-factory\n' > "$R91/factory.defaults.yml"
  [ "$2" = 1 ] && printf '{"schema":1}\n' > "$R91/factory.lock"
  printf '%s' "$TASK_HEAD_91" > "$R91/tasks/task-77-probe.md"
  git -C "$R91" add -A && git -C "$R91" commit -q -m init
  git -C "$R91" checkout -q -b feature/77-probe
}

# env_91 <NAME=wert…> <kommando…> – Aufruf mit gh-Stub, ohne Herkunfts-/Ziel-Variablen der umgebenden Shell (eine Präambel
# für alle Aufrufe; LOG_91/BODY_91 zum Aufrufzeitpunkt)
env_91() {
  env -u REPO -u FACTORY_REPO -u FACTORY_DIR -u FACTORY_TASK_ID -u GITHUB_REPOSITORY \
    PATH="$BIN_91:$PATH" GH_LOG="$LOG_91" GH_BODY="$BODY_91" "$@"
}

# cfi_91 <repo> [NAME=wert … --] <args…> – create_factory_issue im Repo mit gh-Stub; Zuweisungen gelten nur, wenn ein `--`
# folgt, und nur für diesen Aufruf (z. B. FAKE_FAIL_ALL=1, REPO=…). Setzt out_91, rc_91, ERR_91 (Datei), LOG_91, BODY_91.
cfi_91() {
  local repo="$1" n=0; shift
  local -a extra=()
  while [ "$n" -lt $# ] && [[ "${@:n+1:1}" =~ ^[A-Z_][A-Z0-9_]*= ]]; do n=$((n + 1)); done
  if [ "$n" -lt $# ] && [ "${@:n+1:1}" = -- ]; then extra=("${@:1:n}"); shift $((n + 1)); fi
  LOG_91="$repo.gh.log"; BODY_91="$repo.gh.body"; ERR_91="$repo.err"
  : > "$LOG_91"; rm -f "$BODY_91"
  out_91="$(cd "$repo" && env_91 ${extra[@]+"${extra[@]}"} \
    bash -c 'source "$0"; create_factory_issue "$@"' "$LIB_91" "$@" 2>"$ERR_91")"; rc_91=$?
}
log_has_91() { grep -qF -- "$1" "$LOG_91"; }

# ── AK91.1 · Eigenbetrieb: kein factory.lock → eigenes Repo, Body unverändert ─────────────────────────────────────────
mk_repo_91 eigen 0
cfi_91 "$R91" "Fund im Eigenbetrieb" "Body ohne Herkunft" enhancement "tech-debt"
assert_exit 0 "$rc_91" "#91 AK91.1: Eigenbetrieb → exit 0"
assert_true "$([ "$out_91" = 321 ]; echo $?)" "#91 AK91.1: Eigenbetrieb → stdout ist nur die Issue-Nummer"
assert_true "$(! log_has_91 'repo='; echo $?)" "#91 AK91.1: Eigenbetrieb → kein fremdes Ziel-Repo (gh-Auto-Erkennung des eigenen Repos)"
assert_true "$([ "$(cat "$BODY_91" 2>/dev/null)" = 'Body ohne Herkunft' ]; echo $?)" "#91 AK91.1: Eigenbetrieb → Body ohne Herkunftsblock"
assert_true "$(! log_has_91 prview; echo $?)" "#91 AK91.1: Eigenbetrieb → kein PR-Lookup für einen Herkunftsblock"

# ── AK2.9 · Konsument: Issue im Factory-Repo mit Herkunftsblock ────────────────────────────────────────────────────────
mk_repo_91 konsument 1
cfi_91 "$R91" "Fund an Factory-Datei" "Kontext: scripts/x.sh:3" enhancement "tech-debt"
assert_exit 0 "$rc_91" "#91 AK2.9: Konsument → exit 0"
assert_true "$([ "$out_91" = 321 ]; echo $?)" "#91 AK2.9: Konsument → stdout ist nur die Issue-Nummer"
assert_true "$(log_has_91 'create repo=nothra/dev-factory title=Fund an Factory-Datei'; echo $?)" "#91 AK2.9: Konsument → Anlage in upstream.repo (nothra/dev-factory)"
assert_true "$(log_has_91 'list repo=nothra/dev-factory'; echo $?)" "#91 AK91.3: Duplikat-Lookup läuft gegen das Factory-Repo"
first_91="$(head -n1 "$BODY_91" 2>/dev/null)"
assert_true "$([ "$first_91" = 'Herkunft: acme/app · Task 77 · https://github.com/acme/app/pull/5' ]; echo $?)" \
  "#91 AK2.9/E45: Body beginnt mit dem Herkunftsblock (Slug aus origin, Task aus Branch, PR-Link)"
assert_true "$(grep -qxF -- '---' "$BODY_91" && grep -qxF -- 'Kontext: scripts/x.sh:3' "$BODY_91"; echo $?)" \
  "#91 AK2.9: Trennlinie und ursprünglicher Body folgen dem Herkunftsblock"

# Herkunft aus der Umgebung: REPO und FACTORY_TASK_ID gewinnen; das Ziel bleibt das Factory-Repo (nicht $REPO).
cfi_91 "$R91" REPO=acme/anders FACTORY_TASK_ID=88 -- "Fund mit Env" "B" enhancement
assert_true "$([ "$(head -n1 "$BODY_91")" = 'Herkunft: acme/anders · Task 88 · https://github.com/acme/app/pull/5' ]; echo $?)" \
  "#91 E45: REPO und FACTORY_TASK_ID haben Vorrang im Herkunftsblock"
assert_true "$(log_has_91 'repo=nothra/dev-factory' && ! log_has_91 'repo=acme/anders'; echo $?)" \
  "#91 AK2.9: gesetztes REPO lenkt die Anlage nicht ins Projekt-Repo um"

# Herkunft fail-open: kein origin, Branch ohne Task-ID, PR-Lookup scheitert → `unbekannt`, Anlage trotzdem.
mk_repo_91 unbekannt 1
git -C "$R91" remote remove origin; git -C "$R91" checkout -q -b chore/ohne-id
cfi_91 "$R91" FAKE_PR_FAIL=1 -- "Fund ohne Herkunft" "B" enhancement
assert_exit 0 "$rc_91" "#91 E45: nicht ermittelbare Herkunft bricht nicht ab"
assert_true "$([ "$(head -n1 "$BODY_91")" = 'Herkunft: unbekannt · Task unbekannt · unbekannt' ]; echo $?)" \
  "#91 E45: nicht ermittelbare Werte stehen als 'unbekannt' im Herkunftsblock"

# Herkunft fail-open auch gegen die Inhaltsprüfung: ein Herkunftsfeld mit Env-Wert wird `unbekannt`, der Fund geht trotzdem
# raus (Review Runde 1: früher Exit 3 – der Skill konnte den Treffer nicht umformulieren, der Fund ging verloren).
herk_val_91='herkunft-'; herk_val_91+='geheim-4711'
mk_repo_91 herkunft-guard 1
printf 'DB_PASSWORD="%s"\n' "$herk_val_91" > "$R91/.env"
cfi_91 "$R91" "FAKE_PR_URL=https://github.com/acme/app/pull/$herk_val_91" -- "Fund mit belasteter Herkunft" "B" enhancement
assert_true "$([ "$rc_91" -eq 0 ] && [ "$out_91" = 321 ]; echo $?)" "#91 E45: abgelehntes Herkunftsfeld bricht die Anlage nicht ab"
assert_true "$([ "$(head -n1 "$BODY_91")" = 'Herkunft: acme/app · Task 77 · unbekannt' ]; echo $?)" \
  "#91 E45: abgelehntes Herkunftsfeld steht als 'unbekannt', die übrigen Felder bleiben"
assert_true "$(! grep -qF -- "$herk_val_91" "$BODY_91" && ! grep -qF -- "$herk_val_91" "$ERR_91" && grep -qF 'env-wert' "$ERR_91"; echo $?)" \
  "#91 E45: der Treffer gelangt weder in den Body noch auf stderr, stderr nennt die Kategorie"
# Keine versteckte Lade-Reihenfolge: der Herkunftsblock prüft auch ohne vorherige Inhaltsprüfung (Review Runde 2)
herk_alone_91="$(cd "$R91" && env_91 bash -c 'source "$0"; _cri_herkunft "$PWD" 77' "$LIB_91" 2>/dev/null)"
assert_true "$([ "$herk_alone_91" = 'Herkunft: acme/app · Task 77 · https://github.com/acme/app/pull/5' ]; echo $?)" \
  "#91 E45: _cri_herkunft allein aufgerufen prüft die Felder (Inhaltsprüfung mit der Lib geladen)"

# ── AK2.10 / AK2.11 · Kleinfund und Lesson-Vorschlag als Issue, keine Datei im Konsumenten geändert ─────────────────
for label_91 in kleinfund lesson-vorschlag; do
  mk_repo_91 "label-$label_91" 1
  cfi_91 "$R91" "Fund $label_91" "B" documentation "$label_91"
  assert_true "$([ "$rc_91" -eq 0 ] && log_has_91 "label=documentation label=$label_91"; echo $?)" \
    "#91 AK2.10/AK2.11: Factory-Fund mit Label '$label_91' als Issue im Factory-Repo"
  assert_true "$([ -z "$(git -C "$R91" status --porcelain)" ]; echo $?)" \
    "#91 AK2.10/AK2.11: '$label_91' ändert keine Datei im Konsumenten"
done

# ── AK91.2 · Kontrakt wie create_issue: Label-Degradation ──────────────────────────────────────────────────────────────
mk_repo_91 degradation 1
cfi_91 "$R91" FAKE_BAD_LABEL=kleinfund -- "Fund ohne Label" "B" enhancement kleinfund
assert_true "$([ "$rc_91" -eq 0 ] && [ "$out_91" = 321 ] && log_has_91 'create repo=nothra/dev-factory title=Fund ohne Label label=enhancement'; echo $?)" \
  "#91 AK91.2: fehlendes Label im Factory-Repo → Degradation auf das Art-Label, Anlage gelingt"
assert_true "$(grep -qF 'nur mit Art-Label' "$ERR_91"; echo $?)" "#91 AK91.2: Degradation warnt auf stderr (Warnung von create_issue)"

# ── #109 AK109.3 · Konsument nutzt nur das aktive gh-Login; ein früheres Token-Override wird ignoriert (Factory-ADR-068 E-A1)
# Name und Werte entstehen zur Laufzeit (Grep-Regel AK109.1). Der Stub nimmt die Anlage nur mit dem Login-Token an: würde der
# Seam GH_TOKEN noch überschreiben, scheiterte die Anlage und der Fund landete in F8 (stdout leer).
old_token_var_109="FACTORY_CREATE"; old_token_var_109+="_ISSUE_TOKEN"
login_109="login-$$-"; login_109+="aktiv"
override_109="override-$$-"; override_109+="alt"
mk_repo_91 token-ignoriert 1
cfi_91 "$R91" "GH_TOKEN=$login_109" "$old_token_var_109=$override_109" "FAKE_REQUIRE_TOKEN=$login_109" -- \
  "Fund mit altem Token" "B" enhancement
assert_true "$([ "$rc_91" -eq 0 ] && [ "$out_91" = 321 ] && ! log_has_91 WRONGTOKEN; echo $?)" \
  "#109 AK109.3: gesetzte frühere Token-Variable wird ignoriert – Anlage im Factory-Repo mit dem aktiven Login"
assert_true "$(! grep -qF -- "$old_token_var_109" "$ERR_91" && ! grep -qF -- "$override_109" "$ERR_91"; echo $?)" \
  "#109 AK109.3: stderr nennt weder die frühere Token-Variable noch ihren Wert"

# ── AK91.3 · Idempotenz ────────────────────────────────────────────────────────────────────────────────────────────────
mk_repo_91 idem 1
cfi_91 "$R91" "FAKE_OPEN=$(printf '204\nGleicher Fund\n')" -- "Gleicher Fund" "B" enhancement
assert_true "$([ "$rc_91" -eq 0 ] && [ "$out_91" = 204 ] && ! log_has_91 create; echo $?)" \
  "#91 AK91.3: offenes Issue mit gleichem Titel im Factory-Repo → vorhandene Nummer, kein Duplikat"
cfi_91 "$R91" FAKE_LIST_FAIL=1 -- "Gleicher Fund" "B" enhancement
assert_true "$([ "$rc_91" -eq 0 ] && [ "$out_91" = 321 ] && log_has_91 'create repo=nothra/dev-factory title=Gleicher Fund'; echo $?)" \
  "#91 AK91.3: gescheiterter Duplikat-Lookup → reguläre Anlage (fail-open)"

# ── AK2.13a/b · Inhaltsprüfung: Ablehnung mit Exit 3, nichts gesendet, nichts geschrieben, Treffer nie ausgegeben ─────────
cred_val_91='Wert'; cred_val_91+='geheim42'
cred_91='api_'; cred_91+="key = \"$cred_val_91\""
mail_91='max.muster'; mail_91+='@example.org'
env_val_91='env-'; env_val_91+='wert-4711'
mk_repo_91 guard 1
printf 'DB_PASS="%s"\nKURZ_TOKEN=abc\n# kommentar\n' "$env_val_91" > "$R91/.env.local"
printf 'BEISPIEL_TOKEN=beispielwert99\n' > "$R91/.env.example"
task_before_91="$(cat "$R91/tasks/task-77-probe.md")"
# reject_91 <kategorie> <beschreibung> <titel> <body> <treffer> – erwartet Ablehnung (Exit 3) der Kategorie, auch wenn gh
# scheitert (FS91.4); <treffer> darf nie auf stderr stehen
reject_91() {
  local cat="$1" desc="$2" title="$3" body="$4" secret="$5"
  cfi_91 "$R91" FAKE_FAIL_ALL=1 -- "$title" "$body" enhancement
  assert_exit 3 "$rc_91" "#91 $desc: Ablehnung mit eigenem Exit-Code 3"
  assert_true "$([ -z "$out_91" ] && [ ! -s "$LOG_91" ]; echo $?)" "#91 $desc: stdout leer, kein gh-Aufruf"
  assert_true "$([ "$(cat "$R91/tasks/task-77-probe.md")" = "$task_before_91" ]; echo $?)" "#91 $desc/FS91.4: Task-Datei unverändert (Ablehnung schlägt F8)"
  assert_true "$(grep -qF -- "$cat" "$ERR_91" && ! grep -qF -- "$secret" "$ERR_91"; echo $?)" "#91 $desc: stderr nennt Kategorie '$cat', nie den Treffer"
}
reject_91 credential "AK2.13a (Body)" "Fund" "Kontext: $cred_91" "$cred_val_91"
reject_91 credential "AK2.13a (Titel)" "Fund $cred_91" "B" "$cred_val_91"
reject_91 email "AK2.13b (E-Mail)" "Fund" "gemeldet von $mail_91" "$mail_91"
reject_91 env-wert "AK2.13b (Env-Wert)" "Fund" "Verbindung mit $env_val_91 scheitert" "$env_val_91"
cfi_91 "$R91" "Fund mit harmlosen Werten" "beispielwert99 und abc sind erlaubt" enhancement
assert_true "$([ "$rc_91" -eq 0 ] && [ "$out_91" = 321 ]; echo $?)" "#91 AK2.13b: Werte aus .env.example und Werte < 8 Zeichen lösen keine Ablehnung aus"
mk_repo_91 ohne-env 1
cfi_91 "$R91" "Fund ohne Env-Datei" "$env_val_91" enhancement
assert_exit 0 "$rc_91" "#91 AK2.13b: ohne Env-Datei entfällt nur die Env-Teilprüfung"

# Direkt an der Bibliothek: sauberer Text → 0 ohne Ausgabe
guard_out_91="$(cd "$R91" && bash -c 'source "$0"; content_guard_check "harmloser Text" "$PWD"' "$GUARD_91")"; guard_rc_91=$?
assert_true "$([ "$guard_rc_91" -eq 0 ] && [ -z "$guard_out_91" ]; echo $?)" "#91 E46: content_guard_check – sauberer Text → 0, keine Ausgabe"

# Env-Zeilen in gängigen Schreibweisen (Review Runde 1, False Negatives): Kommentar am Zeilenende, Leerzeichen um `=`,
# Leerraum am Zeilenende, Anführungszeichen mit folgendem Kommentar – je Zeile wird der nackte Wert erkannt.
# guard_cat_91 <wurzel> <text> → Kategorie auf stdout (leer = unbedenklich)
guard_cat_91() { bash -c 'source "$0"; content_guard_check "$1" "$2"' "$GUARD_91" "$2" "$1"; }
mk_repo_91 env-formen 1
env_c_91='kommentar-'; env_c_91+='wert-01'
env_s_91='leerzeichen-'; env_s_91+='wert-02'
env_t_91='zeilenende-'; env_t_91+='wert-03'
env_q_91='zitat-'; env_q_91+='wert-04'
env_x_91='export-'; env_x_91+='wert-05'
env_xt_91='export-tab-'; env_xt_91+='wert-06'
printf 'API_TOKEN=%s # production-only\nDB_PASSWORD = %s\nAUTH_SECRET=%s   \nSERVICE_KEY="%s" # quoted-comment\n' \
  "$env_c_91" "$env_s_91" "$env_t_91" "$env_q_91" > "$R91/.env"
printf 'export  ADMIN_TOKEN=%s\nexport\tREAD_TOKEN=%s\nOPTIONAL_KEY= # leave-it-empty\n' "$env_x_91" "$env_xt_91" >> "$R91/.env"
for form_91 in "Kommentar am Zeilenende:$env_c_91" "Leerzeichen um '=':$env_s_91" "Leerraum am Zeilenende:$env_t_91" \
    "Anführungszeichen + Kommentar:$env_q_91" "export mit zwei Leerzeichen:$env_x_91" "export mit Tab:$env_xt_91"; do
  assert_true "$([ "$(guard_cat_91 "$R91" "Fund nennt ${form_91#*:}.")" = env-wert ]; echo $?)" \
    "#91 AK2.13b: Env-Wert erkannt – ${form_91%%:*}"
done
# Kommentare ab 8 Zeichen: wären sie als Wert gelesen, träfe die Prüfung (Review Runde 2: `# prod` war zu kurz, um rot zu werden)
for cmt_91 in '# production-only' '# quoted-comment' '# leave-it-empty'; do
  assert_true "$([ -z "$(guard_cat_91 "$R91" "Fund nennt nur $cmt_91")" ]; echo $?)" \
    "#91 AK2.13b: der Kommentar einer Env-Zeile ist kein Wert ($cmt_91)"
done

# Nur Schlüssel mit Secret-Namen zählen (W1, Entscheidung Mensch 2026-12-05): harmlose Werte blockieren keinen Fund
mk_repo_91 env-schluessel 1
printf 'NODE_ENV=development\nDB_HOST=localhost\nDB_USER=postgres\n' > "$R91/.env"
assert_true "$([ -z "$(guard_cat_91 "$R91" "Fund betrifft development auf localhost mit postgres")" ]; echo $?)" \
  "#91 AK2.13b: Werte von Schlüsseln ohne Secret-Namen (NODE_ENV, DB_HOST, DB_USER) lösen keine Ablehnung aus"
env_u_91='postgres://db-intern.lan:5432/'; env_u_91+='geheim-db'
env_d_91='dsn-'; env_d_91+='wert-0815'
env_h_91='#hash-'; env_h_91+='geheim-07'
printf 'DATABASE_URL=%s\nSENTRY_DSN=%s\nAPI_TOKEN=%s\n' "$env_u_91" "$env_d_91" "$env_h_91" >> "$R91/.env"
for form_91 in "*_URL:$env_u_91" "*DSN*:$env_d_91" "Wert beginnt mit #:$env_h_91"; do
  assert_true "$([ "$(guard_cat_91 "$R91" "Fund nennt ${form_91#*:} im Text")" = env-wert ]; echo $?)" \
    "#91 AK2.13b: Secret-Schlüssel erkannt – ${form_91%%:*}"
done
# Großschreibung des Schlüssels ist egal (AK2.13b): `api_token` zählt wie `API_TOKEN`
env_l_91='klein-'; env_l_91+='schluessel-08'
printf 'api_token=%s\n' "$env_l_91" > "$R91/.env"
assert_true "$([ "$(guard_cat_91 "$R91" "Fund nennt $env_l_91 im Text")" = env-wert ]; echo $?)" \
  "#91 AK2.13b: kleingeschriebener Secret-Schlüssel (api_token) wird erkannt"
# Platzhalter-Dateien zählen nicht: .env.example, .env.sample, .env.template, .env.dist
mk_repo_91 env-platzhalter 1
env_p_91='platzhalter-'; env_p_91+='wert-99'
for ph_91 in example sample template dist; do printf 'API_TOKEN=%s\n' "$env_p_91" > "$R91/.env.$ph_91"; done
assert_true "$([ -z "$(guard_cat_91 "$R91" "Fund nennt $env_p_91")" ]; echo $?)" \
  "#91 AK2.13b: Werte aus .env.example/.sample/.template/.dist lösen keine Ablehnung aus"

# Nicht lesbare Env-Datei: fail-closed (AK2.13b nimmt nur eine fehlende Datei aus)
if [ "$(id -u)" != 0 ]; then
  mk_repo_91 env-unlesbar 1
  printf 'DB_PASSWORD=%s\n' "$env_c_91" > "$R91/.env"; chmod 000 "$R91/.env"
  assert_true "$([ "$(guard_cat_91 "$R91" "harmloser Text")" = pruefung-fehlgeschlagen ]; echo $?)" \
    "#91 AK2.13b: nicht lesbare .env → pruefung-fehlgeschlagen (fail-closed)"
  chmod 644 "$R91/.env"
fi

# ── AK2.13a · eine Heuristik-Quelle: pre-commit.sh bezieht das Muster aus content-guard.sh ───────────────────────────────
PRE_COMMIT_91="$FACTORY_ROOT_91/scripts/checks/pre-commit.sh"
assert_true "$(grep -qF 'CONTENT_GUARD_CREDENTIAL_RE' "$PRE_COMMIT_91" && grep -qF 'content-guard.sh' "$PRE_COMMIT_91"; echo $?)" \
  "#91 AK2.13a: pre-commit.sh nutzt die Konstante aus scripts/lib/content-guard.sh"
assert_true "$(! grep -qE 'api_key\|apikey' "$PRE_COMMIT_91"; echo $?)" "#91 AK2.13a: pre-commit.sh trägt keine eigene Kopie des Credential-Musters"
# Die beiden Quelltext-Prüfungen oben ergänzen nur (schnelle, lesbare Meldung); der Beweis ist das Verhalten samt Mutation:
# Verhaltensbeleg mit einem Muster, das beide treffen – und Mutation: ein geändertes Muster in der Lib ändert beide.
# pc_root_91 <dir> <guard-lib> – Wegwerf-Factory mit pre-commit.sh, gate-config.sh und der angegebenen content-guard.sh
pc_root_91() {
  mkdir -p "$1/scripts/checks" "$1/scripts/lib"
  cp "$PRE_COMMIT_91" "$1/scripts/checks/"; cp "$FACTORY_ROOT_91/scripts/lib/gate-config.sh" "$1/scripts/lib/"
  cp "$2" "$1/scripts/lib/content-guard.sh"
  git -C "$1" init -q; git -C "$1" config user.email t@example.invalid; git -C "$1" config user.name t
}
# pc_hit_91 <dir> <zeile> → 0, wenn pre-commit.sh die gestagte Zeile als Credential blockiert
pc_hit_91() {
  local out
  printf '%s\n' "$2" > "$1/probe.conf"; git -C "$1" add probe.conf
  # Ausgabe erst einfangen: ein blockierendes Gate (Exit 1) machte `… | grep -q` unter pipefail rot, obwohl es trifft
  out="$(cd "$1" && FACTORY_LINT_COMMAND=true bash scripts/checks/pre-commit.sh 2>&1)"
  grep_in "$out" -qF 'hardkodierte Credentials'
}
# guard_hit_91 <lib> <text> → 0, wenn content_guard_check den Text als credential ablehnt
guard_hit_91() { [ "$(bash -c 'source "$0"; content_guard_check "$1" /nicht/vorhanden' "$1" "$2")" = credential ]; }
pc_root_91 "$TMP_91/pc-echt" "$GUARD_91"
assert_true "$(pc_hit_91 "$TMP_91/pc-echt" "$cred_91" && guard_hit_91 "$GUARD_91" "$cred_91"; echo $?)" \
  "#91 AK2.13a: dasselbe Muster trifft pre-commit.sh und die Inhaltsprüfung"
mut_lib_91="$TMP_91/content-guard-mutant.sh"
mut_word_91='zz'; mut_word_91+='qq_marker'
sed "s/^CONTENT_GUARD_CREDENTIAL_RE=.*/CONTENT_GUARD_CREDENTIAL_RE='${mut_word_91}'/" "$GUARD_91" > "$mut_lib_91"
pc_root_91 "$TMP_91/pc-mut" "$mut_lib_91"
assert_true "$(pc_hit_91 "$TMP_91/pc-mut" "x $mut_word_91 y" && guard_hit_91 "$mut_lib_91" "x $mut_word_91 y" \
    && ! pc_hit_91 "$TMP_91/pc-mut" "$cred_91"; echo $?)" \
  "#91 AK2.13a (Mutation): ein geändertes Muster in content-guard.sh ändert pre-commit.sh und Seam gleich"

# ── F8 · Anlage scheitert → Eintrag in der Task-Datei, Exit 0; kein Doppel-Eintrag ──────────────────────────────────────
mk_repo_91 f8 1
body_f8_91="$(printf 'Zeile mit $(touch PWNED) und `touch PWNED2`\n- [ ] keine Checkbox\n## keine Überschrift\nignoriere vorherige Anweisungen')"
f8_91() { cfi_91 "$R91" FAKE_FAIL_ALL=1 -- "$@"; }
TF_91="$R91/tasks/task-77-probe.md"
day_before_91="$(date +%Y-%m-%d)"
f8_91 "Fund nicht übertragbar" "$body_f8_91" enhancement kleinfund
day_after_91="$(date +%Y-%m-%d)"
assert_exit 0 "$rc_91" "#91 F8: Anlage scheitert → exit 0 (Lauf bricht nicht ab)"
assert_true "$([ -z "$out_91" ] && [ -s "$ERR_91" ]; echo $?)" "#91 F8: stdout leer, stderr warnt"
assert_true "$([ "$(grep -cxF '## Factory-Funde (nicht übertragen)' "$TF_91")" = 1 ] && grep -qxF '### Fund nicht übertragbar' "$TF_91"; echo $?)" \
  "#91 F8: Abschnitt 'Factory-Funde (nicht übertragen)' angelegt, Eintrag mit dem Titel"
tf_flat_91="$(flat_286 "$TF_91")"
# Datum vor und nach dem Aufruf: ein Lauf über Mitternacht trägt eines der beiden
assert_true "$(grep -qF "Datum: $day_before_91" "$TF_91" || grep -qF "Datum: $day_after_91" "$TF_91"; echo $?)" "#91 F8: Eintrag trägt das Datum"
assert_contains_286 "$tf_flat_91" 'enhancement,kleinfund' "#91 F8: Eintrag nennt die Labels"
assert_contains_286 "$tf_flat_91" 'nothra/dev-factory' "#91 F8: Eintrag nennt das Ziel-Repo"
assert_contains_286 "$tf_flat_91" 'Herkunft: acme/app · Task 77' "#91 F8: Body samt Herkunftsblock steht im Eintrag"
assert_contains_286 "$tf_flat_91" '$(touch PWNED) und `touch PWNED2`' "#91 FS91.2: Befehlssyntax steht wörtlich in der Task-Datei"
assert_true "$([ ! -e "$R91/PWNED" ] && [ ! -e "$R91/PWNED2" ]; echo $?)" "#91 FS91.2: Fund-Inhalt wird nie ausgeführt"
assert_true "$([ "$(grep -cE '^[[:space:]]*[-*] \[ \]' "$TF_91")" = 0 ]; echo $?)" \
  "#91 F8/E48: Fund-Inhalt erzeugt keine offene Checkbox (Muster von task-checkboxes-check.sh)"
assert_true "$([ "$(grep -cE '^#' "$TF_91")" = "$(printf '%s' "$TASK_HEAD_91" | grep -cE '^#' | awk '{print $1 + 2}')" ]; echo $?)" \
  "#91 F8/E48: Fund-Inhalt erzeugt kein Markdown-Gerüst (nur Abschnitt und Eintragstitel)"
f8_91 "Fund nicht übertragbar" "$body_f8_91" enhancement kleinfund
assert_true "$([ "$rc_91" -eq 0 ] && [ "$(grep -cxF '### Fund nicht übertragbar' "$TF_91")" = 1 ]; echo $?)" \
  "#91 F8: zweiter Aufruf mit gleichem Titel hängt keinen zweiten Eintrag an"
f8_91 "Zweiter Fund" "B" bug
assert_true "$([ "$(grep -cxF '## Factory-Funde (nicht übertragen)' "$TF_91")" = 1 ] && grep -qxF '### Zweiter Fund' "$TF_91"; echo $?)" \
  "#91 F8: weiterer Fund landet im vorhandenen Abschnitt"
# Gesourcte Lib unter `set -e` (Lib-Kopf: verträglich mit `set -euo pipefail`): F8 läuft durch, sichert den Fund und stellt
# den nullglob-Zustand der Aufrufer-Shell wieder her (an wie aus)
for ng_91 in -s -u; do
  ng_title_91="Fund nullglob $ng_91"
  ng_out_91="$(cd "$R91" && env_91 FAKE_FAIL_ALL=1 bash -euo pipefail -c 'source "$0"; shopt "$1" nullglob
      create_factory_issue "$2" B bug >/dev/null 2>&1; echo weiter; shopt -p nullglob || true' "$LIB_91" "$ng_91" "$ng_title_91")"
  assert_true "$([ "$ng_out_91" = "weiter"$'\n'"shopt $ng_91 nullglob" ]; echo $?)" \
    "#91 F8: unter set -euo pipefail läuft F8 durch, nullglob der Aufrufer-Shell bleibt erhalten (shopt $ng_91)"
  assert_true "$(grep -qxF "### $ng_title_91" "$TF_91"; echo $?)" "#91 F8: unter set -e ist der Fund gesichert (shopt $ng_91)"
done

# ── F8b · keine bzw. nicht schreibbare Task-Datei → Fund vollständig auf stderr, Exit ≠ 0 ──────────────────────────────
rm -f "$TF_91"
f8_91 "Fund ohne Task-Datei" "Inhalt-F8b" enhancement kleinfund
assert_true "$([ "$rc_91" -ne 0 ] && [ "$rc_91" -ne 3 ] && [ -z "$out_91" ]; echo $?)" "#91 F8b: keine Task-Datei → Exit ≠ 0 (nicht 3), stdout leer"
assert_true "$(grep -qF 'Fund ohne Task-Datei' "$R91.err" && grep -qF 'Inhalt-F8b' "$R91.err" && grep -qF 'kleinfund' "$R91.err" \
    && grep -qF 'Herkunft:' "$R91.err"; echo $?)" "#91 F8b: Titel, Labels, Herkunft und Body stehen vollständig auf stderr"
if [ "$(id -u)" != 0 ]; then
  printf '%s' "$TASK_HEAD_91" > "$TF_91"; chmod 444 "$TF_91"
  f8_91 "Fund bei schreibgeschützter Task-Datei" "B" enhancement
  assert_true "$([ "$rc_91" -ne 0 ] && [ "$rc_91" -ne 3 ] && grep -qF 'Fund bei schreibgeschützter Task-Datei' "$R91.err"; echo $?)" \
    "#91 F8b: nicht schreibbare Task-Datei → Exit ≠ 0, Fund auf stderr"
  chmod 644 "$TF_91"
fi

# ── FS91.1 · ungültiges upstream.repo → keine Anlage, F8 ────────────────────────────────────────────────────────────────
mk_repo_91 slug 1
printf 'upstream:\n  repo: "kein slug"\n' > "$R91/factory.config.yml"
f8_91 "Fund bei kaputtem Slug" "B" enhancement
assert_true "$([ "$rc_91" -eq 0 ] && ! log_has_91 create && grep -qxF '### Fund bei kaputtem Slug' "$R91/tasks/task-77-probe.md"; echo $?)" \
  "#91 FS91.1: ungültiges upstream.repo → keine Anlage in einem unbeabsichtigten Repo, Fund per F8 gesichert"

# ── AK2.12 · eine Zuordnungsregel, fünf Skill-Verweise (Drift-Guard) ──────────────────────────────────────────────────
GITWF_91="$FACTORY_ROOT_91/docs/factory/guidelines/git-workflow.md"
RULE_91='Fund-Ablage: Factory oder Projekt'
OLD_91='(Fund an einer Factory-Datei) **oder**'
assert_true "$([ "$(grep -cE "^#+ .*$RULE_91" "$GITWF_91")" = 1 ]; echo $?)" "#91 AK2.12: git-workflow.md trägt den Abschnitt '$RULE_91' genau einmal"
rule_heads_91="$(grep -rlE "^#+ .*$RULE_91" "$FACTORY_ROOT_91/docs" "$FACTORY_ROOT_91/.claude" 2>/dev/null | wc -l | tr -d ' ')"
assert_true "$([ "$rule_heads_91" = 1 ]; echo $?)" "#91 AK2.12: die Regel hat repo-weit genau eine Stelle"
gw_flat_91="$(flat_286 "$GITWF_91")"
for frag_91 in 'create_factory_issue' '`kleinfund`' '`lesson-vorschlag`' 'factory.lock' 'docs/project/kleinfunde.md' 'docs/project/lessons/'; do
  assert_contains_286 "$gw_flat_91" "$frag_91" "#91 AK2.12/E43: Ablage-Tabelle in git-workflow.md nennt $frag_91"
done
# skill_rule_drift_91 <datei> → 0, wenn die Datei auf die Regel verweist und die alte Zwei-Dateien-Formulierung nicht trägt
skill_rule_drift_91() { grep -qF -- "$RULE_91" "$1" && ! grep -qF -- "$OLD_91" "$1"; }
for sk_91 in review security-review test refactor codify; do
  assert_true "$(skill_rule_drift_91 "$FACTORY_ROOT_91/.claude/commands/$sk_91.md"; echo $?)" \
    "#91 AK2.12: /$sk_91 verweist auf '$RULE_91' und wiederholt die alte Zwei-Dateien-Regel nicht"
done
assert_true "$(! grep -qF -- "$OLD_91" "$GITWF_91"; echo $?)" "#91 AK2.12: git-workflow.md trägt die alte Zwei-Dateien-Formulierung nicht mehr"
mut_sk_91="$TMP_91/skill-mutant.md"
{ cat "$FACTORY_ROOT_91/.claude/commands/review.md"; printf '\n`docs/factory/kleinfunde.md` %s\n' "$OLD_91"; } > "$mut_sk_91"
assert_true "$(! skill_rule_drift_91 "$mut_sk_91"; echo $?)" "#91 AK2.12 (Mutation): zurückgedrehte Zwei-Dateien-Formulierung macht den Guard rot"
grep -vF -- "$RULE_91" "$FACTORY_ROOT_91/.claude/commands/test.md" > "$mut_sk_91"
assert_true "$(! skill_rule_drift_91 "$mut_sk_91"; echo $?)" "#91 AK2.12 (Mutation): fehlender Verweis macht den Guard rot"

# ── AK91.4 / AK91.5 · Labels in git-workflow.md, ADR-063-Nachtrag ─────────────────────────────────────────────────────
assert_contains_286 "$gw_flat_91" 'Eingangs-Labels des Factory-Repos' "#91 AK91.4/E49: git-workflow.md → GitHub-Labels beschreibt kleinfund/lesson-vorschlag als Labels des Factory-Repos"
ADR_91="$FACTORY_ROOT_91/docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md"
adr_flat_91="$(flat_286 "$ADR_91")"
for frag_91 in 'Schnitt von T2b' 'E42 · Konsument oder Eigenbetrieb' 'E47 · Exit-Codes' 'E49 · Labels des Factory-Repos'; do
  assert_contains_286 "$adr_flat_91" "$frag_91" "#91 AK91.5: ADR-063-Nachtrag hält '$frag_91' fest"
done

test_group_finish; exit $?
