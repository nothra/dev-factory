#!/usr/bin/env bash
# factory-lock-104-tests.sh – Testgruppe Factory-Issue #104 (mit #95): Inhaltsprüfung scripts/lib/content-guard.sh erkennt
# präzise Credential-Formate in Gate und Seam, unquotierte Schlüsselwort-Zuweisungen nur im Seam und gleicht Env-Werte auch
# mit dem Haupt-Worktree ab (Factory-ADR-063, Nachtrag 2026-12-07 E60–E66).
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-104-tests.sh
# Offline: `gh` ist ein Stub auf PATH. Jeder Testwert, den die Prüfung treffen soll, entsteht zur Laufzeit aus Teilen und ist
# erkennbar unecht (`X0`-Wiederholungen, E65): als Literal blockierte er den eigenen Commit (Check 4) und die Push-Protection.

set -uo pipefail

TESTS_DIR_104="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_104 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_104/lib/$lib_104.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_104.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_104="$(cd "$TESTS_DIR_104/../../.." && pwd)"
GUARD_104="$FACTORY_ROOT_104/scripts/lib/content-guard.sh"
CRI_104="$FACTORY_ROOT_104/scripts/lib/create-issue.sh"
PRE_COMMIT_104="$FACTORY_ROOT_104/scripts/checks/pre-commit.sh"

echo ""
echo "Factory-Issue #104/#95: Inhaltsprüfung mit Token-Formaten, Seam-Regel und Env-Fallback (content-guard.sh):"

TMP_104="$(mktemp -d)"
trap 'chmod -R u+w "$TMP_104" 2>/dev/null; rm -rf "$TMP_104"' EXIT
NO_ROOT_104="$TMP_104/keine-wurzel"   # existiert nie: kein Env-Abgleich, kein Git

# ── Synthetische Werte (AK104.16): zur Laufzeit zusammengesetzt, erkennbar unecht ─────────────────────────────────────
X0_104="$(printf 'X0%.0s' {1..20})"                        # 40 Zeichen
DASHES_104="$(printf -- '-%.0s' 1 2 3 4 5)"
# pem_104 <art-mit-leerzeichen|leer> <schluesseltyp> – PEM-Kopfzeile, z. B. pem_104 'RSA ' 'PRIVATE KEY'
pem_104() { printf '%sBEGIN %s%s%s' "$DASHES_104" "$1" "$2" "$DASHES_104"; }
aws_104="AKIA$(printf 'X0%.0s' {1..8})"                     # AKIA + genau 16
# Format-Tabelle: <name>|<lib-variable>|<wert>
FORMATS_104=(
  "GitHub ghp_|_CG_FMT_GITHUB|ghp_$X0_104"
  "GitHub gho_|_CG_FMT_GITHUB|gho_$X0_104"
  "GitHub ghu_|_CG_FMT_GITHUB|ghu_$X0_104"
  "GitHub ghs_|_CG_FMT_GITHUB|ghs_$X0_104"
  "GitHub ghr_|_CG_FMT_GITHUB|ghr_$X0_104"
  "GitHub github_pat_|_CG_FMT_GITHUB_PAT|github_pat_${X0_104}_$X0_104"
  "Anthropic sk-ant-|_CG_FMT_ANTHROPIC|sk-ant-api03-$X0_104"
  "allgemein sk-|_CG_FMT_SK|sk-$X0_104"
  "OpenAI sk-proj-|_CG_FMT_SK|sk-proj-$X0_104"
  "OpenAI sk-svcacct-|_CG_FMT_SK|sk-svcacct-$X0_104"
  "AWS-Key-ID|_CG_FMT_AWS|$aws_104"
  "Slack xoxb-|_CG_FMT_SLACK|xoxb-$X0_104"
  "Slack xoxp-|_CG_FMT_SLACK|xoxp-$X0_104"
  "Slack xoxa-|_CG_FMT_SLACK|xoxa-$X0_104"
  "Slack xoxr-|_CG_FMT_SLACK|xoxr-$X0_104"
  "Slack xoxs-|_CG_FMT_SLACK|xoxs-$X0_104"
  "Private Key ohne Art|_CG_FMT_PEM_KEY|$(pem_104 '' 'PRIVATE KEY')"
  "Private Key RSA|_CG_FMT_PEM_KEY|$(pem_104 'RSA ' 'PRIVATE KEY')"
  "Private Key EC|_CG_FMT_PEM_KEY|$(pem_104 'EC ' 'PRIVATE KEY')"
  "Private Key OPENSSH|_CG_FMT_PEM_KEY|$(pem_104 'OPENSSH ' 'PRIVATE KEY')"
  "Private Key ENCRYPTED|_CG_FMT_PEM_KEY|$(pem_104 'ENCRYPTED ' 'PRIVATE KEY')"
  "Bearer-Header|_CG_FMT_BEARER|Authorization: Bearer $X0_104"
  "Bearer klein|_CG_FMT_BEARER|authorization: bearer $X0_104.$X0_104"
)

# guard_cat_104 <lib> <text> [wurzel] → Kategorie auf stdout (leer = unbedenklich)
guard_cat_104() { bash -c 'source "$0"; content_guard_check "$1" "$2"' "$1" "$2" "${3:-$NO_ROOT_104}"; }
# rejects_104 <lib> <text> → 0, wenn content_guard_check den Text als credential ablehnt
rejects_104() { [ "$(guard_cat_104 "$1" "$2")" = credential ]; }
# passes_104 <lib> <text> → 0, wenn content_guard_check den Text durchlässt (Exit 0, keine Ausgabe)
passes_104() {
  local out rc=0
  out="$(guard_cat_104 "$1" "$2")" || rc=$?
  [ "$rc" -eq 0 ] && [ -z "$out" ]
}
# mutant_104 <variable> <ersatz> → Pfad einer Lib-Kopie, in der die Zuweisung an <variable> durch <ersatz> ersetzt ist
mutant_104() {
  local path="$TMP_104/mutant-$1.sh"
  sed "s|^$1=.*|$1='$2'|" "$GUARD_104" > "$path"
  printf '%s' "$path"
}

