#!/usr/bin/env bash
# factory-lock-157-tests.sh – Testgruppe Factory-Issue #157: vertraulicher Meldeweg für Schwachstellen der Factory
# (Factory-ADR-043, Nachtrag 2026-12-28) – Drift-Guard über git-workflow.md, die Skills und das Ignore-Fragment.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-157-tests.sh
# Liest nur Dateien der Seite `factory`; Mutationen laufen auf Kopien im Temp-Verzeichnis. SECURITY.md gehört dem Repo
# und wird deshalb nur in der Projekt-Suite geprüft.

set -uo pipefail

TESTS_DIR_157="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_157 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_157/lib/$lib_157.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_157.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_157="$(cd "$TESTS_DIR_157/../../.." && pwd)"
GITWF_157="$FACTORY_ROOT_157/docs/factory/guidelines/git-workflow.md"
ADR_157="$FACTORY_ROOT_157/docs/factory/adr/043-schwelle-fuer-autonome-issue-anlage.md"
IGNORE_157="$FACTORY_ROOT_157/docs/factory/gitignore.factory"
SETTINGS_157="$FACTORY_ROOT_157/.claude/settings.factory.json"

echo ""
echo "Factory-Issue #157: vertraulicher Meldeweg für Schwachstellen der Factory:"

TMP_157="$(mktemp -d)"
test_group_trap "$TMP_157"

NOTE_157='Vertraulicher Fund: bitte vor dem Entfernen des Worktrees melden.'

# whole_157 <datei> – ganze Datei geflacht
whole_157() { flat_286 "$1"; }
# rule_section_157 <datei> – Abschnitt „Fund-Ablage" bis zur nächsten Überschrift, geflacht; leer, wenn er fehlt
rule_section_157() {
  awk '/^###? / { on = ($0 == "### Fund-Ablage: Factory oder Projekt") } on' "$1" | tr '\n' ' ' | tr -s ' '
}
# without_block_157 <datei> <zeilen-anfang> – Datei ohne den Block, der so beginnt: Er endet vor der nächsten Leerzeile,
# dem nächsten Aufzählungspunkt, der nächsten Tabellenzeile oder dem nächsten fett beginnenden Absatz
without_block_157() {
  head="$2" awk '
    skip && (/^$/ || /^- / || /^\|/ || /^\*\*/) { skip = 0 }
    index($0, ENVIRON["head"]) == 1 { skip = 1 }
    !skip' "$1"
}

# missing_157 <text> <aussage>… – je fehlender Aussage eine Zeile; leer = vollständig
missing_157() {
  local text="$1" statement
  shift
  for statement in "$@"; do
    grep_in "$text" -qF -- "$statement" || printf '%s\n' "$statement"
  done
}

# assert_guarded_157 <beschreibung> <abschnitts-funktion> <zeilen-anfang> <aussage>…
# Realstand vollständig; ohne den Block fehlt jede Aussage (keine wird anderswo im Abschnitt zufällig erfüllt)
assert_guarded_157() {
  local desc="$1" section="$2" head="$3" missing mutant="$TMP_157/mutant.md"
  shift 3
  missing="$(missing_157 "$("$section" "$GITWF_157")" "$@")"
  assert_true "$([ -z "$missing" ]; echo $?)" "$desc vollständig${missing:+ – fehlt: ${missing//$'\n'/ | }}"
  without_block_157 "$GITWF_157" "$head" > "$mutant"
  missing="$(missing_157 "$("$section" "$mutant")" "$@")"
  assert_true "$([ -n "$("$section" "$mutant")" ] && [ "$missing" = "$(printf '%s\n' "$@")" ]; echo $?)" \
    "$desc (Mutation): Block entfernt → jede Aussage wird als fehlend gemeldet"
}

# ── AK157.3/AK157.4 · Schwelle und Zweifelsregel ─────────────────────────────────────────────────────────────────────
assert_guarded_157 "#157 AK157.3: Schwellen-Zeile trennt Factory- und Projekt-Fund" whole_157 '| Echtes Sicherheitsrisiko' \
  'Factory-Fund: vertraulicher Weg, nie Issue' \
  'Projekt-Fund: Issue über den Seam (Aspekt-Label `security`)'
assert_guarded_157 "#157 AK157.4: Zweifelsregel" whole_157 '**Zweifelsregel:**' \
  'im Zweifel Issue' \
  'Ist unklar, ob eine Schwachstelle der Factory ausnutzbar ist' \
  '„im Zweifel vertraulich"'

