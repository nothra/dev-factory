#!/usr/bin/env bash
# factory-release-check.sh – Voraussetzungen eines Releases prüfen (Factory-ADR-063 D6, Q1)
#
# Verwendung:
#   bash scripts/factory-release-check.sh <tag>          # Version in FACTORY.md == Tag und CHANGELOG-Abschnitt zum Tag
#   bash scripts/factory-release-check.sh --notes <tag>  # den CHANGELOG-Abschnitt zum Tag ausgeben (Release Notes)
#   bash scripts/factory-release-check.sh --self-test <tag>  # auf den grünen Check-Run factory-self-test des Tag-Commits warten
#
# Der Tag hat die Form vX.Y.Z. Die Versionsangabe steht in der ersten Zeile von docs/factory/FACTORY.md
# (`# Development Factory · vX.Y.Z`); der CHANGELOG-Abschnitt beginnt mit `## vX.Y.Z` und endet vor der
# nächsten `## `-Überschrift. release.yml ruft das Skript vor dem Anlegen des Release auf: weicht etwas ab,
# entsteht kein Release (der Tag wird gelöscht und neu gesetzt).
#
# --self-test (Release-Bedingung, Factory-ADR-068 Nachtrag 2026-12-13 E-B4): Ein Release entsteht nur von einem Commit, auf dem
# die volle Suite grün war – darauf stützt sich die Teilmenge beim Konsumenten. Gelesen werden die Check-Runs
# factory-self-test der App github-actions auf dem Tag-Commit; es zählt der neueste (höchste ID). success gibt frei, jede
# andere Conclusion bricht sofort ab. Fehlt der Lauf, läuft er noch oder scheitert die Abfrage, fragt das Skript erneut,
# bis die Versuche aufgebraucht sind – ein Fehler zählt nie als grün. Vorher muss der Tag-Commit auf main liegen und darf
# keine factory.lock enthalten (sonst stünde hinter dem grünen Lauf ein PR-Workflow oder nur die Teilmenge).
#
# Umgebung: FACTORY_DIR (Repo-Wurzel, Default: eine Ebene über scripts/); für --self-test GITHUB_REPOSITORY (owner/repo),
#   FACTORY_RELEASE_WAIT_TRIES (Versuche, Default 60), FACTORY_RELEASE_WAIT_INTERVAL (Sekunden, Default 30) und
#   FACTORY_RELEASE_MAIN_REF (Ref der Hauptlinie, Default origin/main).
# Exit: 0 = ok, 1 = Abweichung (Version, CHANGELOG, Self-Test rot oder nicht rechtzeitig grün), 2 = Aufruf-/Umgebungsfehler
#   (fail-closed).

set -euo pipefail

FACTORY_DIR="${FACTORY_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
FACTORY_MD="$FACTORY_DIR/docs/factory/FACTORY.md"
CHANGELOG="$FACTORY_DIR/CHANGELOG.md"

die() { local code="$1"; shift; echo "factory-release-check: $*" >&2; exit "$code"; }

MODE=check
case "${1:-}" in
  --notes) MODE=notes; shift ;;
  --self-test) MODE=self-test; shift ;;
esac
TAG="${1:-}"
[ -n "$TAG" ] || die 2 "Verwendung: factory-release-check.sh [--notes|--self-test] <tag>"
printf '%s' "$TAG" | grep -qE '^v[0-9]+\.[0-9]+\.[0-9]+$' || die 2 "Tag muss die Form vX.Y.Z haben: $TAG"

SELF_TEST_CHECK=factory-self-test
MAIN_REF="${FACTORY_RELEASE_MAIN_REF:-origin/main}"   # Release nur von Commits auf diesem Ref
SELF_TEST_APP=github-actions   # nur Läufe aus GitHub Actions zählen – ein gleichnamiger Check einer anderen App gibt nie frei

# self_test_state <repo> <sha> – Zustand des neuesten Check-Runs SELF_TEST_CHECK der App SELF_TEST_APP: dessen Conclusion,
# "pending" solange er läuft, leer ohne Lauf. Rückgabe 1 mit der Ursache auf stdout, wenn gh scheitert oder die Antwort
# kein JSON ist – der Aufrufer nennt sie in der Fortschritts- und Abschlusszeile.
self_test_state() {
  local json err rc=0
  # stderr getrennt fangen: auf dem Erfolgsweg darf eine Warnung von gh nicht ins JSON geraten, im Fehlerfall ist sie die Ursache
  err="$(mktemp "${TMPDIR:-/tmp}/factory-release-check.XXXXXX")" || { printf 'kein Temp-Verzeichnis'; return 1; }
  json="$(gh api "repos/$1/commits/$2/check-runs?check_name=$SELF_TEST_CHECK&filter=all&per_page=100" 2>"$err")" || rc=$?
  if [ "$rc" -ne 0 ]; then
    printf 'gh api fehlgeschlagen (Exit %s): %s' "$rc" "$(tail -1 "$err")"; rm -f "$err"; return 1
  fi
  rm -f "$err"
  CHECK="$SELF_TEST_CHECK" APP="$SELF_TEST_APP" jq -r '[.check_runs[]? | select(.name == env.CHECK and .app.slug == env.APP)]
    | max_by(.id) // empty | if .status == "completed" then .conclusion else "pending" end' <<< "$json" 2>/dev/null ||
    { printf 'Antwort ist kein Check-Run-JSON'; return 1; }
}