# ── AK104.1–AK104.4 · präzise Formate werden im Seam abgelehnt ────────────────────────────────────────────────────────
for fmt_104 in "${FORMATS_104[@]}"; do
  name_104="${fmt_104%%|*}"; val_104="${fmt_104##*|}"
  assert_true "$(rejects_104 "$GUARD_104" "Fund nennt $val_104 im Log"; echo $?)" "#104 AK104.1–4: $name_104 im Fließtext → credential"
done
gh_val_104="ghp_$X0_104"
for ctx_104 in "\"$gh_val_104\"" "$gh_val_104" "GH=$gh_val_104" "token: $gh_val_104" "'$gh_val_104' im Text"; do
  assert_true "$(rejects_104 "$GUARD_104" "$ctx_104"; echo $?)" "#104 AK104.1: GitHub-Token in Kontext '${ctx_104//$gh_val_104/<wert>}' → credential"
done
# Mindestlänge und Grenzen: zu kurz, im Wort eingebettet, AWS mit 17 Zeichen → kein Treffer
assert_true "$(passes_104 "$GUARD_104" "Fund nennt ghp_${X0_104:0:29}"; echo $?)" "#104 AK104.1: Präfix mit 29 Zeichen (unter Mindestlänge) → kein Treffer"
assert_true "$(passes_104 "$GUARD_104" "Fund nennt abc$gh_val_104"; echo $?)" "#104 E61: Präfix mitten im Wort (linke Grenze) → kein Treffer"
assert_true "$(passes_104 "$GUARD_104" "Fund nennt ${aws_104}Z"; echo $?)" "#104 AK104.2: AWS-Key-ID mit 17 Zeichen (rechte Grenze) → kein Treffer"
# Untergrenzen je Format: genau die Mindestlänge trifft, ein Zeichen weniger nicht (Werte zur Laufzeit, AK104.16)
rep_104() { local out="" i; for ((i = 0; i < $2; i++)); do out+="$1"; done; printf '%s' "$out"; }   # rep_104 <zeichen> <anzahl>
# <name>|<präfix>|<mindestlänge des Rests>
for bound_104 in 'GitHub ghp_|ghp_|30' 'GitHub github_pat_|github_pat_|30' 'Anthropic sk-ant-|sk-ant-|20' \
    'allgemein sk-|sk-|20' 'OpenAI sk-proj-|sk-proj-|20' 'Slack xoxb-|xoxb-|10'; do
  IFS='|' read -r bname_104 bprefix_104 bmin_104 <<< "$bound_104"
  assert_true "$(rejects_104 "$GUARD_104" "Fund nennt ${bprefix_104}$(rep_104 A "$bmin_104")"; echo $?)" \
    "#104 AK104.1–2: $bname_104 mit genau $bmin_104 Zeichen Rest (Mindestlänge) → credential"
  assert_true "$(passes_104 "$GUARD_104" "Fund nennt ${bprefix_104}$(rep_104 A "$((bmin_104 - 1))")"; echo $?)" \
    "#104 AK104.1–2: $bname_104 mit $((bmin_104 - 1)) Zeichen Rest (unter Mindestlänge) → kein Treffer"
done
# AK104.8: Wert aus genau 8 Zeichen trifft, 7 nicht (unquotiert, nur im Seam)
assert_true "$(rejects_104 "$GUARD_104" "Fund: token=$(rep_104 a 8)"; echo $?)" "#104 AK104.8: unquotierter Wert mit genau 8 Zeichen → credential"
assert_true "$(passes_104 "$GUARD_104" "Fund: token=$(rep_104 a 7)"; echo $?)" "#104 AK104.8: unquotierter Wert mit 7 Zeichen → kein Treffer"
# AK104.3: öffentliche Schlüssel und Zertifikate bleiben erlaubt
for pub_104 in 'PUBLIC KEY' 'RSA PUBLIC KEY' 'CERTIFICATE'; do
  assert_true "$(passes_104 "$GUARD_104" "Fund zeigt $(pem_104 '' "$pub_104")"; echo $?)" "#104 AK104.3: PEM-Kopfzeile '$pub_104' → kein Treffer"
done
# AK104.4: Variablen und Platzhalter hinter Bearer bleiben erlaubt
for bearer_104 in 'Authorization: Bearer $TOKEN' 'Authorization: Bearer ${OTEL_TOKEN:-REPLACE_ME}' 'Authorization: Bearer <token>'; do
  assert_true "$(passes_104 "$GUARD_104" "$bearer_104"; echo $?)" "#104 AK104.4: '$bearer_104' → kein Treffer"
done
# AK104.4 (Entscheidung Mensch 2026-12-07): der Wert braucht eine Ziffer – Prosa und Platzhalter ohne Ziffer bleiben erlaubt
LETTERS_104="$(printf 'ab%.0s' {1..20})"                    # 40 Buchstaben, keine Ziffer
for prose_104 in 'Authorization: Bearer Authentifizierungsschema' 'Authorization: Bearer YOUR-ACCESS-TOKEN-HERE' \
    "Bearer $LETTERS_104"; do
  assert_true "$(passes_104 "$GUARD_104" "$prose_104"; echo $?)" "#104 AK104.4: Bearer-Wert ohne Ziffer '${prose_104:0:50}' → kein Treffer"
