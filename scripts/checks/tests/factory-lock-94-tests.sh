#!/usr/bin/env bash
# factory-lock-94-tests.sh – Testgruppe Factory-Issue #94: Sichtbarkeit von Herkunftsblock und Fund-Text (Factory-ADR-063,
# Nachtrag 2026-12-27 E75/E76) – Drift-Guard über git-workflow.md („Fund-Ablage"), INSTALL.md und die fünf Skills.
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-94-tests.sh
# Liest nur Dateien der Seite `factory`; Mutationen laufen auf Kopien im Temp-Verzeichnis.

set -uo pipefail

TESTS_DIR_94="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_94 in assert-helpers test-groups; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_94/lib/$lib_94.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_94.sh (fail-closed)" >&2; exit 2; }
done
FACTORY_ROOT_94="$(cd "$TESTS_DIR_94/../../.." && pwd)"
GITWF_94="$FACTORY_ROOT_94/docs/factory/guidelines/git-workflow.md"
INSTALL_94="$FACTORY_ROOT_94/docs/factory/INSTALL.md"
ADR_94="$FACTORY_ROOT_94/docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md"

echo ""
echo "Factory-Issue #94: Sichtbarkeit von Herkunftsblock und Fund-Text:"

TMP_94="$(mktemp -d)"
test_group_trap "$TMP_94"

# Je Absatz: Anfang (Anker der Mutationsprobe) und die Aussagen, die er tragen muss
VISIBILITY_HEAD_94='**Sichtbarkeit'
VISIBILITY_94=(
  'landet als Issue in `upstream.repo`'
  'Standardziel `nothra/dev-factory` ist öffentlich'
  'Projekt-Slug, Task-ID und PR-URL'
  'Titel, Fund-Text und der GitHub-Account'
  'nicht verlässlich zurückholen'
  'bewusst nicht abschaltbar'
  'meldet das als Issue im Factory-Repo'
)
WORDING_HEAD_94='**Formulierung'
WORDING_94=(
  'Titel und Body beschreiben das Factory-Verhalten'
  'gilt auch für Lessons'
  'keine Fachinhalte'
  'kein Projekt-Code'
  'keine Namen von Personen, Kunden oder internen Systemen'
  'erkennt nur Credentials, E-Mail-Adressen und Env-Werte'
  'abstrahiertes Beispiel'
  'Gelingt das nicht, leg nichts an'
  'bleibt der Fund im Report bzw. in der Task-Datei'
  'der Mensch entscheidet über die Ablage'
)
INSTALL_HEAD_94='> **Öffentlich sichtbar'
INSTALL_HINT_94=(
  'etwas zur Factory, etwa einen Fehler, eine Verbesserung oder ein Learning'
  'öffentlichen Repo `nothra/dev-factory`'
  'auch aus einem privaten Projekt'
  'der Name deines Repos'
  'Das lässt sich nicht abschalten'
  'Mit dem Einbinden der Factory erklärst du dich damit einverstanden'
  '„Fund-Ablage: Factory oder Projekt"](guidelines/git-workflow.md)'
)

# flat_94 – stdin einzeilig, ohne Blockzitat-Zeichen am Zeilenanfang (ein Neuumbruch ändert das Ergebnis nicht)
flat_94() { sed 's/^> //' | tr '\n' ' ' | tr -s ' '; }
# rule_section_94 <datei> – Abschnitt „Fund-Ablage" bis zur nächsten Überschrift, geflacht; leer, wenn er fehlt
rule_section_94() {
  awk '/^###? / { on = ($0 == "### Fund-Ablage: Factory oder Projekt") } on' "$1" | flat_94
}
# prerequisites_94 <datei> – INSTALL.md-Abschnitt „Voraussetzungen", geflacht
prerequisites_94() { md_section "$1" '## 1. Voraussetzungen' | flat_94; }
# before_first_step_94 <datei> – „Voraussetzungen" bis zum ersten Einbindungsschritt (Weg A: Repo anlegen); leer, wenn
# dieser Anker fehlt (fail-closed)
before_first_step_94() {
  local text step='**Weg A'
  text="$(prerequisites_94 "$1")"
  if [[ "$text" == *"$step"* ]]; then printf '%s\n' "${text%%"$step"*}"; fi
}

# missing_94 <text> <aussage>… – je fehlender Aussage eine Zeile; leer = vollständig
missing_94() {
  local text="$1" statement
  shift
  for statement in "$@"; do
    grep_in "$text" -qF -- "$statement" || printf '%s\n' "$statement"
  done
}

# without_paragraph_94 <datei> <absatz-anfang> – Datei ohne den Absatz, der so beginnt
without_paragraph_94() { head="$2" awk -v RS= -v ORS='\n\n' 'index($0, ENVIRON["head"]) != 1' "$1"; }
# only_paragraph_94 <datei> <absatz-anfang> – nur der Absatz, der so beginnt
only_paragraph_94() { head="$2" awk -v RS= 'index($0, ENVIRON["head"]) == 1' "$1"; }

