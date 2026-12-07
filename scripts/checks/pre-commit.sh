#!/usr/bin/env bash
# pre-commit.sh – Quality Gate vor jedem Commit
#
# Wird ausgeführt: git commit (über .git/hooks/pre-commit)
# Blockiert den Commit wenn ein Check fehlschlägt.
#
# Lint-Befehl: factory.config.yml → commands.lint (Env FACTORY_LINT_COMMAND hat Vorrang).
# Projekteigene Checks: ausführbare Skripte in scripts/project/checks/pre-commit.d/.

set -euo pipefail

FACTORY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# shellcheck source=../lib/gate-config.sh
source "$FACTORY_DIR/scripts/lib/gate-config.sh"
# shellcheck source=../lib/content-guard.sh
source "$FACTORY_DIR/scripts/lib/content-guard.sh"

echo ""
echo -e "${YELLOW}Pre-Commit Checks...${NC}"

FAILED=0

# Staged-Diff einmal lesen und per Here-String prüfen, nie `git diff --cached | grep -q …`: grep -q endet beim ersten
# Treffer, git stirbt bei großem Diff an SIGPIPE, pipefail macht die if-Bedingung falsch → Check grün trotz Treffer
# (Factory-Issue #70, bash-gotchas §3). Fail-closed: ist der Diff nicht lesbar, prüft kein Check auf leerer Eingabe.
#
# Unveränderte übernommene Dateien bleiben aus dem Inhalts-Scan, sonst blockiert schon der erste Commit eines neuen
# Projekts an Mustern in der Factory-Doku (Factory-Issue #92, Factory-ADR-063 E59). „Unverändert" heißt: Index-Blob =
# Blob des Arbeitsbaums und SHA-256 des Arbeitsbaums = Hash aus dem gestagten factory.lock. Maßgeblich ist das Lock im
# Index, weil committet wird, was gestaged ist; ein nur im Arbeitsbaum nachgezogener Hash nimmt nichts aus dem Scan.
# Check 5a (Integrität) prüft davon unabhängig den Arbeitsbaum gegen dessen Lock. Verglichen wird über Blob-IDs statt
# `git diff --name-only`: kein Pfad-Quoting (core.quotePath), kein assume-unchanged. Ohne gestagtes Lock gibt es keine
# Ausnahme; scheitert ein Schritt, wird alles gescannt (strenger, nie lockerer).
# Das gestagte Lock ist ungeprüft (erst die CI-Stufe von factory-integrity vergleicht es mit dem Release-Manifest). Nennt es
# einen Pfad in einem Projektbereich oder an einer Anpassungsstelle, gibt es keine Ausnahme (Rückgabe 3, voller Scan):
# sonst führte ein von Hand eingetragener Hash eine Projektdatei am Credential-Check vorbei (Security-Review #92, AK92.15).
# Rückgabe: 0 Pfade auf stdout (evtl. keine), 1 Lock nicht auswertbar, 3 Lock nennt geschützte Pfade.
locked_unchanged_paths() {
  local lock="$LOCK_SCAN_DIR/factory.lock" findings
  git -C "$FACTORY_DIR" cat-file -e :factory.lock 2>/dev/null || return 0
  git -C "$FACTORY_DIR" show :factory.lock > "$lock" || return 1
  # shellcheck source=../lib/factory-lock.sh
  source "$FACTORY_DIR/scripts/lib/factory-lock.sh" 2>/dev/null || return 1
  fl_validate_manifest "$lock" 2>/dev/null || return 1   # schließt Steuerzeichen in Lock-Pfaden aus: zeilenweise sicher
  findings="$(fl_protected_findings "$lock" 2>/dev/null)" || return 1
  [ -z "$findings" ] || return 3
  fl_manifest_tsv "$lock" > "$LOCK_SCAN_DIR/lock.tsv" || return 1
  index_blobs > "$LOCK_SCAN_DIR/index.tsv" || return 1
  cut -f2 "$LOCK_SCAN_DIR/lock.tsv" | regular_files > "$LOCK_SCAN_DIR/paths" || return 1
  [ -s "$LOCK_SCAN_DIR/paths" ] || return 0
  worktree_blobs > "$LOCK_SCAN_DIR/worktree.tsv" || return 1
  fl_hash_paths "$FACTORY_DIR" < "$LOCK_SCAN_DIR/paths" > "$LOCK_SCAN_DIR/actual.tsv" || return 1
  # Ein Pfad bleibt aus dem Scan, wenn Index-Blob = Arbeitsbaum-Blob (index.tsv, worktree.tsv) und Arbeitsbaum-Hash
  # (actual.tsv) = Lock-Hash (lock.tsv); die Dateien stehen in dieser Reihenfolge als ARGV[1..4].
  awk -F'\t' 'FILENAME == ARGV[1] { lock[$2] = $1; next }
              FILENAME == ARGV[2] { index_blob[$2] = $1; next }
              FILENAME == ARGV[3] { if (index_blob[$2] != "" && index_blob[$2] == $1) same_blob[$2] = 1; next }
              ($2 in same_blob) && lock[$2] == $1 { print $2 }' \
    "$LOCK_SCAN_DIR/lock.tsv" "$LOCK_SCAN_DIR/index.tsv" "$LOCK_SCAN_DIR/worktree.tsv" "$LOCK_SCAN_DIR/actual.tsv"
}
# worktree_blobs – „<blob>\t<pfad>" je Pfad aus $LOCK_SCAN_DIR/paths, aus den Rohbytes des Arbeitsbaums.
# --no-filters: der Lock-Hash gilt den Rohbytes; ein Clean-Filter dürfte den Vergleich nicht passend machen.
worktree_blobs() {
  (cd "$FACTORY_DIR" && git hash-object --no-filters --stdin-paths < "$LOCK_SCAN_DIR/paths") | paste - "$LOCK_SCAN_DIR/paths"
}
# index_blobs – „<blob>\t<pfad>" je Index-Eintrag der Stufe 0, NUL-getrennt gelesen; Pfade mit Zeilenumbruch oder Tab
# fallen weg (sie können kein gültiger Lock-Pfad sein; ein Tab würde im awk den Eintrag eines Lock-Pfads überschreiben).
index_blobs() {
  local entry meta path
  git -C "$FACTORY_DIR" ls-files -s -z > "$LOCK_SCAN_DIR/index.z" || return 1
  while IFS= read -r -d '' entry; do
    meta="${entry%%$'\t'*}"; path="${entry#*$'\t'}"
    case "$path" in *$'\n'* | *$'\t'*) continue ;; esac
    [ "${meta##* }" = 0 ] || continue
    meta="${meta#* }"
    printf '%s\t%s\n' "${meta%% *}" "$path"
  done < "$LOCK_SCAN_DIR/index.z"
}
# regular_files – liest Pfade (stdin) und gibt die aus, die im Arbeitsbaum als Datei existieren. Ein Symlink auf eine
# Datei kommt mit durch; sein Index-Blob (Link-Text) passt nie zum Arbeitsbaum-Blob (Zielinhalt) → er wird gescannt.
regular_files() {
  local p
  while IFS= read -r p; do
    if [ -f "$FACTORY_DIR/$p" ]; then printf '%s\n' "$p"; fi
  done
}
LOCK_SCAN_DIR="$(mktemp -d)"
trap 'rm -rf "$LOCK_SCAN_DIR"' EXIT
LOCKED_UNCHANGED_EXCLUDES=()
LOCK_RC=0
LOCKED_UNCHANGED="$(locked_unchanged_paths)" || LOCK_RC=$?   # `|| …`: set -e bricht sonst bei Rückgabe ≠ 0 ab
case $LOCK_RC in
  0)
    while IFS= read -r locked_path; do
      [ -z "$locked_path" ] || LOCKED_UNCHANGED_EXCLUDES+=(":(top,exclude,literal)$locked_path")
    done <<< "$LOCKED_UNCHANGED" ;;
  3) echo -e "  ${YELLOW}⚠${NC} factory.lock im Index nennt geschützte Pfade (Projektbereich/Anpassungsstelle) – keine Ausnahme, voller Scan" ;;
  *) echo -e "  ${YELLOW}⚠${NC} Ausnahme für übernommene Dateien nicht anwendbar (factory.lock im Index nicht auswertbar) – voller Scan" ;;