done
# Ziffer an jeder Stelle eines 20-Zeichen-Werts und weit hinten; 19 Zeichen mit Ziffer sind zu kurz
for digit_pos_104 in 0 1 9 18 19; do
  digit_val_104="${LETTERS_104:0:$digit_pos_104}7${LETTERS_104:0:$((19 - digit_pos_104))}"
  assert_true "$(rejects_104 "$GUARD_104" "Bearer $digit_val_104"; echo $?)" \
    "#104 AK104.4: 20-Zeichen-Wert mit Ziffer an Position $digit_pos_104 → credential"
done
assert_true "$(rejects_104 "$GUARD_104" "Bearer ${LETTERS_104}9"; echo $?)" "#104 AK104.4: Ziffer erst an Position 40 → credential"
assert_true "$(passes_104 "$GUARD_104" "Bearer ${LETTERS_104:0:18}7"; echo $?)" "#104 AK104.4: 19 Zeichen mit Ziffer (unter Mindestlänge) → kein Treffer"

# ── AK104.5 · bloße Erwähnung eines Präfixes bleibt erlaubt (Texte von #104 und #95, sinngemäß) ───────────────────────
for mention_104 in 'Präfix `ghp_`' '`github_pat_…`' 'AWS-Key-IDs beginnen mit `AKIA`' 'ein `sk-ant-`-Schlüssel' \
    'Slack-Token beginnen mit `xoxb-`' 'Kopfzeile `-----BEGIN … PRIVATE KEY-----`' '`Authorization: Bearer`'; do
  assert_true "$(passes_104 "$GUARD_104" "$mention_104"; echo $?)" "#104 AK104.5: Erwähnung '$mention_104' → kein Treffer"
done
ISSUE_104_TEXT='Inhaltsprüfung erkennt Token-Formate (ghp_/github_pat_ u. a.) und unquotierte Werte nicht
Herkunft: acme/app · Task 441 · https://github.com/acme/app/pull/458
Fund aus der Einbindung von T2b (F441.3, Probe mit protokollierendem gh-Stub, es wurde nichts gesendet).
**Beobachtung:** `CONTENT_GUARD_CREDENTIAL_RE` in `scripts/lib/content-guard.sh` trifft nur Zuweisungen der Form
`<password|secret|api_key|apikey|private_key> = "<mind. 8 Zeichen>"`, also nur mit einem dieser Schlüsselwörter und nur
mit Anführungszeichen. Ein Fund-Text mit einem GitHub-Token-Wert, etwa `token=` gefolgt von einem Wert mit dem Präfix
`ghp_`, ohne Anführungszeichen, besteht die Inhaltsprüfung und würde ins öffentliche Factory-Repo übertragen.
**Vorschlag:** Bekannte Token-Präfixe ergänzen, zum Beispiel GitHub (`ghp_`, `gho_`, `ghu_`, `ghs_`, `ghr_`,
`github_pat_`), Anthropic (`sk-ant-`), AWS (`AKIA`) und private Schlüsselblöcke (`-----BEGIN … PRIVATE KEY-----`).
Schlüsselwörter wie `token` und `auth` sowie Werte ohne Anführungszeichen mit aufnehmen, abgestimmt mit dem
pre-commit-Check 4, der dieselbe Regex nutzt.'
ISSUE_95_TEXT='Inhaltsprüfung um Token-Präfixe, Private Keys und Env-Fallback erweitern
## H2: Die Credential-Heuristik ist schmal
`CONTENT_GUARD_CREDENTIAL_RE` (`scripts/lib/content-guard.sh`) erkennt Folgendes nicht:
- Token mit festem Präfix (GitHub-PAT, `sk-`, AWS-Key-ID, Slack)
- PEM-Kopfzeilen (Private Keys)
- `Authorization: Bearer`
- Zuweisungen ohne Anführungszeichen
## H3: Der Env-Abgleich entfällt ohne Meldung
`_cg_env_files` liest `.env*` nur in der Wurzel des aktuellen Worktrees. Betroffen sind `FACTORY_WT_SKIP_COPY=1`, eine
fehlende `.env` in `start_work.copy_files` und Env-Dateien in Unterverzeichnissen.'
assert_true "$(passes_104 "$GUARD_104" "$ISSUE_104_TEXT"; echo $?)" "#104 AK104.5: Titel und Body von #104 (sinngemäß) bestehen die Prüfung"
assert_true "$(passes_104 "$GUARD_104" "$ISSUE_95_TEXT"; echo $?)" "#104 AK104.5: Titel und Body von #95 (sinngemäß) bestehen die Prüfung"

# ── AK104.7 / FS104.4 · bisherige Kategorien und Reihenfolge ──────────────────────────────────────────────────────────
q_104='"'
old_cred_104="password = ${q_104}alt-geheim-42${q_104}"
mail_104='max.muster'; mail_104+='@example.org'
assert_true "$(rejects_104 "$GUARD_104" "Fund: $old_cred_104"; echo $?)" "#104 AK104.7: quotierte Schlüsselwort-Zuweisung → credential (wie bisher)"
assert_true "$([ "$(guard_cat_104 "$GUARD_104" "gemeldet von $mail_104")" = email ]; echo $?)" "#104 AK104.7: E-Mail → email (wie bisher)"
assert_true "$([ "$(guard_cat_104 "$GUARD_104" "$mail_104 und $gh_val_104")" = credential ]; echo $?)" \
  "#104 FS104.4: Token und E-Mail im selben Text → genau eine Kategorie, credential vor email"
