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

# rule_section_157 <datei> – Abschnitt „Fund-Ablage", geflacht
rule_section_157() { fund_rule_section "$1" | tr '\n' ' ' | tr -s ' '; }
# without_block_157 <datei> <zeilen-anfang> – Datei ohne den Block, der so beginnt: Er endet vor der nächsten Leerzeile,
# dem nächsten Aufzählungspunkt, der nächsten Tabellenzeile oder dem nächsten fett beginnenden Absatz
without_block_157() {
  head="$2" awk '
    skip && (/^$/ || /^- / || /^\|/ || /^\*\*/) { skip = 0 }
    index($0, ENVIRON["head"]) == 1 { skip = 1 }
    !skip' "$1"
}

# ── AK157.3/AK157.4 · Schwelle und Zweifelsregel ─────────────────────────────────────────────────────────────────────
assert_guarded "#157 AK157.3: Schwellen-Zeile trennt Factory- und Projekt-Fund" "$GITWF_157" flat_286 without_block_157 '| Echtes Sicherheitsrisiko' \
  'Factory-Fund: vertraulicher Weg, nie Issue' \
  'Projekt-Fund: Issue über den Seam (Aspekt-Label `security`)'
assert_guarded "#157 AK157.4: Zweifelsregel" "$GITWF_157" flat_286 without_block_157 '**Zweifelsregel:**' \
  'im Zweifel Issue'
assert_guarded "#157 AK157.4: Ausnahme zur Zweifelsregel" "$GITWF_157" flat_286 without_block_157 '**Ausnahme zur Zweifelsregel' \
  'Ist unklar, ob eine Schwachstelle der Factory ausnutzbar ist' \
  '„im Zweifel vertraulich"' \
  'Klar nicht ausnutzbare Härtungen bleiben Issues'

# ── AK157.5–AK157.7, FS157.1–FS157.3 · Fund-Ablage ───────────────────────────────────────────────────────────────────
assert_guarded "#157 AK157.5: Zeile der Ziel-Tabelle" "$GITWF_157" rule_section_157 without_block_157 '| echtes oder mögliches Sicherheitsrisiko' \
  '| echtes oder mögliches Sicherheitsrisiko | vertraulicher Weg | vertraulicher Weg | wie oberhalb der Schwelle |'
# Ohne diese Verweise widersprächen Regel 1 und der Konsumenten-Absatz dem vertraulichen Weg
assert_guarded "#157 AK157.5: Regel 1 verweist auf die Ausnahme" "$GITWF_157" rule_section_157 without_block_157 '1. **Seite bestimmen:**' \
  'entscheidet die zuerst genannte (Ausnahme: „Vertraulicher Weg" unten)'
assert_guarded "#157 AK157.5: Konsumenten-Absatz verweist auf die Ausnahme" "$GITWF_157" rule_section_157 without_paragraph 'Im Konsumenten ist jede Datei' \
  'er wird Issue im Factory-Repo (Ausnahme: „Vertraulicher Weg" unten)'
assert_guarded "#157 AK157.5: Geltung des vertraulichen Wegs" "$GITWF_157" rule_section_157 without_block_157 '**Vertraulicher Weg' \
  'gilt im Konsumenten und im Eigenbetrieb für jeden Factory-Fund' \
  'Abweichend von Regel 1 genügt bei mehreren Dateien eine der Seite `factory`' \
  'Das Factory-Repo ist öffentlich, ebenso jeder committete Report' \
  'der ein echtes oder mögliches Sicherheitsrisiko ist' \
  'nicht im aktuellen PR behoben'
assert_guarded "#157 AK157.5: verbotene Ablagen" "$GITWF_157" rule_section_157 without_block_157 '- **Nichts öffentlich ablegen' \
  '`create_factory_issue`, `create_issue_idempotent`, ein Eintrag in `kleinfunde.md` und eine Lesson sind verboten' \
  'legt nichts auf GitHub an'
assert_guarded "#157 AK157.6: Details nur lokal" "$GITWF_157" rule_section_157 without_block_157 '- **Details nur lokal' \
  'in `logs/vertraulich-<task-id>.md`' \
  'weitere Funde werden angehängt' \
  '`logs/` ist von Git ignoriert, auch im Konsumenten' \
  'Art, betroffene Datei und Factory-Version, Schritte zum Reproduzieren und mögliche Auswirkung'
assert_guarded "#157 AK157.7: neutraler Vermerk" "$GITWF_157" rule_section_157 without_block_157 '- **Neutraler Vermerk' \
  'Report, Task-Datei, Commit-Message und PR-Text' \
  'ohne Datei, Kategorie, Angriffsweg oder Auswirkung' \
  "\`$NOTE_157\`" \
  'eine eigene Zeile ohne `- [ ]`' \
  'außerhalb der Finding-Abschnitte' \
  'weder in die Empfehlung noch in das Ergebnis' \
  'keine Checkbox' \
  'In der Task-Datei steht sie immer' \
  'vor der ersten `##`-Überschrift' \
  'der Merge wartet nicht auf die Meldung'
assert_guarded "#157 AK157.5: Meldeweg" "$GITWF_157" rule_section_157 without_block_157 '- **Melden tut der Mensch' \
  'Melden tut der Mensch' \
  'der Skill weist ihn in seiner Ausgabe darauf hin' \
  'im Repo `upstream.repo`' \
  '`factory.config.yml`, sonst `factory.defaults.yml`' \
  '„Security" → „Report a vulnerability"'
assert_guarded "#157 FS157.1: Kanal nicht aktiv" "$GITWF_157" rule_section_157 without_block_157 '- **Kein „Report a vulnerability"' \
  'die Maintainer ohne Details um einen vertraulichen Kanal' \
  'ein Issue mit Details bleibt verboten'