esac
# Die Ausnahme ist nie still (AK92.15): Anzahl nennen und warnen, wenn sie sich auf ein gegenüber HEAD neues oder
# geändertes Lock stützt – dieses Lock prüft erst die CI-Stufe von factory-integrity gegen das Release-Manifest.
if [ "${#LOCKED_UNCHANGED_EXCLUDES[@]}" -gt 0 ]; then
  echo -e "  ${YELLOW}→${NC} ${#LOCKED_UNCHANGED_EXCLUDES[@]} unveränderte übernommene Dateien vom Inhalts-Scan ausgenommen (factory.lock)"
  if ! git -C "$FACTORY_DIR" diff --cached --quiet HEAD -- factory.lock 2>/dev/null; then
    echo -e "  ${YELLOW}⚠${NC} factory.lock gegenüber HEAD neu oder geändert – die Ausnahme stützt sich auf ein lokal ungeprüftes Lock; CI-Stufe factory-integrity prüft es gegen das Release-Manifest"
  fi
fi
if ! STAGED_DIFF="$(git diff --cached -- ':(top)' ${LOCKED_UNCHANGED_EXCLUDES[@]+"${LOCKED_UNCHANGED_EXCLUDES[@]}"})"; then
  echo -e "  ${RED}✗${NC} Staged-Diff nicht lesbar (git diff --cached) – commit blockiert"
  exit 1