assert_true "$([ "$(guard_cat_104 "$GUARD_104" "$mail_104 und token=wert-unquotiert-1")" = credential ]; echo $?)" \
  "#104 FS104.4: Seam-Regel und E-Mail → credential vor email"

# ── AK104.8 / AK104.9 · Schlüsselwort-Zuweisungen im Seam ────────────────────────────────────────────────────────────
for key_104 in password passwd secret token auth api_key apikey private_key access_key credential \
    PASSWORD GITHUB_TOKEN db-password client.secret X-Auth; do
  for sep_104 in '=' ': ' ' = '; do
    assert_true "$(rejects_104 "$GUARD_104" "Fund: ${key_104}${sep_104}wert-unquotiert-1"; echo $?)" \
      "#104 AK104.8: unquotiert '${key_104}${sep_104}<wert>' → credential"
  done
done
for key_104 in token GITHUB_TOKEN auth; do
  assert_true "$(rejects_104 "$GUARD_104" "Fund: ${key_104} = ${q_104}quotiert-wert-1${q_104}"; echo $?)" \
    "#104 AK104.8: neues Schlüsselwort quotiert '${key_104} = \"<wert>\"' → credential"
done
# AK104.8 (Entscheidung Mensch 2026-12-07): Schlüssel in Anführungszeichen (JSON, Python, YAML)
sq_104="'"
JSON_KEYS_104=(
  "{${q_104}passwd${q_104}: ${q_104}quotiert-wert-1${q_104}}"
  "{${q_104}GITHUB_TOKEN${q_104}:${q_104}quotiert-wert-1${q_104}}"
  "{${sq_104}token${sq_104}: ${sq_104}quotiert-wert-1${sq_104}}"
  "${q_104}db-password${q_104}: wert-unquotiert-1"
)
for json_104 in "${JSON_KEYS_104[@]}"; do
  assert_true "$(rejects_104 "$GUARD_104" "Fund: $json_104"; echo $?)" "#104 AK104.8: quotierter Schlüssel '$json_104' → credential"
done
for fp_104 in "{${q_104}author${q_104}: ${q_104}Max Mustermann${q_104}}" "{${q_104}tokens_used${q_104}: 12345678}"; do
  assert_true "$(passes_104 "$GUARD_104" "Fund: $fp_104"; echo $?)" "#104 AK104.9: quotierter Schlüssel '$fp_104' → kein Treffer"
done
# AK104.9 (Review R2): ein quotierter Wert, der mit `$` oder `<` beginnt, ist Verweis bzw. Platzhalter (beide Anführungszeichen)
QUOTED_REFS_104=(
  "{${q_104}password${q_104}: ${q_104}<hier eintragen>${q_104}}"
  "{${q_104}token${q_104}: ${q_104}\$GH_TOKEN${q_104}}"
  "{${sq_104}passwd${sq_104}: ${sq_104}<hier eintragen>${sq_104}}"
  "{${sq_104}token${sq_104}: ${sq_104}\$GH_TOKEN_LANG${sq_104}}"
  "token: ${q_104}\${{ secrets.GITHUB_TOKEN }}${q_104}"
)
for ref_104 in "${QUOTED_REFS_104[@]}"; do
  assert_true "$(passes_104 "$GUARD_104" "Fund: $ref_104"; echo $?)" "#104 AK104.9: quotierter Verweis/Platzhalter '$ref_104' → kein Treffer"
done
for fp_104 in 'author: Max Mustermann-Langname' 'tokens_used=12345678' 'authority=zentrale-stelle' 'oauth=irgendwas-langes' \
    'token=$GH_TOKEN' 'token=${GH_TOKEN}' 'pw=${DB_PASSWORD:-nur-lokal-default}' 'password: <hier eintragen>' 'token=kurz' 'secret: siehe Doku'; do
  assert_true "$(passes_104 "$GUARD_104" "Fund: $fp_104"; echo $?)" "#104 AK104.9: '$fp_104' → kein Treffer"
done

# ── AK104.6 / AK104.10 / E66 · pre-commit-Check 4 ─────────────────────────────────────────────────────────────────────
# pc_root_104 <dir> <guard-lib> [pre-commit] – Wegwerf-Repo mit pre-commit.sh, gate-config.sh und der angegebenen Lib
pc_root_104() {
  mkdir -p "$1/scripts/checks" "$1/scripts/lib"
  cp "${3:-$PRE_COMMIT_104}" "$1/scripts/checks/pre-commit.sh"; cp "$FACTORY_ROOT_104/scripts/lib/gate-config.sh" "$1/scripts/lib/"
  cp "$2" "$1/scripts/lib/content-guard.sh"
  git -C "$1" init -q; git -C "$1" config user.email t@example.invalid; git -C "$1" config user.name t
}
# pc_hit_104 <dir> <inhalt> → 0, wenn pre-commit.sh die gestagte Datei als Credential blockiert
pc_hit_104() {
  local out
  printf '%s\n' "$2" > "$1/probe.conf"; git -C "$1" add probe.conf
  # Ausgabe erst einfangen: ein blockierendes Gate (Exit 1) machte `… | grep -q` unter pipefail rot, obwohl es trifft
  out="$(cd "$1" && FACTORY_LINT_COMMAND=true bash scripts/checks/pre-commit.sh 2>&1)"
  grep_in "$out" -qF 'hardkodierte Credentials'
}
PC_104="$TMP_104/pc"
pc_root_104 "$PC_104" "$GUARD_104"
for fmt_104 in "${FORMATS_104[@]}"; do
  name_104="${fmt_104%%|*}"; val_104="${fmt_104##*|}"
  assert_true "$(pc_hit_104 "$PC_104" "wert = $val_104"; echo $?)" "#104 AK104.6: Check 4 trifft $name_104 in einer Diff-Zeile"
