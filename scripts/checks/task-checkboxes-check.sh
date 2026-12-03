#!/usr/bin/env bash
# task-checkboxes-check.sh – CI-Gate: die Task-Datei des PR-Branches hat keine offenen Checkboxen.
#
# Guardrail aus FACTORY.md: keine offenen Checkboxen in der Task-Datei → kein Done. Ohne Gate hing das am
# Agenten – PRs liefen mit offenen Status-Haken durch (Factory-Issue #76). Das Gate leitet die Task-ID aus dem
# Branch ab (<typ>/<id>-<slug>, start-work.sh) und lehnt jede offene Checkbox in tasks/task-<id>-*.md ab –
# Status-Haken, Akzeptanzkriterien und jede weitere Liste.
#
# Eingabe: Branch aus $PR_HEAD_REF (in CI: github.head_ref), sonst der aktuelle Git-Branch.
# Grün ohne Prüfung: Branch ohne <typ>/<zahl>- (z. B. chore/factory-update, fix/76 ohne Slug, detached HEAD)
# oder keine Task-Datei zur ID. Fail-closed: eine unlesbare Task-Datei ist rot.
# Bekannte Grenzen des Musters: `+ [ ]`, `1. [ ]`, `-  [ ]` und `> - [ ]` zählen nicht; ein `- [ ]` in einem
# Codeblock zählt mit. Dasselbe Muster nutzt der Hinweis-Hook completion-check.sh.

set -uo pipefail

FACTORY_DIR="${FACTORY_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

OPEN_CHECKBOX_PATTERN='^[[:space:]]*[-*] \[ \]'

branch="${PR_HEAD_REF:-$(git -C "$FACTORY_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null || true)}"

if [[ ! "$branch" =~ ^[a-z]+/([0-9]+)- ]]; then
  printf '%b✓%b Branch %s trägt keine Task-ID – keine Task-Datei zu prüfen.\n' "$GREEN" "$NC" "'$branch'"
  exit 0
fi
task_id="${BASH_REMATCH[1]}"

shopt -s nullglob
task_files=("$FACTORY_DIR"/tasks/task-"$task_id"-*.md)
shopt -u nullglob

if [ "${#task_files[@]}" -eq 0 ]; then
  printf '%b✓%b Keine Task-Datei tasks/task-%s-*.md – nichts zu prüfen.\n' "$GREEN" "$NC" "$task_id"
  exit 0
fi

found_open=0
for task_file in "${task_files[@]}"; do
  task_file_relative="${task_file#"$FACTORY_DIR"/}"
  open_lines="$(grep -nE -- "$OPEN_CHECKBOX_PATTERN" "$task_file")"
  case $? in
    0) ;;
    1) continue ;;
    *) printf '%b✗ Task-Datei nicht lesbar: %s%b\n' "$RED" "$task_file_relative" "$NC"; exit 1 ;;
  esac
  found_open=1
  printf '%b✗ Offene Checkboxen in %s:%b\n' "$RED" "$task_file_relative" "$NC"
  while IFS= read -r open_line; do printf '    %s\n' "$open_line"; done <<< "$open_lines"
done

if [ "$found_open" -eq 1 ]; then
  echo "  Vor dem Merge alle Haken setzen (FACTORY.md → Guardrails) oder den Punkt als eigene Task erfassen."
  exit 1
fi

printf '%b✓%b Task-Datei(en) zu Task %s ohne offene Checkbox.\n' "$GREEN" "$NC" "$task_id"
exit 0
