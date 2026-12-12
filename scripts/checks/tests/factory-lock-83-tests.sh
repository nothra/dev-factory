#!/usr/bin/env bash
# factory-lock-83-tests.sh – Testgruppe Factory-Issue #83: Skills unter .claude/commands/ nennen Task- und Spec-Dateien mit
# Namenszusatz (`tasks/task-$ARGUMENTS-*.md`, `docs/specs/spec-$ARGUMENTS-*.md`, Factory-ADR-013), nie den Pfad ohne Zusatz,
# den es nicht gibt. Der Guard scannt jede *.md im Verzeichnis, nicht eine Skill-Liste, und ist fail-closed.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-83-tests.sh

set -uo pipefail

TESTS_DIR_83="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_83 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_83/lib/$lib_83.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_83.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_83="$(cd "$TESTS_DIR_83/../../.." && pwd)"
COMMANDS_83="$FACTORY_ROOT_83/.claude/commands"

echo ""
echo "Factory-Issue #83: Skill-Pfade auf Task-/Spec-Dateien mit Namenszusatz:"

TMP_83="$(mktemp -d)"
trap 'rm -rf "$TMP_83"' EXIT

# Pfad ohne Namenszusatz: task-/spec- direkt gefolgt von $ARGUMENTS oder <id> und `.md`. Ein Bezeichner ohne `.md`
# (Commit-Message `(task-$ARGUMENTS)`) ist kein Pfad und trifft nicht.
STALE_PATH_RE_83='(task|spec)-([$]ARGUMENTS|<id>)[.]md'