done
assert_true "$(pc_hit_104 "$PC_104" "$gh_val_104"; echo $?)" "#104 E66: Check 4 trifft ein Token in Spalte 1 einer neuen Zeile"
assert_true "$(pc_hit_104 "$PC_104" "$(pem_104 'RSA ' 'PRIVATE KEY')"; echo $?)" "#104 E66: Check 4 trifft eine PEM-Kopfzeile in Spalte 1"
assert_true "$(pc_hit_104 "$PC_104" "$old_cred_104"; echo $?)" "#104 AK104.7: Check 4 trifft die quotierte Schlüsselwort-Zuweisung wie bisher"
for unq_104 in 'password=geheim-24' 'GITHUB_TOKEN=actions-token-24' "ghp_${X0_104:0:29}" 'Authorization: Bearer $TOKEN' \
    'Authorization: Bearer Authentifizierungsschema' "${JSON_KEYS_104[0]}"; do
  assert_true "$(! pc_hit_104 "$PC_104" "$unq_104"; echo $?)" "#104 AK104.10: Check 4 bleibt still bei '$unq_104'"
done
# Nur hinzugefügte Zeilen zählen: das Entfernen einer Token-Zeile blockiert nicht (Muster als Ganzes hinter `^\+.*`)
PC_DEL_104="$TMP_104/pc-del"
pc_root_104 "$PC_DEL_104" "$GUARD_104"
printf 'keep\n%s\n' "$gh_val_104" > "$PC_DEL_104/probe.conf"
git -C "$PC_DEL_104" add -A && git -C "$PC_DEL_104" commit -q --no-verify -m init
printf 'keep\n' > "$PC_DEL_104/probe.conf"; git -C "$PC_DEL_104" add probe.conf
pc_del_out_104="$(cd "$PC_DEL_104" && FACTORY_LINT_COMMAND=true bash scripts/checks/pre-commit.sh 2>&1)"
assert_true "$(! grep_in "$pc_del_out_104" -qF 'hardkodierte Credentials'; echo $?)" \
  "#104 AK104.6: eine entfernte Token-Zeile blockiert Check 4 nicht (nur hinzugefügte Zeilen)"
# E65 Drift-Guard: das Gate bezieht die gemeinsame Konstante, nie die Seam-Konstante
assert_true "$(grep -qF 'CONTENT_GUARD_CREDENTIAL_RE' "$PRE_COMMIT_104" && ! grep -qF 'CONTENT_GUARD_SEAM_CREDENTIAL_RE' "$PRE_COMMIT_104"; echo $?)" \
  "#104 E65: pre-commit.sh nutzt CONTENT_GUARD_CREDENTIAL_RE, nicht CONTENT_GUARD_SEAM_CREDENTIAL_RE"

# ── FS104.1 / FS104.3 · fail-closed bei grep-Fehler, portable Muster ──────────────────────────────────────────────────
for const_104 in CONTENT_GUARD_CREDENTIAL_RE CONTENT_GUARD_SEAM_CREDENTIAL_RE; do
  broken_104="$(mutant_104 "$const_104" '(')"
  assert_true "$([ "$(guard_cat_104 "$broken_104" "harmloser Text" 2>/dev/null)" = pruefung-fehlgeschlagen ]; echo $?)" \
    "#104 FS104.1: ungültiges $const_104 → pruefung-fehlgeschlagen"
done
assert_true "$(! grep -qE 'grep[^|]*-[A-Za-z]*P|\\[1-9]' "$GUARD_104"; echo $?)" "#104 FS104.3: content-guard.sh ohne grep -P und ohne Rückwärtsreferenzen"

# ── AK104.17 · Mutationsbelege: je Format, Seam-Regel, E66 ────────────────────────────────────────────────────────────
mutated_104=""
for fmt_104 in "${FORMATS_104[@]}"; do
  name_104="${fmt_104%%|*}"; rest_104="${fmt_104#*|}"; var_104="${rest_104%%|*}"; val_104="${fmt_104##*|}"
  case " $mutated_104 " in *" $var_104 "*) continue ;; esac
  mutated_104="$mutated_104 $var_104"
  mut_104="$(mutant_104 "$var_104" 'zzqq_marker')"
  assert_true "$(passes_104 "$mut_104" "Fund nennt $val_104 im Log"; echo $?)" \
    "#104 AK104.17 (Mutation): ohne $var_104 wird $name_104 nicht mehr erkannt"
done
mut_seam_104="$(mutant_104 CONTENT_GUARD_SEAM_CREDENTIAL_RE 'zzqq_marker')"
assert_true "$(passes_104 "$mut_seam_104" "Fund: GITHUB_TOKEN=wert-unquotiert-1"; echo $?)" \
  "#104 AK104.17 (Mutation): ohne Seam-Regel wird die unquotierte Zuweisung nicht mehr erkannt"