# ── AK157.5–AK157.7, FS157.1–FS157.3 · Fund-Ablage ───────────────────────────────────────────────────────────────────
assert_guarded_157 "#157 AK157.5: Zeile der Ziel-Tabelle" rule_section_157 '| ausnutzbare Schwachstelle' \
  '| ausnutzbare Schwachstelle, auch unklar | vertraulicher Weg | vertraulicher Weg |'
assert_guarded_157 "#157 AK157.5: Geltung des vertraulichen Wegs" rule_section_157 '**Vertraulicher Weg' \
  'gilt im Konsumenten und im Eigenbetrieb für jeden Fund an einer Datei der Seite `factory`' \
  'echtes oder mögliches Sicherheitsrisiko' \
  'nicht im aktuellen PR behoben'
assert_guarded_157 "#157 AK157.5: verbotene Ablagen" rule_section_157 '- **Nichts öffentlich ablegen' \
  '`create_factory_issue`, `create_issue_idempotent`, ein Eintrag in `kleinfunde.md` und eine Lesson sind verboten' \
  'legt nichts auf GitHub an'
assert_guarded_157 "#157 AK157.6: Details nur lokal" rule_section_157 '- **Details nur lokal' \
  'in `logs/vertraulich-<task-id>.md`' \
  'weitere Funde werden angehängt' \
  '`logs/` ist von Git ignoriert, auch im Konsumenten'
assert_guarded_157 "#157 AK157.7: neutraler Vermerk" rule_section_157 '- **Neutraler Vermerk' \
  'Report, Task-Datei, Commit-Message und PR-Text' \
  'ohne Datei, Kategorie, Angriffsweg oder Auswirkung' \
  "\`$NOTE_157\`" \
  'ist keine Checkbox'
assert_guarded_157 "#157 AK157.5: Meldeweg" rule_section_157 '- **Melden tut der Mensch' \
  'im Repo `upstream.repo`' \
  '„Security" → „Report a vulnerability"'
assert_guarded_157 "#157 FS157.1: Kanal nicht aktiv" rule_section_157 '- **Kein „Report a vulnerability"' \
  'die Maintainer ohne Details um einen vertraulichen Kanal' \
  'ein Issue mit Details bleibt verboten'
assert_guarded_157 "#157 FS157.2: lokale Ablage scheitert" rule_section_157 '- **Lokale Ablage scheitert' \
  'nur in der Ausgabe an den Menschen' \
  'den Vermerk trotzdem setzen' \
  'nichts öffentlich ablegen'
assert_guarded_157 "#157 FS157.3: Stage 3" rule_section_157 '- **`FACTORY_STAGE=3`' \
  'keine Rückfrage und kein Interrupt' \
  'die übrigen Schritte laufen weiter'

assert_true "$(! grep_in "$NOTE_157" -qE '^[[:space:]]*- \[[ xX]?\]'; echo $?)" "#157 AK157.7: der Vermerk ist keine Checkbox-Zeile"

# ── AK157.6 · die lokale Ablage ist auch im Konsumenten ignoriert ────────────────────────────────────────────────────
# tracked_after_add_157 <ignore-datei> – Dateiliste eines frischen Repos nach `git add -A` mit nur diesem Ignore-Fragment
tracked_after_add_157() {
  local repo
  repo="$(mktemp -d "$TMP_157/repo.XXXXXX")"
  git -C "$repo" init -q
  cp "$1" "$repo/.gitignore"
  mkdir "$repo/logs"
  echo detail > "$repo/logs/vertraulich-1.md"
  git -C "$repo" -c core.excludesFile=/dev/null add -A
  git -C "$repo" ls-files
}
tracked_157="$(tracked_after_add_157 "$IGNORE_157")"
assert_true "$([ "$tracked_157" = ".gitignore" ]; echo $?)" \
  "#157 AK157.6: git add -A nimmt logs/vertraulich-<task-id>.md mit dem ausgelieferten Ignore-Fragment nicht auf"
grep -vxF 'logs/' "$IGNORE_157" > "$TMP_157/ignore-ohne-logs"
assert_contains_286 "$(tracked_after_add_157 "$TMP_157/ignore-ohne-logs")" 'logs/vertraulich-1.md' \
  "#157 AK157.6 (Mutation): ohne 'logs/' im Fragment würde die Datei aufgenommen"

