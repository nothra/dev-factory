#!/usr/bin/env bash
# pr-check-wait.sh – auf einen erfolgreichen Lauf eines PR-Checks warten (Factory-Issue #76)
#
# Verwendung: bash scripts/checks/pr-check-wait.sh <check-name>
#
# Hintergrund: Im Draft wird der Job `task-checkboxes` übersprungen (zählt als grün). Direkt nach `gh pr ready` hat GitHub
# den neuen Lauf eventuell noch nicht angelegt; liest `/pr-shepherd` dann `mergeStateStatus`, kann `CLEAN` einen Direkt-Merge
# auslösen, ohne dass das Gate serverseitig lief. Dieses Skript wartet deshalb, bis der Check des aktuellen PRs mindestens
# einen bestandenen Lauf zeigt – ein übersprungener zählt nicht.
#
# Umgebung: FACTORY_CHECK_WAIT_TRIES (Default 30), FACTORY_CHECK_WAIT_INTERVAL (Sekunden, Default 10).
# Exit: 0 = bestanden; 1 = fehlgeschlagen/abgebrochen oder nach allen Versuchen kein bestandener Lauf; 2 = Aufruffehler.

set -uo pipefail

check_name="${1:-}"
if [ -z "$check_name" ]; then
  echo "Verwendung: bash scripts/checks/pr-check-wait.sh <check-name>" >&2
  exit 2
fi
tries="${FACTORY_CHECK_WAIT_TRIES:-30}"
interval="${FACTORY_CHECK_WAIT_INTERVAL:-10}"
case "$tries$interval" in *[!0-9]*|'') echo "pr-check-wait: TRIES/INTERVAL müssen Zahlen sein" >&2; exit 2 ;; esac

# check_buckets – die Buckets (pass/fail/pending/skipping/cancel) aller Läufe dieses Checks, eine Zeile je Lauf.
# gh pr checks endet bei laufenden oder roten Checks mit Exit ≠ 0; maßgeblich ist allein die Ausgabe.
check_buckets() {
  CHECK_NAME="$check_name" gh pr checks --json name,bucket \
    -q '.[] | select(.name == env.CHECK_NAME) | .bucket' 2>/dev/null || true
}

attempt=1
while [ "$attempt" -le "$tries" ]; do
  buckets="$(check_buckets)"
  if grep -qx 'pass' <<< "$buckets"; then
    printf '✓ Check %s bestanden.\n' "$check_name"
    exit 0
  fi
  if grep -qxE 'fail|cancel' <<< "$buckets"; then
    printf '✗ Check %s fehlgeschlagen oder abgebrochen.\n' "$check_name"
    exit 1
  fi
  [ "$attempt" -lt "$tries" ] && sleep "$interval"
  attempt=$((attempt + 1))
done

printf '✗ Check %s nach %s Versuchen ohne bestandenen Lauf.\n' "$check_name" "$tries"
exit 1