assert_guarded "#157 FS157.2: lokale Ablage scheitert" "$GITWF_157" rule_section_157 without_block_157 '- **Lokale Ablage scheitert' \
  'nur in der Ausgabe an den Menschen' \
  'den Vermerk trotzdem setzen' \
  'nichts öffentlich ablegen'
assert_guarded "#157 FS157.3: Stage 3" "$GITWF_157" rule_section_157 without_block_157 '- **`FACTORY_STAGE=3`' \
  'keine Rückfrage und kein Interrupt' \
  'Lokal ablegen, Vermerk setzen' \
  'die übrigen Schritte laufen weiter'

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

# ── AK157.7 · der Vermerk lässt das Merge-Gate task-checkboxes unberührt ─────────────────────────────────────────────
# gate_157 <zeile> – Exit des Gates für eine abgehakte Task-Datei, die zusätzlich diese Zeile trägt
gate_157() {
  local repo
  repo="$(mktemp -d "$TMP_157/gate.XXXXXX")"
  mkdir "$repo/tasks"
  printf '%s\n' '# Task 1' '- [x] erledigt' '' "$1" > "$repo/tasks/task-1-fund.md"
  FACTORY_DIR="$repo" PR_HEAD_REF=fix/1-fund bash "$FACTORY_ROOT_157/scripts/checks/task-checkboxes-check.sh" >/dev/null 2>&1
}
gate_157 "$NOTE_157"
assert_exit 0 "$?" "#157 AK157.7: Task-Datei mit dem Vermerk → task-checkboxes bleibt grün"
gate_157 "- [ ] $NOTE_157"
assert_exit 1 "$?" "#157 AK157.7 (Gegenprobe): als offene Checkbox würde der Vermerk das Gate rot machen"

# ── FS157.3 · Stage 3 darf die lokale Datei schreiben ────────────────────────────────────────────────────────────────
# `Edit(*.md)` gilt ohne Schrägstrich in jeder Verzeichnistiefe, also auch für logs/
# allows_md_157 <settings> – 0, wenn `Edit(*.md)` in permissions.allow steht
allows_md_157() { jq -e '.permissions.allow | index("Edit(*.md)")' "$1" >/dev/null 2>&1; }
allows_md_157 "$SETTINGS_157"
assert_true "$?" "#157 FS157.3: die ausgelieferten Settings erlauben das Schreiben von logs/*.md"
jq '.permissions.allow -= ["Edit(*.md)"]' "$SETTINGS_157" > "$TMP_157/settings.json"
assert_true "$([ -s "$TMP_157/settings.json" ] && ! allows_md_157 "$TMP_157/settings.json"; echo $?)" \
  "#157 FS157.3 (Mutation): ohne den Eintrag in allow → Guard rot"

# ── AK157.8 · Skills ohne Widerspruch ────────────────────────────────────────────────────────────────────────────────
# assert_skill_157 <skill> <block-anfang> <beschreibung> <aussage>… – wie bei der Regel: ohne den Block fehlt jede Aussage
assert_skill_157() {
  local skill="$1" head="$2" desc="$3"
  shift 3
  assert_guarded "#157 AK157.8: /$skill $desc" "$FACTORY_ROOT_157/.claude/commands/$skill.md" flat_286 without_block_157 "$head" "$@"
}
FACTORY_BLOCK_157='Ein echtes oder mögliches Sicherheitsrisiko **der Factory**'
for sk_157 in security-review review codify; do
  assert_skill_157 "$sk_157" "$FACTORY_BLOCK_157" 'nimmt Factory-Sicherheitsrisiken von Schritt A und B aus' \
    "$FACTORY_BLOCK_157 folgt keinem der beiden Schritte" '„Vertraulicher Weg"'
done
assert_skill_157 review "$FACTORY_BLOCK_157" 'hält den Fund aus seinem Report heraus' 'nur als dessen neutraler Vermerk'
assert_skill_157 codify "$FACTORY_BLOCK_157" 'hält den Fund aus seinem Report heraus' 'nur als dessen neutraler Vermerk'
assert_skill_157 security-review 'Schreibe Report in' 'hält den Fund aus seinem Report heraus' 'nur als dessen neutraler Vermerk'
assert_skill_157 review 'Ein Finding, das **außerhalb**' 'schränkt Schritt A auf Projekt-Risiken ein' \
  'ein echtes Sicherheitsrisiko im Projekt'
assert_skill_157 codify '**Folge-Arbeit' 'schränkt Schritt A auf Projekt-Risiken ein' 'Sicherheitsrisiko im Projekt'
assert_skill_157 security-review 'Ein Security-Finding, das' 'schränkt die Einordnung auf Projekt-Risiken ein' \
  'ausnutzbares Sicherheitsrisiko **im Projekt**'
assert_skill_157 security-review '**A – ' 'schränkt die Überschrift von Schritt A ein' \
  '**A – Sicherheitsrisiko im Projekt / sonstiger Zweifelsfall:**'
assert_skill_157 security-review '**Genau ein Art-Label**' 'legt bei Harness-Funden mit Sicherheitsrisiko nichts an' \
  'Ist der Fund ein echtes oder mögliches Sicherheitsrisiko der Factory, wird auch dort nichts angelegt'

# repeats_rule_157 <datei> – 0, wenn die Datei die Regel wörtlich wiederholt; eine fehlende Datei zählt als Verstoß
repeats_rule_157() {
  local text statement
  [ -r "$1" ] || return 0
  text="$(flat_286 "$1")"
  for statement in 'logs/vertraulich-' "$NOTE_157" 'Report a vulnerability' 'im Zweifel vertraulich' 'ob eine Schwachstelle der Factory ausnutzbar ist'; do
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