# Präzisierungen aus Review-Runde 1: je Regel die zuständige Stelle auf den Stand davor zurückgesetzt
mut_sk_104="$(mutant_104 _CG_FMT_SK 'sk-[A-Za-z0-9]{20,}')"
assert_true "$(passes_104 "$mut_sk_104" "Fund nennt sk-proj-$X0_104"; echo $?)" \
  "#104 AK104.17 (Mutation): ohne optionales Segment in _CG_FMT_SK wird sk-proj- nicht mehr erkannt"
mut_bearer_104="$(mutant_104 _CG_FMT_BEARER 'bearer[[:space:]]+[A-Za-z0-9._~+/=-]{20,}')"
assert_true "$(rejects_104 "$mut_bearer_104" 'Authorization: Bearer Authentifizierungsschema'; echo $?)" \
  "#104 AK104.17 (Mutation): ohne Ziffernpflicht in _CG_FMT_BEARER träfe Prosa hinter Bearer"
mut_key_quote_104="$(mutant_104 _CG_SEAM_KEY_QUOTE '')"
assert_true "$(passes_104 "$mut_key_quote_104" "Fund: ${JSON_KEYS_104[0]}"; echo $?)" \
  "#104 AK104.17 (Mutation): ohne _CG_SEAM_KEY_QUOTE wird der JSON-Schlüssel nicht mehr erkannt"
# Review-Runde 2: quotierter Seam-Wert auf den Stand davor (nur `"`, damit die Mutante in einfachen Anführungszeichen steht)
mut_quoted_value_104="$(mutant_104 _CG_SEAM_QUOTED_VALUE '["][^"]{8,}["]')"
# Vorbedingung: die Konstante existiert und ist ersetzt – sonst wäre der Beleg mit der unveränderten Lib grün
assert_true "$(grep -qF "_CG_SEAM_QUOTED_VALUE='[\"][^\"]{8,}[\"]'" "$mut_quoted_value_104"; echo $?)" \
  "#104 AK104.17 (Mutation): Mutante setzt _CG_SEAM_QUOTED_VALUE auf den Stand davor"
assert_true "$(rejects_104 "$mut_quoted_value_104" "Fund: ${QUOTED_REFS_104[0]}"; echo $?)" \
  "#104 AK104.17 (Mutation): ohne \$/<-Ausschluss in _CG_SEAM_QUOTED_VALUE träfe der quotierte Platzhalter"
pc_src_104="$(cat "$PRE_COMMIT_104")"
mut_pc_104="$TMP_104/pre-commit-mutant.sh"
# Muster und Ersatz als Variablen: Anführungszeichen im Ersatzteil von `${var//…/…}` übernehmen manche bash-Versionen wörtlich
pc_prep_104='s/^+/+ /'; pc_prep_mut_104='s/^+/+/'
printf '%s\n' "${pc_src_104//"$pc_prep_104"/$pc_prep_mut_104}" > "$mut_pc_104"
# Vorbedingung: genau die gewollte Mutante (`s/^+/+/'`), nicht nur „irgendeine Änderung"
assert_true "$(! cmp -s "$PRE_COMMIT_104" "$mut_pc_104" && grep -qF "s/^+/+/'" "$mut_pc_104"; echo $?)" \
  "#104 E66 (Mutation): Mutante ersetzt die Aufbereitung 's/^+/+ /' durch 's/^+/+/'"
pc_root_104 "$TMP_104/pc-mut" "$GUARD_104" "$mut_pc_104"
# Gegenprobe: die Mutante läuft und trifft das Token hinter einem Trenner – sonst wäre der Beleg auch bei kaputtem sed grün
assert_true "$(pc_hit_104 "$TMP_104/pc-mut" "wert = $gh_val_104"; echo $?)" \
  "#104 E66 (Mutation, Gegenprobe): die Mutante trifft das Token hinter einem Trenner weiterhin"
assert_true "$(! pc_hit_104 "$TMP_104/pc-mut" "$gh_val_104"; echo $?)" \
  "#104 E66 (Mutation): ohne Leerzeichen hinter '+' übersieht Check 4 das Token in Spalte 1"
# Nicht-UTF-8-Byte (Latin-1) im Diff unter UTF-8-Locale: die Aufbereitung darf nicht scheitern (Regressionsschutz; auf
# macOS-BSD-sed 2026-12 auch ohne LC_ALL=C grün, daher kein Mutationsbeleg)
PC_LATIN1_104="$TMP_104/pc-latin1"
pc_root_104 "$PC_LATIN1_104" "$GUARD_104"
printf 'caf\351 = ok\n' > "$PC_LATIN1_104/latin1.properties"; git -C "$PC_LATIN1_104" add latin1.properties
pc_latin1_out_104="$(cd "$PC_LATIN1_104" && LC_ALL=en_US.UTF-8 FACTORY_LINT_COMMAND=true bash scripts/checks/pre-commit.sh 2>&1)"
assert_true "$(grep_in "$pc_latin1_out_104" -qF 'Keine offensichtlichen Credentials'; echo $?)" \
  "#104 E66: Latin-1-Byte im gestagten Diff → Check 4 läuft durch (keine gescheiterte Aufbereitung)"

# ── AK104.12–AK104.15 / FS104.2 · Env-Abgleich mit dem Haupt-Worktree ─────────────────────────────────────────────────
MAIN_104="$TMP_104/haupt"
mkdir -p "$MAIN_104"
git -C "$MAIN_104" init -q -b main 2>/dev/null || { git -C "$MAIN_104" init -q && git -C "$MAIN_104" checkout -q -b main; }
git -C "$MAIN_104" config user.email t@example.invalid; git -C "$MAIN_104" config user.name t
printf '.env*\n' > "$MAIN_104/.gitignore"
git -C "$MAIN_104" add -A && git -C "$MAIN_104" commit -q -m init
WT_104="$TMP_104/wt"
git -C "$MAIN_104" worktree add -q -b feature/78-probe "$WT_104" 2>/dev/null
main_val_104='haupt-'; main_val_104+='geheim-4711'
printf 'DB_PASSWORD="%s"\n' "$main_val_104" > "$MAIN_104/.env"

