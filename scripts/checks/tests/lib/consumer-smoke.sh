#!/usr/bin/env bash
# consumer-smoke.sh – Smoke-Prüfungen der Konsumenten-Teilmenge (Factory-ADR-068 Nachtrag 2026-12-13 E-B2/E-B3)
#
# Wird gesourct, nie direkt ausgeführt – von scripts/checks/tests/consumer-subset-tests.sh (Anwendung) und von
# scripts/checks/tests/factory-lock-110-tests.sh (Mutationsbelege mit Fake-yq und Fake-gate-config.sh). Jede Funktion gibt
# ihre Funde zeilenweise auf stdout aus; leere Ausgabe = in Ordnung. So bleibt die Bewertung (rot oder Hinweis) beim Aufrufer.
#
# Stellt bereit: consumer_run, smoke_report, yq_pin_problem, commands_resolution_problems. Setzt assert_true (lib/assert-helpers.sh) voraus.

# consumer_run <root> – 1 beim Konsumenten (factory.lock im Wurzelverzeichnis, derselbe Maßstab wie factory-self-test.sh), sonst 0
consumer_run() { if [ -f "$1/factory.lock" ]; then echo 1; else echo 0; fi; }

# smoke_report <streng 0|1> <funde> <beschreibung> – streng (Konsument, factory.lock): eine Assertion, rot bei Funden; sonst
# nur ein Hinweis bei Funden (volle Suite im Factory-Repo: der macOS-Hinweis-Job nimmt yq ungepinnt, Factory-ADR-067 §6).
smoke_report() {
  if [ "$1" = 1 ]; then
    assert_true "$([ -z "$2" ]; echo $?)" "$3${2:+ – $2}"
  elif [ -n "$2" ]; then
    echo "  • $3 – Hinweis (nur beim Konsumenten rot): $2"
  fi
}

# yq_pin_problem <install-yq.sh> – Fund, wenn yq fehlt oder nicht die in <install-yq.sh> gepinnte Version meldet
yq_pin_problem() {
  local pin raw ist
  pin="$(sed -nE 's/^YQ_VERSION="(v[0-9]+\.[0-9]+\.[0-9]+)"$/\1/p' "$1" 2>/dev/null)"
  [ -n "$pin" ] || { echo "kein Versions-Pin YQ_VERSION in $1"; return 0; }
  command -v yq >/dev/null 2>&1 || { echo "yq fehlt (Soll: $pin)"; return 0; }
  raw="$(yq --version 2>&1 | head -1)"
  ist="$(printf '%s\n' "$raw" | sed -nE 's/.*(v[0-9]+\.[0-9]+\.[0-9]+).*/\1/p' | head -1)"
  [ "$ist" = "$pin" ] || echo "yq hat nicht die gepinnte Version (Soll: $pin, Ist: ${raw:-keine Ausgabe})"
}

# _layer_command <root> <schlüssel> – Orakel: der Wert, den die Schichtung für commands.<schlüssel> ergeben muss. Die
# Schichten werden einzeln gelesen (der Override gewinnt, auch mit leerem Wert), unabhängig von gate-config.sh.
_layer_command() {
  # Schlüssel über env(K): ein Bindestrich oder Sonderzeichen im Schlüssel einer Konsumenten-Config wird kein yq-Ausdruck
  if [ -f "$1/factory.config.yml" ] && [ "$(K="$2" yq '.commands | has(env(K))' "$1/factory.config.yml" 2>/dev/null)" = true ]; then
    K="$2" yq '.commands[env(K)] // ""' "$1/factory.config.yml"
  else
    K="$2" yq '.commands[env(K)] // ""' "$1/factory.defaults.yml"
  fi
}

# _gate_resolved <root> <scripts-dir> <schlüssel> – was gate_command aus <scripts-dir>/lib/gate-config.sh auflöst, ohne Env-Override
_gate_resolved() {
  env -u "FACTORY_$(printf '%s' "$3" | tr '[:lower:]' '[:upper:]')_COMMAND" bash -c \
    'FACTORY_DIR="$1"; source "$2/lib/gate-config.sh"; gate_command "$3" optional' _ "$1" "$2" "$3"
}

# commands_resolution_problems <root> <scripts-dir> – je commands-Schlüssel aus Defaults ∪ Config ein Fund, wenn die Gates
# einen anderen Wert auflösen als das Orakel; dazu ein Fund, wenn die geschichtete Config nicht lädt (schemaVersion leer).
commands_resolution_problems() {
  local root="$1" scripts="$2" keys key want got
  [ -n "$(FACTORY_DIR="$root" bash -c 'source "$1/lib/gate-config.sh"; factory_cfg schemaVersion' _ "$scripts" 2>/dev/null)" ] ||
    echo "die geschichtete Config lädt nicht (schemaVersion leer)"
  keys="$(for f in "$root/factory.defaults.yml" "$root/factory.config.yml"; do
            [ -f "$f" ] && yq '(.commands // {}) | keys | .[]' "$f" 2>/dev/null
          done | sort -u)"
  [ -n "$keys" ] || { echo "keine commands-Schlüssel in factory.defaults.yml/factory.config.yml"; return 0; }
  while IFS= read -r key; do
    want="$(_layer_command "$root" "$key")"; got="$(_gate_resolved "$root" "$scripts" "$key")"
    [ "$want" = "$got" ] || echo "commands.$key: Soll '$want', Ist '$got'"
  done <<< "$keys"
}
