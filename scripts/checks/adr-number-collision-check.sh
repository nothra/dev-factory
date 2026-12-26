#!/usr/bin/env bash
# adr-number-collision-check.sh – keine ADR-Nummer doppelt in docs/factory/adr/ bzw. docs/adr/
#
# Die ADR-Nummern sind fortlaufend und werden nie wiederverwendet (docs/factory/adr/README.md →
# „Numbering"). Zwei parallel entstandene ADRs griffen trotzdem dieselbe Nummer (040, Factory-Issue #123);
# ein Verweis `ADR-NNN` löst dann nicht mehr eindeutig auf. Geprüft werden die getrackten Dateien
# `NNN-*.md` – ein ungetrackter Entwurf blockiert nichts.
# Factory- und Projekt-ADRs haben getrennte Nummernfolgen (Factory-ADR-063 D8): jedes Verzeichnis wird für sich
# geprüft, Unterordner zählen nicht. Ein fehlendes oder leeres Verzeichnis ist in Ordnung (neues Projekt ohne eigene ADR).
#
# Verwendung: bash scripts/checks/adr-number-collision-check.sh
# Exit 0 = jede Nummer höchstens einmal, 1 = mindestens eine Nummer doppelt (Verzeichnis, Nummer und Dateien genannt),
# 2 = Prüfung nicht möglich (kein git-Repo, git ls-files gescheitert, Zeilenumbruch im Pfad) – fail-closed.

set -uo pipefail
# Byteweise sortieren und filtern: eine UTF-8-Locale setzt verschiedene Namen gleich ('sort -u' verschluckt sie dann)
# bzw. übergeht Namen mit ungültigem UTF-8.
export LC_ALL=C

FACTORY_DIR="${FACTORY_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ADR_DIRS=(docs/factory/adr docs/adr)

if ! git -C "$FACTORY_DIR" rev-parse --git-dir > /dev/null 2>&1; then
  echo "adr-number-collision-check: kein git-Repo: $FACTORY_DIR" >&2
  exit 2
fi

# list_numbered_adrs <verzeichnis> – Dateinamen der getrackten ADRs mit dreistelliger Nummer, sortiert.
# Pfade kommen per `ls-files -z` (nie das Quoting von git nachparsen: Umlaut, `"`, `\`, Tab). Ein Zeilenumbruch im Pfad
# ließe sich nicht mehr zeilenweise vergleichen → Prüfung nicht möglich (Rückgabe 1, fail-closed).
list_numbered_adrs() {
  local adr_dir="$1" listing path name names=""
  listing="$(mktemp)" || return 1
  if ! git -C "$FACTORY_DIR" ls-files -z -- "$adr_dir" > "$listing"; then
    rm -f "$listing"
    return 1
  fi
  while IFS= read -r -d '' path; do
    case "$path" in
      *$'\n'*) rm -f "$listing"; return 1 ;;
    esac
    # Nur direkte Kinder: Unterordner (Archiv, Übersetzungen) gehören nicht zur Nummernfolge.
    name="${path#"$adr_dir"/}"
    case "$name" in */*) continue ;; esac
    [[ "$name" =~ ^[0-9]{3}-.*\.md$ ]] && names+="$name"$'\n'
  done < "$listing"
  rm -f "$listing"
  # -u: in einem offenen Merge-/Rebase-Konflikt listet git denselben Pfad je Stage einmal.
  printf '%s' "$names" | sort -u
  return 0
}

# report_duplicates <verzeichnis> <adr-liste> – meldet jede mehrfach vergebene Nummer; Rückgabe 1 = Dublette.
report_duplicates() {
  local adr_dir="$1" adrs="$2" duplicate_numbers number files
  duplicate_numbers="$(printf '%s\n' "$adrs" | cut -c1-3 | uniq -d)"
  [ -n "$duplicate_numbers" ] || return 0
  while IFS= read -r number; do
    files="$(printf '%s\n' "$adrs" | grep -E "^$number-" | tr '\n' ' ')"
    echo "✗ $adr_dir/: ADR-Nummer $number doppelt vergeben: ${files% }"
  done <<< "$duplicate_numbers"
  return 1
}

collision=0
counts=""
for adr_dir in "${ADR_DIRS[@]}"; do
  # Ein gescheiterter git-Aufruf (kaputter Index) oder ein nicht zeilenweise lesbarer Pfad darf nicht als
  # „0 ADRs, alles gut“ enden → Exit 2.
  if ! adrs="$(list_numbered_adrs "$adr_dir")"; then
    echo "adr-number-collision-check: ADR-Pfade in $FACTORY_DIR/$adr_dir nicht lesbar (git ls-files gescheitert oder Zeilenumbruch im Pfad) – Prüfung nicht möglich" >&2
    exit 2
  fi
  report_duplicates "$adr_dir" "$adrs" || collision=1
  counts+="${counts:+, }$(printf '%s\n' "$adrs" | grep -c .) ADRs in $adr_dir/"
done

if [ "$collision" -ne 0 ]; then
  echo "adr-number-collision-check: jede Nummer je Verzeichnis nur einmal vergeben – die neuere ADR umnummerieren (nächste freie Nummer)." >&2
  exit 1
fi

echo "✓ Keine ADR-Nummer doppelt vergeben ($counts)"