assert_true "$([ "$(guard_cat_104 "$GUARD_104" "Fund nennt $main_val_104" "$WT_104")" = env-wert ]; echo $?)" \
  "#104 AK104.12: Env-Wert aus dem Haupt-Worktree wird im zusätzlichen Worktree erkannt"
wt_val_104='worktree-'; wt_val_104+='geheim-0815'
printf 'API_TOKEN=%s\n' "$wt_val_104" > "$WT_104/.env.local"
assert_true "$([ "$(guard_cat_104 "$GUARD_104" "Fund nennt $main_val_104" "$WT_104")" = env-wert ] \
    && [ "$(guard_cat_104 "$GUARD_104" "Fund nennt $wt_val_104" "$WT_104")" = env-wert ]; echo $?)" \
  "#104 AK104.12: liegen Env-Dateien in beiden Wurzeln, zählen beide"
rm -f "$WT_104/.env.local"
env_files_main_104="$(bash -c 'source "$0"; content_guard_env_files "$1"' "$GUARD_104" "$MAIN_104")"
assert_true "$([ "$(grep_in "$env_files_main_104" -c '/\.env$')" = 1 ]; echo $?)" \
  "#104 E63: im Haupt-Worktree selbst erscheint seine .env genau einmal (Duplikat entfällt)"
mut_wt_104="$TMP_104/mutant-roots.sh"
sed 's/worktree list/worktree lisx/' "$GUARD_104" > "$mut_wt_104"
assert_true "$(! cmp -s "$GUARD_104" "$mut_wt_104" && [ -z "$(guard_cat_104 "$mut_wt_104" "Fund nennt $main_val_104" "$WT_104")" ]; echo $?)" \
  "#104 AK104.17 (Mutation): ohne Haupt-Worktree-Ermittlung entgeht der Env-Wert der Prüfung"

# AK104.14: kein Git-Repo bzw. kein git → nur die übergebene Wurzel, ohne Fehler
PLAIN_104="$TMP_104/ohne-git"; mkdir -p "$PLAIN_104"
plain_val_104='plain-'; plain_val_104+='geheim-0042'
printf 'SERVICE_KEY=%s\n' "$plain_val_104" > "$PLAIN_104/.env"
plain_err_104="$(guard_cat_104 "$GUARD_104" "harmloser Text" "$PLAIN_104" 2>&1)"; plain_rc_104=$?
assert_true "$([ "$plain_rc_104" -eq 0 ] && [ -z "$plain_err_104" ] \
    && [ "$(guard_cat_104 "$GUARD_104" "nennt $plain_val_104" "$PLAIN_104")" = env-wert ]; echo $?)" \
  "#104 AK104.14: Wurzel ohne Git → nur ihre Env-Dateien, kein Fehler, keine Ablehnung allein deshalb"
NOGIT_BIN_104="$TMP_104/nogit-bin"; mkdir -p "$NOGIT_BIN_104"
for tool_104 in grep tr; do ln -s "$(command -v "$tool_104")" "$NOGIT_BIN_104/$tool_104"; done
BASH_104="$(command -v bash)"
nogit_out_104="$(PATH="$NOGIT_BIN_104" "$BASH_104" -c 'source "$0"; content_guard_check "harmloser Text" "$1"' "$GUARD_104" "$WT_104" 2>&1)"
nogit_rc_104=$?
assert_true "$([ "$nogit_rc_104" -eq 0 ] && [ -z "$nogit_out_104" ]; echo $?)" \
  "#104 AK104.14: git nicht ermittelbar → kein Fehler, keine Ablehnung"

# FS104.2: unlesbare Env-Datei im Haupt-Worktree → fail-closed
if [ "$(id -u)" != 0 ]; then
  chmod 000 "$MAIN_104/.env"
  assert_true "$([ "$(guard_cat_104 "$GUARD_104" "harmloser Text" "$WT_104")" = pruefung-fehlgeschlagen ]; echo $?)" \
    "#104 FS104.2: unlesbare .env im Haupt-Worktree → pruefung-fehlgeschlagen"
  chmod 600 "$MAIN_104/.env"
fi

# ── Seam create_factory_issue: Haupt-Worktree, einmaliger Hinweis, Herkunftsfelder (AK104.11–AK104.13, AK104.15) ──────
if [ "$HAS_YQ" -ne 1 ]; then
  skip_yq "#104: create_factory_issue (Hinweis, Herkunftsfelder, Haupt-Worktree)"
  test_group_finish; exit $?