# require_wait_environment <versuche> <intervall> – Einstellungen und Werkzeuge der Wartestufe; jeder Mangel ist Exit 2
require_wait_environment() {
  [[ "$1" =~ ^[1-9][0-9]*$ ]] || die 2 "FACTORY_RELEASE_WAIT_TRIES muss eine positive ganze Zahl sein: '$1'"
  [[ "$2" =~ ^[0-9]+$ ]] || die 2 "FACTORY_RELEASE_WAIT_INTERVAL muss eine ganze Zahl ≥ 0 sein: '$2'"
  [ -n "${GITHUB_REPOSITORY:-}" ] || die 2 "GITHUB_REPOSITORY (owner/repo) nicht gesetzt"
  command -v gh >/dev/null 2>&1 || die 2 "gh nicht gefunden"
  command -v jq >/dev/null 2>&1 || die 2 "jq nicht gefunden"
}

# tag_commit <tag> – SHA des Commits, auf den der Tag zeigt (Exit 2, wenn es ihn im Repo nicht gibt)
tag_commit() { git -C "$FACTORY_DIR" rev-parse -q --verify "$1^{commit}" 2>/dev/null || die 2 "kein Commit zum Tag $1 im Repo"; }

# require_release_commit <sha> – der Tag-Commit liegt auf main und ist kein Konsumenten-Stand: Nur dann steht hinter einem
# grünen factory-self-test die volle Suite. Ein grüner PR-Lauf (dessen Workflow aus dem PR stammt) hängt an einem Head-SHA,
# der beim Squash nie auf main landet; mit factory.lock wäre nur die Teilmenge gelaufen. Fehlt der main-Ref: Exit 2.
require_release_commit() {
  git -C "$FACTORY_DIR" rev-parse -q --verify "$MAIN_REF^{commit}" >/dev/null 2>&1 ||
    die 2 "Ref $MAIN_REF fehlt – ohne main lässt sich die Herkunft des Tag-Commits nicht prüfen (Checkout mit fetch-depth: 0)"
  git -C "$FACTORY_DIR" merge-base --is-ancestor "$1" "$MAIN_REF" ||
    die 1 "Tag-Commit $1 liegt nicht auf $MAIN_REF – kein Release"
  ! git -C "$FACTORY_DIR" cat-file -e "$1:factory.lock" 2>/dev/null ||
    die 1 "Tag-Commit $1 enthält factory.lock – dort liefe nur die Konsumenten-Teilmenge; kein Release"
}

# wait_for_self_test <tag> – wartet auf einen grünen Lauf (Exit 0); rot oder Zeit abgelaufen → Exit 1. Je Versuch eine Zeile
# auf stderr (Zustand oder Ursache), damit ein Rechte- oder Netzfehler nicht 30 Minuten still bleibt.
wait_for_self_test() {
  local tries="${FACTORY_RELEASE_WAIT_TRIES:-60}" interval="${FACTORY_RELEASE_WAIT_INTERVAL:-30}" sha out state attempt=1 last=""
  require_wait_environment "$tries" "$interval"
  sha="$(tag_commit "$1")"
  require_release_commit "$sha"
  while :; do
    if out="$(self_test_state "$GITHUB_REPOSITORY" "$sha")"; then state="$out"; last="${out:-kein Lauf}"; else state=""; last="$out"; fi
    case "$state" in
      success) echo "factory-release-check: $SELF_TEST_CHECK auf $1 ($sha) ist grün"; return 0 ;;
      ''|pending) echo "factory-release-check: Versuch $attempt/$tries – $SELF_TEST_CHECK: $last" >&2 ;;
      *) die 1 "$SELF_TEST_CHECK auf $1 ($sha) endete mit '$state' – kein Release" ;;
    esac
    [ "$attempt" -lt "$tries" ] || break
    sleep "$interval"
    attempt=$((attempt + 1))
  done
  die 1 "$SELF_TEST_CHECK auf $1 ($sha) nach $tries Versuchen nicht grün (zuletzt: $last) – kein Release; nach grünem Lauf den Release-Job erneut starten"
}

if [ "$MODE" = self-test ]; then
  wait_for_self_test "$TAG"
  exit 0
fi
[ -r "$CHANGELOG" ] || die 2 "CHANGELOG.md nicht lesbar: $CHANGELOG"

# changelog_section <tag> – Abschnittsinhalt ohne Überschrift; leer, wenn der Abschnitt fehlt.
changelog_section() {
  awk -v h="## $1" '
    index($0, h) == 1 && (length($0) == length(h) || substr($0, length(h) + 1, 1) == " ") { found = 1; next }
    found && index($0, "## ") == 1 { exit }
    found { print }
  ' "$CHANGELOG"
}
has_section() { grep -qE "^## $1( |\$)" "$CHANGELOG"; }

if [ "$MODE" = notes ]; then
  has_section "$TAG" || die 1 "CHANGELOG.md hat keinen Abschnitt zu $TAG"
  changelog_section "$TAG"
  exit 0
fi

[ -r "$FACTORY_MD" ] || die 2 "FACTORY.md nicht lesbar: $FACTORY_MD"
VERSION="$(head -1 "$FACTORY_MD" | sed -nE 's/^# Development Factory · (v[0-9]+\.[0-9]+\.[0-9]+)$/\1/p')"
[ -n "$VERSION" ] || die 2 "keine Versionsangabe in der ersten Zeile von FACTORY.md"
[ "$VERSION" = "$TAG" ] || die 1 "Version in FACTORY.md ($VERSION) stimmt nicht mit dem Tag ($TAG) überein"
has_section "$TAG" || die 1 "CHANGELOG.md hat keinen Abschnitt zu $TAG"
echo "factory-release-check: $TAG ok (FACTORY.md-Version und CHANGELOG-Abschnitt stimmen)"