fi

# diff_check <grep-option> <muster> [diff] – Treffer im Staged-Diff (oder im übergebenen Diff)? Status 0 = Treffer,
# 1 = kein Treffer, 2 = Prüfung gescheitert. `grep -c` statt `-q`: nur ein sauberes „0" mit Exit 1 ist „kein Treffer".
# Ein grep-Fehler (Exit > 1) oder eine gescheiterte Here-String-Umleitung (bash kann die Temp-Datei nicht anlegen,
# Status 1 ohne Ausgabe) ist kein „✓", sondern blockiert (fail-closed, Factory-Issue #70 AK10).
diff_check() {
  local count rc=0
  count="$(grep -c "$1" "$2" <<< "${3-$STAGED_DIFF}")" || rc=$?
  if [ "$rc" -eq 0 ]; then return 0; fi
  if [ "$rc" -eq 1 ] && [ "$count" = "0" ]; then return 1; fi
  return 2
}

# check_not_runnable <check> – eigene Meldung, wenn diff_check Status 2 liefert; blockiert den Commit.
check_not_runnable() {
  echo -e "  ${RED}✗${NC} $1: Prüfung nicht ausführbar (grep fehlgeschlagen) – commit blockiert"
  FAILED=1
}

# ─── Check 1: Keine ungelösten Merge-Konflikte ───────────────────────────────
check_rc=0; diff_check -E "^[+](<<<<<<<|=======|>>>>>>>)" || check_rc=$?
if [ "$check_rc" -eq 0 ]; then
  echo -e "  ${RED}✗${NC} Ungelöste Merge-Konflikte gefunden"
  FAILED=1
elif [ "$check_rc" -eq 1 ]; then
  echo -e "  ${GREEN}✓${NC} Keine Merge-Konflikte"
else
  check_not_runnable "Merge-Konflikte"
fi

# ─── Check 2: Keine Debug-Statements ─────────────────────────────────────────
# Semikolon als Zeichenklasse `[;]`: gleiche Regex, aber die Zeile trifft sich als geänderte Diff-Zeile nicht selbst.
check_rc=0; diff_check -E "^\+.*(console\.log|System\.out\.print|debugger[;]|binding\.pry|pdb\.set_trace)" || check_rc=$?
if [ "$check_rc" -eq 0 ]; then
  echo -e "  ${RED}✗${NC} Debug-Statements gefunden (console.log / System.out.print / debugger)"
  echo -e "     Bitte vor dem Commit entfernen"
  FAILED=1
elif [ "$check_rc" -eq 1 ]; then
  echo -e "  ${GREEN}✓${NC} Keine Debug-Statements"
else
  check_not_runnable "Debug-Statements"
fi

# ─── Check 3: Keine TODO ohne Ticket-Referenz ────────────────────────────────
if awk '/^\+.*TODO/ && !/#[0-9]/ {f=1} END{exit !f}' <<< "$STAGED_DIFF"; then
  echo -e "  ${YELLOW}⚠${NC}  TODO ohne Ticket-Referenz gefunden"
  echo -e "     Format: // TODO #123 oder // TODO(username): mit Ticket"
  # Nur Warnung, kein Block
fi