# ── FS157.3 · Stage 3 darf die lokale Datei schreiben ────────────────────────────────────────────────────────────────
# `Edit(*.md)` gilt ohne Schrägstrich in jeder Verzeichnistiefe, also auch für logs/
assert_contains_286 "$(cat "$SETTINGS_157")" '"Edit(*.md)"' "#157 FS157.3: die ausgelieferten Settings erlauben das Schreiben von logs/*.md"

# ── AK157.8 · Skills ohne Widerspruch ────────────────────────────────────────────────────────────────────────────────
# skill_verdict_157 <datei> <aussage> – 0, wenn die lesbare Datei die Aussage trägt
skill_verdict_157() { [ -r "$1" ] && grep_in "$(flat_286 "$1")" -qF -- "$2"; }
# assert_skill_157 <skill> <aussage> <beschreibung>
assert_skill_157() {
  local file="$FACTORY_ROOT_157/.claude/commands/$1.md" mutant="$TMP_157/skill.md"
  skill_verdict_157 "$file" "$2"
  assert_true "$?" "#157 AK157.8: /$1 $3"
  flat_286 "$file" | part="$2" awk '{ while ((i = index($0, ENVIRON["part"])) > 0) $0 = substr($0, 1, i - 1) substr($0, i + length(ENVIRON["part"])); print }' > "$mutant"
  assert_true "$(! skill_verdict_157 "$mutant" "$2"; echo $?)" "#157 AK157.8 (Mutation): /$1 ohne die Stelle → Guard rot"
}
for sk_157 in security-review review codify; do
  assert_skill_157 "$sk_157" 'Ein Sicherheitsrisiko **der Factory** folgt keinem der beiden Schritte' \
    'nimmt Factory-Sicherheitsrisiken von Schritt A und B aus'
  assert_skill_157 "$sk_157" '„Vertraulicher Weg"' 'verweist auf den vertraulichen Weg'
  assert_skill_157 "$sk_157" 'nur als dessen neutraler Vermerk' 'hält den Fund aus seinem Report heraus'
done

# repeats_rule_157 <datei> – 0, wenn die Datei die Regel wörtlich wiederholt; eine fehlende Datei zählt als Verstoß
repeats_rule_157() {
  local text statement
  [ -r "$1" ] || return 0
  text="$(flat_286 "$1")"
  for statement in 'logs/vertraulich-' "$NOTE_157" 'Report a vulnerability' 'im Zweifel vertraulich'; do
    grep_in "$text" -qF -- "$statement" && return 0
  done
  return 1
}
for sk_157 in review security-review test refactor codify; do
  assert_true "$(! repeats_rule_157 "$FACTORY_ROOT_157/.claude/commands/$sk_157.md"; echo $?)" "#157 AK157.8: /$sk_157 wiederholt die Regel nicht"
done
printf 'Details nach logs/vertraulich-1.md schreiben.\n' > "$TMP_157/skill.md"
assert_true "$(repeats_rule_157 "$TMP_157/skill.md"; echo $?)" "#157 AK157.8 (Mutation): Regel in einem Skill wiederholt → Guard rot"
assert_true "$(repeats_rule_157 "$TMP_157/fehlt.md"; echo $?)" "#157 AK157.8: fehlende Skill-Datei zählt als Verstoß (fail-closed)"

# ── AK157.9 · Nachtrag in Factory-ADR-043 ────────────────────────────────────────────────────────────────────────────
adr_flat_157="$(flat_286 "$ADR_157")"
for frag_157 in '## Nachtrag 2026-12-28 · Vertraulicher Meldeweg' '**6 · Meldeweg ist GitHub Private Vulnerability Reporting**' \
    '**7 · Der Skill übergibt, der Mensch meldet.**' '**8 · Geltung und Zweifelsregel.**' '**9 · Hinweis statt Blockade.**' \
    'Skill legt den Bericht über die GitHub-API an' 'Nur Funde aus Konsumenten' 'Im Zweifel Issue auch für Factory-Schwachstellen' \
    'Merge-Blockade bis zur Meldung'; do
  assert_contains_286 "$adr_flat_157" "$frag_157" "#157 AK157.9: ADR-043-Nachtrag hält '$frag_157' fest"
done

test_group_finish; exit $?