# assert_guarded_94 <beschreibung> <datei> <abschnitts-funktion> <absatz-anfang> <aussage>…
# Realstand vollständig; ohne den Absatz fehlt jede Aussage (keine wird anderswo im Abschnitt zufällig erfüllt)
assert_guarded_94() {
  local desc="$1" file="$2" section="$3" head="$4" missing mutant="$TMP_94/mutant.md"
  shift 4
  missing="$(missing_94 "$("$section" "$file")" "$@")"
  assert_true "$([ -z "$missing" ]; echo $?)" "$desc vollständig${missing:+ – fehlt: ${missing//$'\n'/ | }}"
  without_paragraph_94 "$file" "$head" > "$mutant"
  missing="$(missing_94 "$("$section" "$mutant")" "$@")"
  assert_true "$([ -n "$("$section" "$mutant")" ] && [ "$missing" = "$(printf '%s\n' "$@")" ]; echo $?)" \
    "$desc (Mutation): Absatz entfernt → jede Aussage wird als fehlend gemeldet"
}

# ── AK94.1–AK94.3, AK94.5, AK94.7, FS94.1 ───────────────────────────────────────────────────────────────────────────
assert_guarded_94 "#94 AK94.1/AK94.2: Sichtbarkeit in der Fund-Ablage" "$GITWF_94" rule_section_94 "$VISIBILITY_HEAD_94" "${VISIBILITY_94[@]}"
assert_guarded_94 "#94 AK94.3/FS94.1: Formulierungsregel in der Fund-Ablage" "$GITWF_94" rule_section_94 "$WORDING_HEAD_94" "${WORDING_94[@]}"
assert_guarded_94 "#94 AK94.5: Hinweis in INSTALL.md vor dem ersten Einbindungsschritt" "$INSTALL_94" before_first_step_94 "$INSTALL_HEAD_94" "${INSTALL_HINT_94[@]}"

# Hinweis ans Ende der Voraussetzungen verschoben, also hinter `gh repo create`
late_94="$TMP_94/install-late.md"
without_paragraph_94 "$INSTALL_94" "$INSTALL_HEAD_94" \
  | hint="$(only_paragraph_94 "$INSTALL_94" "$INSTALL_HEAD_94")" awk '/^## 2\. / { print ENVIRON["hint"]; print "" } 1' > "$late_94"
assert_true "$([ -z "$(missing_94 "$(prerequisites_94 "$late_94")" "${INSTALL_HINT_94[@]}")" ] \
    && [ -n "$(missing_94 "$(before_first_step_94 "$late_94")" "${INSTALL_HINT_94[@]}")" ]; echo $?)" \
  "#94 AK94.5 (Mutation): Hinweis erst hinter dem ersten Einbindungsschritt → Guard rot"

# ── AK94.4 · die Skills wiederholen die Regel nicht (den Verweis prüft #91 AK2.12) ────────────────────────────────────
# repeats_rule_94 <datei> – 0, wenn die Datei eine Aussage der Formulierungsregel oder des Sichtbarkeitshinweises trägt;
# eine fehlende Datei zählt als Verstoß (fail-closed). Grenze: nur wörtliche Wiederholungen, keine Umformulierungen
repeats_rule_94() {
  local text statement
  [ -r "$1" ] || return 0
  text="$(flat_286 "$1")"
  for statement in "${VISIBILITY_94[@]}" "${WORDING_94[@]}"; do
    grep_in "$text" -qF -- "$statement" && return 0
  done
  return 1
}
for sk_94 in review security-review test refactor codify; do
  assert_true "$(! repeats_rule_94 "$FACTORY_ROOT_94/.claude/commands/$sk_94.md"; echo $?)" "#94 AK94.4: /$sk_94 wiederholt die Regel nicht"
done
{ cat "$FACTORY_ROOT_94/.claude/commands/review.md"; printf '\nIm Fund stehen keine Fachinhalte.\n'; } > "$TMP_94/skill.md"
assert_true "$(repeats_rule_94 "$TMP_94/skill.md"; echo $?)" "#94 AK94.4 (Mutation): Regel in einem Skill wiederholt → Guard rot"
assert_true "$(repeats_rule_94 "$TMP_94/fehlt.md"; echo $?)" "#94 AK94.4: fehlende Skill-Datei zählt als Verstoß (fail-closed)"

# ── AK94.6 · Nachtrag in Factory-ADR-063 ────────────────────────────────────────────────────────────────────────────
adr_flat_94="$(flat_286 "$ADR_94")"
for frag_94 in 'E75 · Sichtbarkeit akzeptiert und dokumentiert' 'E76 · Fund-Text neutral formulieren' 'Config-Schalter, Standard sichtbar' \
    'Config-Schalter, Standard verborgen' 'Automatisch nach Sichtbarkeit' '**Neu zu entscheiden** beim ersten privaten Konsumenten'; do
  assert_contains_286 "$adr_flat_94" "$frag_94" "#94 AK94.6: ADR-063-Nachtrag hält '$frag_94' fest"
done

test_group_finish; exit $?