# ─── Check 4: Keine Secrets/Keys hardkodiert ─────────────────────────────────
# Muster aus scripts/lib/content-guard.sh – dieselbe Quelle wie die Inhaltsprüfung des Fund-Seams (Factory-ADR-063 E46/E60).
# Geprüft wird eine Kopie des Diffs mit Leerzeichen hinter dem führenden `+` (`+X` → `+ X`): `^\+` verbraucht das `+`, die
# linke Grenze der Token-Formate braucht aber ein Zeichen vor einem Token in Spalte 1 (kein Lookbehind in ERE, E66).
# `LC_ALL=C`: die Aufbereitung ist bytebasiert, ungültige UTF-8-Bytes (Latin-1-Dateien) dürfen sed nie scheitern lassen –
# ein Abbruch blockierte den Commit (check_rc=2).
check_rc=0
if CREDENTIAL_SCAN_DIFF="$(LC_ALL=C sed 's/^+/+ /' <<< "$STAGED_DIFF")"; then
  diff_check -iE "^\+.*${CONTENT_GUARD_CREDENTIAL_RE}" "$CREDENTIAL_SCAN_DIFF" || check_rc=$?
else
  check_rc=2
fi
if [ "$check_rc" -eq 0 ]; then
  echo -e "  ${RED}✗${NC} Mögliche hardkodierte Credentials gefunden"
  echo -e "     Bitte prüfen und ggf. durch Environment-Variablen ersetzen"
  FAILED=1
elif [ "$check_rc" -eq 1 ]; then
  echo -e "  ${GREEN}✓${NC} Keine offensichtlichen Credentials"
else
  check_not_runnable "Credentials"
fi

# ─── Check 5: Linting ────────────────────────────────────────────────────────
# Kommando aus factory.config.yml (commands.lint) bzw. FACTORY_LINT_COMMAND – kein
# stiller Default: fehlt beides, blockiert das Gate und nennt den Schlüssel.
if LINT_COMMAND="$(gate_command lint required)"; then
  echo -e "  ${YELLOW}→${NC} Lint: $LINT_COMMAND"
  if eval "$LINT_COMMAND" > /dev/null 2>&1; then
    echo -e "  ${GREEN}✓${NC} Lint bestanden"
  else
    echo -e "  ${RED}✗${NC} Lint fehlgeschlagen – commit blockiert"
    echo -e "     Ausführen für Details: $LINT_COMMAND"
    FAILED=1
  fi
else
  echo -e "  ${RED}✗${NC} Lint: Kommando nicht konfiguriert – commit blockiert (commands.lint)"
  FAILED=1
fi

# ─── Check 5a: Übernommene Factory-Dateien unverändert ───────────────────────
# Lokale Stufe des Integritäts-Gates (offline, Factory-ADR-063 E8): Hashes aus factory.lock + zusammengesetzte
# Dateien == Fragmente. Im Factory-Repo (kein factory.lock) ein No-op; die CI-Stufe prüft zusätzlich das Manifest.
INTEGRITY_CHECK="$FACTORY_DIR/scripts/checks/factory-integrity-check.sh"
if [ -f "$INTEGRITY_CHECK" ]; then
  if INTEGRITY_OUTPUT="$(FACTORY_DIR="$FACTORY_DIR" bash "$INTEGRITY_CHECK" 2>&1)"; then
    echo -e "  ${GREEN}✓${NC} Factory-Integrität (übernommene Dateien)"
  else
    echo -e "  ${RED}✗${NC} Übernommene Factory-Dateien geändert – commit blockiert"
    echo "$INTEGRITY_OUTPUT" | sed 's/^/     /'
    FAILED=1
  fi
else
  echo -e "  ${YELLOW}⚠${NC}  Integritäts-Check fehlt ($INTEGRITY_CHECK) – übersprungen"
fi

# ─── Check 6: Projekt-Erweiterungspunkt ──────────────────────────────────────
# Ausführbare Skripte aus scripts/project/checks/pre-commit.d/ (lexikalisch). Fehlendes
# oder leeres Verzeichnis ist kein Fehler; Fehlschlag oder fehlendes Ausführbar-Bit blockiert.
run_project_checks "$FACTORY_DIR/scripts/project/checks/pre-commit.d" || FAILED=1

# ─── Ergebnis ────────────────────────────────────────────────────────────────
echo ""
if [ "$FAILED" -eq 1 ]; then
  echo -e "${RED}Pre-Commit fehlgeschlagen. Commit blockiert.${NC}"
  exit 1
else
  echo -e "${GREEN}Pre-Commit bestanden.${NC}"
  exit 0
fi