fi
BIN_104="$TMP_104/bin"; mkdir -p "$BIN_104"
cat > "$BIN_104/gh" <<'GHEOF'
#!/bin/sh
echo "$*" >> "$GH_LOG"
case "$1 $2" in
  "pr view")      printf '%s\n' "${FAKE_PR_URL:-https://github.com/acme/app/pull/5}"; exit 0 ;;
  "issue list")   exit 0 ;;
  "issue create")
    while [ $# -gt 0 ]; do [ "$1" = --body ] && printf '%s' "$2" > "$GH_BODY"; shift; done
    echo "https://github.com/x/y/issues/321"; exit 0 ;;
esac
exit 0
GHEOF
chmod +x "$BIN_104/gh"
# cfi_104 <repo> [NAME=wert …] -- <args…> – create_factory_issue im Repo mit gh-Stub; setzt out_104, rc_104, ERR_104, LOG_104
cfi_104() {
  local repo="$1"; shift
  local -a extra=()
  while [ "$1" != -- ]; do extra+=("$1"); shift; done; shift
  LOG_104="$TMP_104/gh.log"; BODY_104="$TMP_104/gh.body"; ERR_104="$TMP_104/cfi.err"; : > "$LOG_104"; rm -f "$BODY_104"
  out_104="$(cd "$repo" && env -u REPO -u FACTORY_REPO -u FACTORY_DIR -u FACTORY_TASK_ID -u GITHUB_REPOSITORY \
    PATH="$BIN_104:$PATH" GH_LOG="$LOG_104" GH_BODY="$BODY_104" ${extra[@]+"${extra[@]}"} \
    bash -c 'source "$0"; create_factory_issue "$@"' "$CRI_104" "$@" 2>"$ERR_104")"; rc_104=$?
}
hint_count_104() { grep -c 'Env-Abgleich entfällt' "$ERR_104"; }

# AK104.12/AK104.15 über den Seam: Ablehnung mit Exit 3, nichts gesendet, Wert nie ausgegeben
cfi_104 "$WT_104" -- "Fund" "Verbindung mit $main_val_104 scheitert" enhancement
assert_true "$([ "$rc_104" -eq 3 ] && [ -z "$out_104" ] && [ ! -s "$LOG_104" ] && grep -qF env-wert "$ERR_104"; echo $?)" \
  "#104 AK104.12: create_factory_issue im Worktree lehnt Env-Wert des Haupt-Worktrees ab (Exit 3, kein gh-Aufruf)"
assert_true "$(! grep -qF -- "$main_val_104" "$ERR_104"; echo $?)" "#104 AK104.15: der Env-Wert des Haupt-Worktrees steht nie auf stderr"
assert_true "$([ "$(hint_count_104)" = 0 ]; echo $?)" "#104 AK104.13: mit Env-Datei im Haupt-Worktree kein Hinweis"

# Konsument (factory.lock) ohne jede Env-Datei: Herkunftsfelder rufen die Prüfung dreimal zusätzlich – Hinweis genau einmal
CONS_104="$TMP_104/konsument"; mkdir -p "$CONS_104/tasks"
git -C "$CONS_104" init -q -b main 2>/dev/null || { git -C "$CONS_104" init -q && git -C "$CONS_104" checkout -q -b main; }
git -C "$CONS_104" config user.email t@example.invalid; git -C "$CONS_104" config user.name t
git -C "$CONS_104" remote add origin git@github.com:acme/app.git
printf 'upstream:\n  repo: nothra/dev-factory\n' > "$CONS_104/factory.defaults.yml"
printf '{"schema":1}\n' > "$CONS_104/factory.lock"
printf '# Task 77: probe\n' > "$CONS_104/tasks/task-77-probe.md"
git -C "$CONS_104" add -A && git -C "$CONS_104" commit -q -m init && git -C "$CONS_104" checkout -q -b feature/77-probe
cfi_104 "$CONS_104" -- "Fund ohne Env" "B" enhancement
assert_true "$([ "$rc_104" -eq 0 ] && [ "$out_104" = 321 ] && [ "$(hint_count_104)" = 1 ]; echo $?)" \
  "#104 AK104.13: keine Env-Datei → genau ein Hinweis auf stderr je Aufruf, Anlage läuft weiter (Exit 0)"
printf 'API_TOKEN=nur-ein-platzhalter\n' > "$CONS_104/.env.example"
cfi_104 "$CONS_104" -- "Fund nur mit Platzhalter" "B" enhancement
assert_true "$([ "$rc_104" -eq 0 ] && [ "$(hint_count_104)" = 1 ]; echo $?)" "#104 AK104.13: Platzhalter-Datei (.env.example) zählt nicht → Hinweis"
rm -f "$CONS_104/.env.example"

# AK104.11: Herkunftsfelder treffen präzise Formate bzw. die Seam-Regel → `unbekannt`, stderr nennt Feld und Kategorie
cfi_104 "$CONS_104" "REPO=acme/$gh_val_104" "FAKE_PR_URL=https://github.com/acme/app/pull/5?token=geheimwert-99" -- "Fund" "B" enhancement
assert_true "$([ "$rc_104" -eq 0 ] && [ "$(head -n1 "$BODY_104" 2>/dev/null)" = 'Herkunft: unbekannt · Task 77 · unbekannt' ]; echo $?)" \
  "#104 AK104.11: Projekt-Slug mit Token und PR-Link mit token= stehen als 'unbekannt' im Herkunftsblock"
assert_true "$(grep -qF "Herkunftsfeld 'Projekt'" "$ERR_104" && grep -qF "Herkunftsfeld 'PR'" "$ERR_104" && grep -qF credential "$ERR_104" \
    && ! grep -qF -- "$gh_val_104" "$ERR_104"; echo $?)" "#104 AK104.11: stderr nennt Feld und Kategorie, nie den Treffer"
cfi_104 "$CONS_104" -- "Fund mit PR" "B" enhancement
assert_true "$([ "$rc_104" -eq 0 ] && ! grep -qF 'Herkunftsfeld' "$ERR_104"; echo $?)" \
  "#104 AK104.11: normaler PR-Link https://github.com/<owner>/<repo>/pull/<n> wird nicht abgelehnt"

test_group_finish; exit $?