# skill_path_guard_83 <verzeichnis> – meldet je Rückfall `<datei>:<zeile>:<inhalt>` auf stdout und endet mit 1; ohne eine
# einzige *.md im Verzeichnis ebenfalls 1 (fail-closed: ein leeres oder falsch aufgelöstes Verzeichnis ist nie grün).
skill_path_guard_83() {
  local dir="$1" files=()
  shopt -s nullglob
  files=("$dir"/*.md)
  shopt -u nullglob
  if [ "${#files[@]}" -eq 0 ]; then
    echo "skill_path_guard_83: keine *.md unter $dir (fail-closed)"
    return 1
  fi
  ! grep -HnE "$STALE_PATH_RE_83" "${files[@]}"
}

# guard_83 <verzeichnis> – Guard ausführen, Ausgabe nach out_83, Exit-Status nach rc_83
guard_83() { out_83="$(skill_path_guard_83 "$1")"; rc_83=$?; }

# copy_commands_83 <ziel> – Kopie der Live-Skills, in der eine Mutation den echten Baum nie berührt
copy_commands_83() { rm -rf "$1" && mkdir -p "$1" && cp "$COMMANDS_83"/*.md "$1"/; }

# AK3: Live-Stand grün, über alle *.md (keine Skill-Liste)
guard_83 "$COMMANDS_83"
assert_exit 0 "$rc_83" "#83 AK3: kein Skill unter .claude/commands/ nennt task-/spec-Pfade ohne Namenszusatz${out_83:+ – Treffer: $out_83}"

# AK1: jede Stelle der Bestandstabelle nennt das Muster mit Namenszusatz
TASK_PATTERN_83='tasks/task-$ARGUMENTS-*.md'
SPEC_PATTERN_83='docs/specs/spec-$ARGUMENTS-*.md'
# <skill>|<anzahl task-muster>|<anzahl spec-muster>
INVENTORY_83=(
  "architecture.md|0|1"
  "bug-fix.md|2|0"
  "codify.md|1|0"
  "implement.md|1|1"
  "pipeline.md|2|1"
  "pr-shepherd.md|1|0"
  "refactor.md|1|0"
  "requirements.md|1|0"
  "review.md|1|1"
  "security-review.md|1|0"
  "test.md|1|1"
)
for row_83 in "${INVENTORY_83[@]}"; do
  IFS='|' read -r skill_83 want_task_83 want_spec_83 <<< "$row_83"
  got_task_83="$(grep -cF -- "$TASK_PATTERN_83" "$COMMANDS_83/$skill_83" 2>/dev/null)"
  got_spec_83="$(grep -cF -- "$SPEC_PATTERN_83" "$COMMANDS_83/$skill_83" 2>/dev/null)"
  assert_true "$([ "${got_task_83:-0}" -ge "$want_task_83" ] && [ "${got_spec_83:-0}" -ge "$want_spec_83" ]; echo $?)" \
    "#83 AK1: $skill_83 nennt ${want_task_83}× Task- und ${want_spec_83}× Spec-Muster mit Namenszusatz (gefunden: ${got_task_83:-0}/${got_spec_83:-0})"
done
assert_true "$(grep -qF -- 'tasks/task-<id>-*.md' "$COMMANDS_83/release-notes.md"; echo $?)" \
  "#83 AK1: release-notes.md nennt tasks/task-<id>-*.md"

# AK2: das Muster aus dem Skill trifft genau die eine Datei, auch neben einer längeren ID desselben Präfixes
REPO_83="$TMP_83/repo"
mkdir -p "$REPO_83/tasks" "$REPO_83/docs/specs"
for id_83 in 6 67; do
  touch "$REPO_83/tasks/task-$id_83-probe.md" "$REPO_83/docs/specs/spec-$id_83-probe.md"
done
# match_count_83 <muster-aus-skill> <id> – Anzahl der Dateien, die das Muster mit eingesetzter ID im Probe-Repo trifft
match_count_83() {
  local glob="${1//\$ARGUMENTS/$2}" hits=()
  glob="${glob//<id>/$2}"
  shopt -s nullglob
  # shellcheck disable=SC2206 # Glob-Expansion ist hier gewollt
  hits=($REPO_83/$glob)
  shopt -u nullglob
  echo "${#hits[@]}"
}
for pattern_83 in "$TASK_PATTERN_83" "$SPEC_PATTERN_83" 'tasks/task-<id>-*.md'; do
  in_skills_83=1
  grep -qrF -- "$pattern_83" "$COMMANDS_83" && in_skills_83=0
  assert_true "$([ "$in_skills_83" -eq 0 ] && [ "$(match_count_83 "$pattern_83" 6)" = 1 ] \
      && [ "$(match_count_83 "$pattern_83" 67)" = 1 ]; echo $?)" \
    "#83 AK2: $pattern_83 steht in den Skills und trifft für ID 6 und 67 je genau eine Datei"
done

# AK4: Mutationsbeleg – Rückfall in genau einem Skill macht den Guard rot und nennt Datei und Zeile
# mutate_83 <skill> <neues-muster> <alter-pfad> – erste Stelle des Musters im Skill der Kopie auf den alten Pfad zurücksetzen
mutate_83() {
  local copy="$TMP_83/mut" file line
  copy_commands_83 "$copy"
  file="$copy/$1"
  line="$(grep -nF -- "$2" "$file" | head -n1 | cut -d: -f1)"
  [ -n "$line" ] || { mut_line_83=""; return; }
  awk -v n="$line" -v old="$2" -v new="$3" 'NR == n { i = index($0, old); $0 = substr($0, 1, i - 1) new substr($0, i + length(old)) } 1' \
    "$file" > "$file.tmp" && mv "$file.tmp" "$file"
  mut_line_83="$line"
  guard_83 "$copy"
}
mutate_83 implement.md "$TASK_PATTERN_83" 'tasks/task-$ARGUMENTS.md'
assert_true "$([ -n "$mut_line_83" ] && [ "$rc_83" -ne 0 ] && grep_in "$out_83" -qF -- "implement.md:$mut_line_83:"; echo $?)" \
  "#83 AK4: eingesetztes tasks/task-\$ARGUMENTS.md in implement.md → Guard rot mit Datei und Zeile"
mutate_83 review.md "$SPEC_PATTERN_83" 'docs/specs/spec-$ARGUMENTS.md'
assert_true "$([ -n "$mut_line_83" ] && [ "$rc_83" -ne 0 ] && grep_in "$out_83" -qF -- "review.md:$mut_line_83:"; echo $?)" \
  "#83 AK4: eingesetztes docs/specs/spec-\$ARGUMENTS.md in review.md → Guard rot mit Datei und Zeile"
mutate_83 release-notes.md 'tasks/task-<id>-*.md' 'tasks/task-<id>.md'
assert_true "$([ -n "$mut_line_83" ] && [ "$rc_83" -ne 0 ] && grep_in "$out_83" -qF -- "release-notes.md:$mut_line_83:"; echo $?)" \
  "#83 AK4: eingesetztes tasks/task-<id>.md in release-notes.md → Guard rot mit Datei und Zeile"

# Fehlerszenario: Rückfall in einem neu hinzugefügten Skill wird gefunden (kein Listen-Scan)
copy_commands_83 "$TMP_83/neu"
printf '# /neu\n\n- `tasks/task-$ARGUMENTS.md`\n' > "$TMP_83/neu/neu-skill.md"
guard_83 "$TMP_83/neu"
assert_true "$([ "$rc_83" -ne 0 ] && grep_in "$out_83" -qF -- "neu-skill.md:3:"; echo $?)" \
  "#83 AK3: Rückfall in einem neu hinzugefügten Skill → Guard rot (scannt alle *.md)"

# AK5: Bezeichner ohne .md (Commit-Message) ist kein Pfad → kein Fehlalarm
mkdir -p "$TMP_83/commit"
printf '# /probe\n\n```bash\nbash scripts/factory-commit.sh "fix: Ursache beheben (task-$ARGUMENTS)"\n```\n' \
  > "$TMP_83/commit/probe.md"
guard_83 "$TMP_83/commit"
assert_exit 0 "$rc_83" "#83 AK5: task-\$ARGUMENTS in einer Commit-Message (ohne .md) → Guard grün"

# AK6: fail-closed ohne *.md
mkdir -p "$TMP_83/leer"
guard_83 "$TMP_83/leer"
assert_true "$([ "$rc_83" -ne 0 ]; echo $?)" "#83 AK6: Verzeichnis ohne *.md → Guard rot"
guard_83 "$TMP_83/gibt-es-nicht"
assert_true "$([ "$rc_83" -ne 0 ]; echo $?)" "#83 AK6: nicht existierendes Verzeichnis → Guard rot"

test_group_finish; exit $?
