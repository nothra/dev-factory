#!/usr/bin/env bash
# task-checkboxes-check.sh – CI-Gate: die Task-Datei des PR-Branches hat keine offenen Checkboxen.
#
# Guardrail aus FACTORY.md: keine offenen Checkboxen in der Task-Datei → kein Done. Ohne Gate hing das am
# Agenten – PRs liefen mit offenen Status-Haken durch (Factory-Issue #76). Das Gate leitet die Task-ID aus dem
# Branch ab (<typ>/<id>-<slug>, start-work.sh) und lehnt jede offene Checkbox in tasks/task-<id>-*.md ab.
#
# Eingabe: Branch aus $PR_HEAD_REF (in CI: github.head_ref), sonst der aktuelle Git-Branch.
# Grün ohne Prüfung: Branch ohne Task-ID (z. B. chore/factory-update) oder keine Task-Datei zur ID.
# Läuft in CI nur für Nicht-Draft-PRs: während der Arbeit sind offene Haken der Normalfall.

set -uo pipefail

FACTORY_DIR="${FACTORY_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

OPEN_CHECKBOX_PATTERN='^[[:space:]]*[-*] \[ \]'

branch="${PR_HEAD_REF:-$(git -C "$FACTORY_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null || true)}"

if [[ ! "$branch" =~ ^[a-z]+/([0-9]+)- ]]; then
  echo -e "${GREEN}✓${NC} Branch '${branch}' trägt keine Task-ID – keine Task-Datei zu prüfen."
  exit 0
fi
task_id="${BASH_REMATCH[1]}"

shopt -s nullglob
task_files=("$FACTORY_DIR"/tasks/task-"$task_id"-*.md)
shopt -u nullglob

if [ "${#task_files[@]}" -eq 0 ]; then
  echo -e "${GREEN}✓${NC} Keine Task-Datei tasks/task-${task_id}-*.md – nichts zu prüfen."
  exit 0
fi

found_open=0
for task_file in "${task_files[@]}"; do
  open_lines="$(grep -nE -- "$OPEN_CHECKBOX_PATTERN" "$task_file")" || continue
  found_open=1
  echo -e "${RED}✗ Offene Checkboxen in ${task_file#"$FACTORY_DIR"/}:${NC}"
  echo "$open_lines" | sed 's/^/    /'
done

if [ "$found_open" -eq 1 ]; then
  echo "  Vor dem Merge alle Haken setzen (FACTORY.md → Guardrails) oder den Punkt als eigene Task erfassen."
  exit 1
fi

echo -e "${GREEN}✓${NC} Task-Datei(en) zu Task ${task_id} ohne offene Checkbox."
exit 0
