#!/usr/bin/env bash
# factory-lock-92-tests.sh – Testgruppe Factory-Issue #92: neues Projekt per `factory-sync.sh --init <version>` (Factory-ADR-063,
# Nachtrag 2026-12-05 „Neuprojekt per --init", E51–E58) – Aufruf-Kombinationen, Vorbedingungen (leer = nur `.git`), Abbruch
# und Rückbau, Vorlagen aus der aufrufenden Kopie, Quell-Repo aus deren Config, Hook-Installation zuletzt (vormals die
# nothra/tch-gastro-services#262-Fälle am früheren Init-Skript, ADR-042).
#
# Läuft als eigener Teilprozess der Suite scripts/checks/tests/run-tests.sh (Factory-ADR-066) und ist allein startbar:
#   bash scripts/checks/tests/factory-lock-92-tests.sh
# Konsumenten-neutral (Factory-ADR-064 D6): die aufrufende Kopie ist eine Fixture mit eigener `templates/`; die echten Vorlagen
# dieses Repos prüft die Projekt-Suite (Happy Path AK2.7b, Drift-Guard AK92.1). Offline: Fixture-Upstream und -Release über
# FACTORY_UPSTREAM_GIT_URL/FACTORY_RELEASE_BASE_URL (`file://`).

set -uo pipefail

TESTS_DIR_92="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for lib_92 in assert-helpers test-groups factory-lock-fixtures; do
  # shellcheck source=/dev/null
  source "$TESTS_DIR_92/lib/$lib_92.sh" || { echo "$(basename "$0"): Helfer-Lib nicht ladbar: lib/$lib_92.sh (fail-closed)" >&2; exit 2; }
done

# jq-Filter: Manifest ohne die Vorlagen (templates/ liefert nur die aufrufende Kopie, nie ein Release).
WITHOUT_TEMPLATES_92='.files |= map(select(.path | startswith("templates/") | not))'

echo ""
echo "Factory-Issue #92: neues Projekt per factory-sync.sh --init:"

# Das Quell-Repo kommt aus upstream.repo der aufrufenden Kopie (yq, fl_upstream_repo); ohne yq entfällt die Gruppe.
if [ "$HAS_YQ" -ne 1 ]; then
  skip_yq "#92: factory-sync.sh --init"
  test_group_finish; exit $?
fi

# Hash-Helfer der Abholung (fl_hash_paths, fl_manifest_tsv, fl_diff_hashes) für den Vergleich mit dem Manifest
# shellcheck source=../../lib/factory-lock.sh
source "$FACTORY_ROOT/scripts/lib/factory-lock.sh" || { echo "factory-lock-92: scripts/lib/factory-lock.sh nicht ladbar (fail-closed)" >&2; exit 2; }

# ── Vorlage: Fixture-Upstream (Tag v1.0.0) mit Release-Manifest und eine aufrufende Kopie mit templates/ ───────────────
# build_template_92 <dir> – U (Upstream), R (Release-Base), K (aufrufende Kopie, selbst ein Git-Repo). Der Tag trägt eine
# eigene, abweichende templates/README.md (wie das echte Factory-Repo, aber nicht im Manifest – templates/** ist Seite
# `project`): so unterscheidet AK92.5 „Vorlage aus der aufrufenden Kopie" von „aus dem Tag-Klon".
build_template_92() {
  local u="$1/U" r="$1/R" k="$1/K" m
  mkdir -p "$u/docs/factory" "$u/scripts" "$u/.claude" "$u/templates"
  git -C "$u" init -q -b main
  printf '# Development Factory · v1.0.0\n' > "$u/docs/factory/FACTORY.md"
  printf '#!/usr/bin/env bash\necho tool v1\n' > "$u/scripts/tool.sh"
  cp "$FACTORY_ROOT/scripts/install-hooks.sh" "$u/scripts/install-hooks.sh"
  printf '{"permissions":{"allow":["Bash(a)"]}}\n' > "$u/.claude/settings.factory.json"
  printf 'factory-ignore/\n' > "$u/docs/factory/gitignore.factory"
  printf '# {{PROJECT_NAME}}\nVorlage-README-aus-dem-Tag\n' > "$u/templates/README.md"
  git -C "$u" add -A && git_23 -C "$u" commit -q -m v1 && git -C "$u" tag v1.0.0
  m="$r/v1.0.0/factory-release.json"
  mk_manifest_23 "$u" v1.0.0 "$m"
  jq "$WITHOUT_TEMPLATES_92" "$m" > "$m.x" && mv "$m.x" "$m"

  mkdir -p "$k/scripts/checks" "$k/scripts/lib" "$k/templates/.claude"
  cp "$FACTORY_ROOT/scripts/factory-sync.sh" "$k/scripts/"
  cp "$FACTORY_ROOT/scripts/checks/factory-integrity-check.sh" "$FACTORY_ROOT/scripts/checks/customization-points.txt" "$k/scripts/checks/"
  cp "$FACTORY_ROOT/scripts/lib/factory-lock.sh" "$FACTORY_ROOT/scripts/lib/gate-config.sh" "$k/scripts/lib/"
  printf 'upstream:\n  repo: nothra/dev-factory\n' > "$k/factory.defaults.yml"
  printf '# {{PROJECT_NAME}}\nVorlage-README-92\n' > "$k/templates/README.md"
  printf '# {{PROJECT_NAME}}\n@docs/factory/FACTORY.md\n' > "$k/templates/CLAUDE.md"
  printf '{"permissions":{"allow":["Edit(p)"]}}\n' > "$k/templates/.claude/settings.project.json"
  printf 'projekt-ignore/\n' > "$k/templates/.gitignore.project"
  git -C "$k" init -q -b main && git -C "$k" add -A && git_23 -C "$k" commit -q -m kopie
}
# Eigenes Temp-Verzeichnis T23 (physischer Pfad: --init vergleicht und schreibt über `pwd -P`) und Vorlage über die Lib
factory_lock_setup build_template_92

# world_92 <name> – frische Kopie der Vorlage (world_23) + leeres Ziel-Repo (nur .git); setzt U92/R92/K92/TG92/HOOKS92
world_92() {
  world_23 "$1"
  U92="$U23"; R92="$R23"; K92="$T23/$1/K"; TG92="$T23/$1/target"
  mkdir -p "$TG92" && git -C "$TG92" init -q -b main
  HOOKS92="$(hooks_92 "$TG92")"
}
# init_92 <ziel> <argumente…> – --init der aufrufenden Kopie im Ziel (cwd), offline umgelenkt; ein geerbtes FACTORY_DIR
# zählt nicht (E51), deshalb hier bewusst entfernt – ein eigener Fall setzt es gezielt.
init_92() {
  local dir="$1"; shift
  (cd "$dir" && env -u FACTORY_DIR FACTORY_UPSTREAM_GIT_URL="file://$U92" FACTORY_RELEASE_BASE_URL="file://$R92" \
    bash "$K92/scripts/factory-sync.sh" "$@") 2>&1
}
hooks_92() { (cd "$1/.git" && find hooks -print 2>/dev/null | LC_ALL=C sort | tr '\n' ' '); }
# untouched_92 <ziel> – nur .git im Wurzelverzeichnis und .git/hooks unverändert gegenüber dem Anlegen der Welt
untouched_92() { [ "$(ls -A "$1")" = ".git" ] && [ "$(hooks_92 "$1")" = "$HOOKS92" ]; }
# netlog_92 – curl-Stub, der jeden Aufruf protokolliert und scheitert; setzt NETBIN92/NETLOG92
netlog_92() {
  NETBIN92="$(mktemp -d "$T23/net.XXXXXX")"; NETLOG92="$NETBIN92/calls.log"; : > "$NETLOG92"
  printf '#!/bin/sh\necho "$*" >> "%s"\nexit 1\n' "$NETLOG92" > "$NETBIN92/curl"; chmod +x "$NETBIN92/curl"
}
# files_92 <wurzel> – alle Dateien und Symlinks außer .git, relativ, sortiert
files_92() { (cd "$1" && find . -path ./.git -prune -o \( -type f -o -type l \) -print | sed 's|^\./||' | LC_ALL=C sort); }
manifest_paths_92() { jq -r '.files[].path' "$R92/v1.0.0/factory-release.json"; }
template_paths_92() { (cd "$K92/templates" && find . \( -type f -o -type l \) -print | sed 's|^\./||' | LC_ALL=C sort); }
mut_manifest_92() { mut_manifest_23 v1.0.0 "$1"; }

# ── AK2.7a · Aufsetzen in einem leeren Repo ─────────────────────────────────────────────────────────────────────────────
world_92 ok
out_92="$(init_92 "$TG92" --init v1.0.0)"; rc_92=$?
assert_exit 0 "$rc_92" "#92 AK2.7a: --init v1.0.0 in einem leeren Repo → Exit 0"
want_92="$( { manifest_paths_92; template_paths_92; printf '%s\n' factory.lock .claude/settings.json .gitignore; } | LC_ALL=C sort -u)"
assert_true "$([ "$(files_92 "$TG92")" = "$want_92" ]; echo $?)" \
  "#92 AK2.7a: genau Manifest-Dateien + Vorlagen + factory.lock + zusammengesetzte Dateien, keine weitere Datei"
# Fail-closed: scheitert das Hashen (Datei fehlt), ist der Vergleich rot statt „keine Abweichung“ auf leerer Eingabe
if have_92="$(manifest_paths_92 | fl_hash_paths "$TG92" 2>/dev/null)" && [ -n "$have_92" ]; then
  mism_92="$(fl_diff_hashes <(fl_manifest_tsv "$R92/v1.0.0/factory-release.json") <(printf '%s\n' "$have_92"))"
else
  mism_92="Hashen gescheitert"
fi
assert_true "$([ -z "$mism_92" ]; echo $?)" "#92 AK2.7a (1): jede Manifest-Datei mit dem Manifest-Hash"
cmp -s "$TG92/factory.lock" "$R92/v1.0.0/factory-release.json"
assert_true "$?" "#92 AK2.7a (2): factory.lock ist eine Byte-Kopie des Manifests"
tpl_ok_92=0
while IFS= read -r p_92; do cmp -s "$K92/templates/$p_92" "$TG92/$p_92" || tpl_ok_92=1; done <<< "$(template_paths_92)"
assert_true "$tpl_ok_92" "#92 AK2.7a (3)/AK92.5: jede Vorlage aus templates/ der aufrufenden Kopie liegt unverändert am Zielpfad"
assert_absent "$(cat "$TG92/README.md" 2>/dev/null)" 'Vorlage-README-aus-dem-Tag' "#92 AK92.5: README.md stammt nicht aus templates/ des Tag-Klons"
assert_contains_286 "$out_92" '✓ Factory v1.0.0 eingebunden' "#92 AK2.7a: Erfolgsmeldung nach der Hook-Installation"
FACTORY_DIR="$TG92" bash "$K92/scripts/factory-sync.sh" --compose --check >/dev/null 2>&1
assert_exit 0 "$?" "#92 AK2.7a (4): settings.json und .gitignore entsprechen den Fragmenten (--compose --check)"
hooks_ok_92=0
for h_92 in pre-commit pre-push commit-msg; do [ -x "$TG92/.git/hooks/$h_92" ] || hooks_ok_92=1; done
assert_true "$hooks_ok_92" "#92 AK2.7a (5)/nothra/tch-gastro-services#262 AK8: Hooks pre-commit, pre-push, commit-msg installiert (install-hooks.sh lief wirklich)"
git -C "$TG92" rev-parse -q --verify HEAD >/dev/null 2>&1
assert_true "$([ $? -ne 0 ]; echo $?)" "#92 AK2.7a: nichts committet (kein HEAD-Commit)"
assert_absent "$out_92" 'Bootstrap unvollständig' "nothra/tch-gastro-services#262: kein Unvollständig-Banner bei erfolgreicher Hook-Installation (Gegenprobe)"
assert_true "$([ "$(jq -r .repo "$TG92/factory.lock")" = nothra/dev-factory ]; echo $?)" "#92 AK92.4: factory.lock nennt das Quell-Repo der aufrufenden Kopie"

# AK92.4/E51: Quell-Repo aus der Config der aufrufenden Kopie, ein geerbtes FACTORY_DIR zeigt nicht auf das Ziel
world_92 fork
printf 'upstream:\n  repo: acme/factory-fork\n' > "$K92/factory.defaults.yml"
mut_manifest_92 '.repo = "acme/factory-fork"'
mkdir -p "$T23/fork/fremd"; printf 'upstream:\n  repo: evil/elsewhere\n' > "$T23/fork/fremd/factory.defaults.yml"
out_92="$(cd "$TG92" && FACTORY_DIR="$T23/fork/fremd" FACTORY_UPSTREAM_GIT_URL="file://$U92" FACTORY_RELEASE_BASE_URL="file://$R92" \
  bash "$K92/scripts/factory-sync.sh" --init v1.0.0 2>&1)"; rc_92=$?
assert_exit 0 "$rc_92" "#92 AK92.4: upstream.repo der aufrufenden Kopie (Fork) gilt, ein geerbtes FACTORY_DIR nicht"
assert_true "$([ "$(jq -r .repo "$TG92/factory.lock" 2>/dev/null)" = acme/factory-fork ]; echo $?)" "#92 AK92.4: factory.lock nennt das Fork-Repo"
assert_true "$([ ! -e "$T23/fork/fremd/factory.lock" ]; echo $?)" "#92 E51: in das per FACTORY_DIR genannte Verzeichnis wird nichts geschrieben"
world_92 badslug
printf 'upstream:\n  repo: ../x\n' > "$K92/factory.defaults.yml"
init_92 "$TG92" --init v1.0.0 >/dev/null; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.4: upstream.repo der Kopie ohne gültigen Slug → Exit 1"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 AK92.4: ungültiger Slug → Ziel-Repo unverändert"

# ── AK92.7 · ungültige Argument-Kombinationen ─────────────────────────────────────────────────────────────────────────
world_92 args
netlog_92
for args_92 in "--init" "--init v1.0.0 --adopt" "--init v1.0.0 --compose" "--init v1.0.0 --check" "--init v1.0.0 v2.0.0" "--init 1.0.0" "--init v1.0"; do
  # shellcheck disable=SC2086 # Argumentliste bewusst aufgeteilt
  out_92="$(PATH="$NETBIN92:$PATH" init_92 "$TG92" $args_92)"; rc_92=$?
  assert_exit 1 "$rc_92" "#92 AK92.7: '$args_92' → Exit 1"
  assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 AK92.7: '$args_92' → nichts geschrieben"
done
assert_contains_286 "$(PATH="$NETBIN92:$PATH" init_92 "$TG92" --init v1.0.0 --adopt)" '--init <version>' "#92 AK92.7: die Meldung zeigt den Verwendungshinweis mit --init"
assert_true "$([ ! -s "$NETLOG92" ]; echo $?)" "#92 AK92.7: kein Netzzugriff bei ungültigen Argumenten"

# ── AK2.7d · Vorbedingungen verletzt → Exit 1, Grund genannt, nichts geschrieben, vor jedem Netzzugriff ───────────────
world_92 pre
netlog_92
pre_92() { # <welt-ziel> <beschreibung> <erwartete-phrase>
  local out rc
  out="$(PATH="$NETBIN92:$PATH" init_92 "$1" --init v1.0.0)"; rc=$?
  assert_exit 1 "$rc" "#92 AK2.7d: $2 → Exit 1"
  assert_contains_286 "$out" "$3" "#92 AK2.7d: $2 → Meldung nennt '$3'"
}
snapshot_92() { (cd "$1" && find . -print | LC_ALL=C sort; snap_23 "$1"); }
printf '{}\n' > "$TG92/factory.lock"; before_92="$(snapshot_92 "$TG92")"
pre_92 "$TG92" "(a) factory.lock vorhanden" 'trägt schon eine Factory-Version'
assert_true "$([ "$before_92" = "$(snapshot_92 "$TG92")" ]; echo $?)" "#92 AK2.7d (a): nichts geschrieben"
rm "$TG92/factory.lock"
for entry_92 in "README.md|datei" ".env|datei" "leer-dir|dir" "link|symlink" "geheim.log|ignoriert"; do
  name_92="${entry_92%%|*}"
  case "${entry_92#*|}" in
    datei) printf 'x\n' > "$TG92/$name_92" ;;
    dir) mkdir "$TG92/$name_92" ;;
    symlink) ln -s /etc/hosts "$TG92/$name_92" ;;
    ignoriert) printf '%s\n' "$name_92" >> "$TG92/.git/info/exclude"; printf 'x\n' > "$TG92/$name_92" ;;
  esac
  before_92="$(snapshot_92 "$TG92")"
  pre_92 "$TG92" "(b)/FS92.5 nur ${entry_92#*|} '$name_92'" "$name_92"
  assert_true "$([ "$before_92" = "$(snapshot_92 "$TG92")" ]; echo $?)" "#92 AK2.7d (b): nur ${entry_92#*|} → nichts geschrieben"
  rm -rf "${TG92:?}/$name_92"
done
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 AK2.7d (b): .git/hooks nach allen Fällen unverändert"
mkdir -p "$T23/pre/sub-repo/unter"; git -C "$T23/pre/sub-repo" init -q -b main
pre_92 "$T23/pre/sub-repo/unter" "(c) Unterverzeichnis eines Repos" 'kein Git-Repo-Wurzelverzeichnis'
assert_true "$([ -z "$(ls -A "$T23/pre/sub-repo/unter")" ]; echo $?)" "#92 AK2.7d (c): Unterverzeichnis → nichts geschrieben"
mkdir -p "$T23/pre/kein-repo"
pre_92 "$T23/pre/kein-repo" "(c) kein Git-Repo" 'kein Git-Repo-Wurzelverzeichnis'
assert_true "$([ -z "$(ls -A "$T23/pre/kein-repo")" ]; echo $?)" "#92 AK2.7d (c): kein Repo → nichts geschrieben"
before_92="$(snapshot_92 "$K92")"
pre_92 "$K92" "(d) Ziel ist die aufrufende Kopie" 'aufrufende Kopie'
assert_true "$([ "$before_92" = "$(snapshot_92 "$K92")" ]; echo $?)" "#92 AK2.7d (d): aufrufende Kopie unverändert"
assert_true "$([ ! -s "$NETLOG92" ]; echo $?)" "#92 AK2.7d: alle Vorbedingungen werden vor jedem Netzzugriff geprüft (curl nie aufgerufen)"

# ── FS92.3 · Vorlagen der aufrufenden Kopie ungültig → Exit 1 vor jedem Schreiben ─────────────────────────────────────
world_92 tpl1
rm -rf "$K92/templates"
out_92="$(init_92 "$TG92" --init v1.0.0)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 FS92.3: templates/ fehlt in der aufrufenden Kopie → Exit 1"
assert_contains_286 "$out_92" 'templates/' "#92 FS92.3: Meldung nennt templates/"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 FS92.3: templates/ fehlt → nichts geschrieben"
world_92 tpl2
printf 'x\n' > "$K92/templates/notiz.txt"
out_92="$(init_92 "$TG92" --init v1.0.0)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 FS92.3: Vorlage mit Zielpfad außerhalb customization-points.txt → Exit 1"
assert_contains_286 "$out_92" 'notiz.txt' "#92 FS92.3: Meldung nennt die unzulässige Vorlage"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 FS92.3: unzulässige Vorlage → nichts geschrieben"
world_92 tpl3
rm "$K92/templates/README.md"; ln -s /etc/hosts "$K92/templates/README.md"
init_92 "$TG92" --init v1.0.0 >/dev/null; rc_92=$?
assert_exit 1 "$rc_92" "#92 FS92.3: Vorlage ist ein Symlink → Exit 1"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 FS92.3: Vorlage als Symlink → nichts geschrieben"
world_92 tpl4
mut_manifest_92 '.files += [{path: "README.md", sha256: ("0" * 64)}]'
init_92 "$TG92" --init v1.0.0 >/dev/null; rc_92=$?
assert_exit 1 "$rc_92" "#92 FS92.3/FS92.2: Manifest liefert den Zielpfad einer Vorlage (Anpassungsstelle) → Exit 1"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 FS92.3/FS92.2: Vorlagen-Zielpfad im Manifest → nichts geschrieben"
world_92 tpl5
rm "$K92/templates/.gitignore.project"
init_92 "$TG92" --init v1.0.0 >/dev/null; rc_92=$?
assert_exit 1 "$rc_92" "#92 FS92.3: Vorlage eines Projekt-Fragments fehlt (.gitignore.project) → Exit 1"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 FS92.3: fehlendes Projekt-Fragment → nichts geschrieben"

# ── AK92.6 / FS92.1 / FS92.2 / FS92.4 · Fehler beim Abholen → Ziel-Repo bleibt leer ──────────────────────────────────
world_92 f1; rm -rf "$R92/v1.0.0"
out_92="$(init_92 "$TG92" --init v1.0.0)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 FS92.1: Tag ohne Release → Exit 1"
assert_contains_286 "$out_92" 'nicht eingebunden' "#92 FS92.1: Meldung „nicht eingebunden“"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 FS92.1: Tag ohne Release → Ziel-Repo leer"
world_92 f2; mut_manifest_92 '.schema = 2'
init_92 "$TG92" --init v1.0.0 >/dev/null; rc_92=$?
assert_exit 1 "$rc_92" "#92 FS92.1: Manifest ungültig → Exit 1"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 FS92.1: Manifest ungültig → Ziel-Repo leer"
world_92 f3; git -C "$U92" tag -d v1.0.0 >/dev/null
init_92 "$TG92" --init v1.0.0 >/dev/null; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.6: Tag-Klon scheitert → Exit 1"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 AK92.6: Tag-Klon scheitert → Ziel-Repo leer"
world_92 f4; mut_manifest_92 '.files[0].sha256 = ("0" * 64)'
init_92 "$TG92" --init v1.0.0 >/dev/null; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.6: Hash-Prüfung scheitert → Exit 1"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 AK92.6: Hash-Prüfung scheitert → Ziel-Repo leer"
world_92 f5; mut_manifest_92 '.files += [{path: "tasks/x.md", sha256: ("0" * 64)}]'
out_92="$(init_92 "$TG92" --init v1.0.0)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 FS92.2: Manifest liefert einen Projektbereich-Pfad → Exit 1"
assert_contains_286 "$out_92" 'Projektbesitz' "#92 FS92.2: abgelehnt wie im Abhol-Modus"
assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 FS92.2: Projektbereich-Pfad → Ziel-Repo leer"
for tools_92 in "jq" "yq" "shasum sha256sum" "curl" "git"; do
  world_92 "t${tools_92// /-}"
  # shellcheck disable=SC2086 # Werkzeugliste bewusst aufgeteilt
  out_92="$(PATH="$(stubs_23 $tools_92):$PATH" init_92 "$TG92" --init v1.0.0)"; rc_92=$?
  assert_exit 1 "$rc_92" "#92 FS92.4: Werkzeug '$tools_92' scheitert → Exit 1"
  assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 FS92.4: Werkzeug '$tools_92' scheitert → nichts geschrieben"
done

# Abbruch während der Übernahme: ein cp-Stub lässt die dritte Schreiboperation ins Ziel scheitern (Schreibfehler) bzw. sendet
# dem Skript nach ihr SIGTERM. Davor sind schon Dateien geschrieben – der Rückbau muss sie entfernen.
cpstub_92() { # <modus fail|TERM> → setzt CPBIN92
  CPBIN92="$(mktemp -d "$T23/cp.XXXXXX")"
  cat > "$CPBIN92/cp" <<STUB
#!/usr/bin/env bash
last="\${@: -1}"
case "\$last" in
  "$TG92"/*)
    n=\$(( \$(cat "$CPBIN92/n" 2>/dev/null || echo 0) + 1 )); echo "\$n" > "$CPBIN92/n"
    if [ "\$n" -eq 3 ]; then
      [ "$1" = fail ] && exit 1
      /bin/cp "\$@"; kill -$1 "\$PPID"; exit 0
    fi ;;
esac
exec /bin/cp "\$@"
STUB
  chmod +x "$CPBIN92/cp"
}
# SIGINT nicht eigens: dieselbe trap-Zeile wie SIGTERM, und läuft die Gruppe als Hintergrundjob (parallele Suite), erbt
# factory-sync.sh SIGINT als ignoriert – bash kann das nicht zurücksetzen, der Fall wäre je nach Startart rot.
for mode_92 in fail TERM; do
  world_92 "abort-$mode_92"; cpstub_92 "$mode_92"
  out_92="$(PATH="$CPBIN92:$PATH" init_92 "$TG92" --init v1.0.0)"; rc_92=$?
  assert_true "$([ "$rc_92" -ne 0 ]; echo $?)" "#92 AK92.6: Abbruch ($mode_92) während der Übernahme → Exit ≠ 0"
  assert_true "$([ "$(cat "$CPBIN92/n" 2>/dev/null)" -ge 3 ]; echo $?)" "#92 AK92.6: Abbruch ($mode_92) erst nach zwei geschriebenen Dateien (der Test greift wirklich in Phase 2)"
  assert_contains_286 "$out_92" 'stelle den vorherigen Stand wieder her' "#92 AK92.6: Abbruch ($mode_92) → Rückbau läuft"
  assert_true "$(untouched_92 "$TG92"; echo $?)" "#92 AK92.6: Abbruch ($mode_92) → Ziel-Repo wieder leer (nur .git, keine Hooks)"
done

# ── AK92.8 / nothra/tch-gastro-services#262 · install-hooks.sh scheitert fail-closed → Exit ≠ 0, Banner, Dateien bleiben ────────────────────────
world_92 hooks
git -C "$TG92" config core.hooksPath .husky
out_92="$(init_92 "$TG92" --init v1.0.0)"; rc_92=$?
assert_true "$([ "$rc_92" -ne 0 ]; echo $?)" "nothra/tch-gastro-services#262/#92 AK92.8: fail-closed Abbruch des Installers → --init endet mit Exit ≠ 0"
assert_contains_286 "$out_92" 'Bootstrap unvollständig – keine Git-Hooks' "nothra/tch-gastro-services#262/#92 AK92.8: Banner nennt den fehlgeschlagenen Hook-Schritt"
assert_contains_286 "$out_92" 'bash scripts/install-hooks.sh' "nothra/tch-gastro-services#262/#92 AK92.8: Meldung nennt den Befehl zum Nachziehen"
assert_contains_286 "$out_92" 'core.hooksPath' "nothra/tch-gastro-services#262 AK8: die Meldung von install-hooks.sh selbst erscheint (der Installer lief wirklich)"
assert_absent "$out_92" '✓ Factory' "nothra/tch-gastro-services#262/#92 AK92.8: keine Erfolgsmeldung ohne Hooks"
assert_true "$([ -f "$TG92/factory.lock" ] && [ -f "$TG92/scripts/tool.sh" ] && [ -f "$TG92/README.md" ]; echo $?)" \
  "#92 AK92.8/E56: die übernommenen Dateien bleiben (kein Rückbau)"
assert_true "$([ ! -e "$TG92/.git/hooks/pre-commit" ]; echo $?)" "#92 AK92.8: keine Hooks installiert"

# ── AK92.14 (E59): erster Commit eines neuen Projekts – pre-commit.sh scannt unveränderte übernommene Dateien nicht ───
# Der erste Commit staged die ganze Factory; deren Texte nennen Debug-/Credential-Muster. Die Inhalts-Checks gelten dem
# Projekt-Diff; unveränderte übernommene Dateien deckt das Integritäts-Gate (Check 5a) über die Hashes aus factory.lock ab.
world_92 pc
{ mkdir -p "$U92/scripts/checks" "$U92/scripts/lib" \
  && cp "$FACTORY_ROOT/scripts/checks/pre-commit.sh" "$FACTORY_ROOT/scripts/checks/factory-integrity-check.sh" \
       "$FACTORY_ROOT/scripts/checks/customization-points.txt" "$U92/scripts/checks/" \
  && cp "$FACTORY_ROOT/scripts/lib/gate-config.sh" "$FACTORY_ROOT/scripts/lib/factory-lock.sh" \
       "$FACTORY_ROOT/scripts/lib/content-guard.sh" "$U92/scripts/lib/" \
  && cp "$FACTORY_ROOT/scripts/factory-sync.sh" "$U92/scripts/"; } \
  || { echo "factory-lock-92: Aufbau der pre-commit-Welt gescheitert (fail-closed)" >&2; exit 2; }
# Literale geteilt ('console''.log', 'api''_key'): die Muster entstehen erst in der Datei, nicht im Diff dieses Tests.
# Die Umlaut-Datei prüft Pfade, die git sonst gequotet ausgibt (core.quotePath).
UML_92="docs/factory/$(printf 'r\303\244tsel.md')"
BEISPIEL_92="$(printf '%s\n' 'console''.log("factory-doku")' 'api''_key = "abcdefghijkl"')"
printf '%s\n' "$BEISPIEL_92" > "$U92/scripts/beispiel.txt"
printf 'harmlos\n' > "$U92/$UML_92"
git -C "$U92" add -A && git_23 -C "$U92" commit -q -m v1-pc && git -C "$U92" tag -f v1.0.0 >/dev/null
mk_manifest_23 "$U92" v1.0.0 "$R92/v1.0.0/factory-release.json"
mut_manifest_92 "$WITHOUT_TEMPLATES_92"
init_92 "$TG92" --init v1.0.0 >/dev/null; rc_92=$?
assert_exit 0 "$rc_92" "#92 AK92.14 (Vorbedingung): --init mit pre-commit.sh und Beispieltext im Release → Exit 0"
precommit_92() { (cd "$TG92" && env -u FACTORY_DIR FACTORY_LINT_COMMAND=true bash scripts/checks/pre-commit.sh 2>&1); }
git -C "$TG92" add -A
out_92="$(precommit_92)"; rc_92=$?
assert_exit 0 "$rc_92" "#92 AK92.14: erster Commit (ganze Factory gestaged) besteht pre-commit.sh trotz Mustern in übernommenen Dateien"
[ "$rc_92" -eq 0 ] || printf '%s\n' "$out_92" | sed 's/^/      /'
assert_contains_286 "$out_92" 'Keine Debug-Statements' "#92 AK92.14: Debug-Check lief (grün) statt übersprungen"
printf '%s\n' 'console''.log("projekt")' > "$TG92/app.js"; git -C "$TG92" add app.js
out_92="$(precommit_92)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.14 (Mutation): Debug-Statement in einer Projektdatei blockiert weiterhin"
assert_contains_286 "$out_92" 'Debug-Statements gefunden' "#92 AK92.14 (Mutation): Meldung nennt das Debug-Statement"
git -C "$TG92" rm -q --cached app.js && rm -f "$TG92/app.js"
printf '%s\n' 'pass''word = "geheim-geheim"' >>"$TG92/scripts/beispiel.txt"; git -C "$TG92" add scripts/beispiel.txt
out_92="$(precommit_92)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.14 (Mutation): geänderte übernommene Datei wird wieder auf Credentials gescannt"
assert_contains_286 "$out_92" 'Mögliche hardkodierte Credentials' "#92 AK92.14 (Mutation): Credential-Check greift bei geänderter übernommener Datei"
printf '%s\n' "$BEISPIEL_92" > "$TG92/scripts/beispiel.txt"   # Arbeitsbaum = Lock, Index geändert
out_92="$(precommit_92)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.14 (Mutation): gestagte Änderung bei unverändertem Arbeitsbaum wird gescannt (Index ≠ Arbeitsbaum)"
assert_contains_286 "$out_92" 'Mögliche hardkodierte Credentials' "#92 AK92.14 (Mutation): Credential im Index trotz unverändertem Arbeitsbaum erkannt"
git -C "$TG92" add scripts/beispiel.txt
precommit_92 >/dev/null
assert_exit 0 "$?" "#92 AK92.14: Index wieder = Arbeitsbaum = Lock → wieder grün (Gegenprobe der Mutationen)"

# Maßgeblich ist das gestagte factory.lock: ein nur im Arbeitsbaum nachgezogener Lock-Hash nimmt nichts aus dem Scan.
cp "$TG92/factory.lock" "$T23/lock-92.bak"
printf '%s\n' 'pass''word = "geheim-geheim"' >>"$TG92/scripts/beispiel.txt"; git -C "$TG92" add scripts/beispiel.txt
hash_92="$(shasum -a 256 < "$TG92/scripts/beispiel.txt" | cut -c1-64)"
jq --arg h "$hash_92" '(.files[] | select(.path == "scripts/beispiel.txt") | .sha256) = $h' "$T23/lock-92.bak" > "$TG92/factory.lock"
out_92="$(precommit_92)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.14 (Mutation): Hash nur im Arbeitsbaum-factory.lock nachgezogen → geänderte Datei wird gescannt"
assert_contains_286 "$out_92" 'Mögliche hardkodierte Credentials' "#92 AK92.14 (Mutation): Credential trotz nachgezogenem, nicht gestagtem Lock erkannt"
git -C "$TG92" add factory.lock
precommit_92 >/dev/null
assert_exit 0 "$?" "#92 AK92.14: dasselbe Lock gestaged → Ausnahme greift (Gegenprobe: entscheidend ist der Index-Stand des Locks)"
cp "$T23/lock-92.bak" "$TG92/factory.lock"; printf '%s\n' "$BEISPIEL_92" > "$TG92/scripts/beispiel.txt"
git -C "$TG92" add factory.lock scripts/beispiel.txt
git -C "$TG92" rm -q --cached factory.lock
out_92="$(precommit_92)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.14: factory.lock nicht gestaged → keine Ausnahme, voller Scan"
assert_contains_286 "$out_92" 'Mögliche hardkodierte Credentials' "#92 AK92.14: ohne gestagtes Lock werden übernommene Dateien gescannt"
assert_absent "$out_92" 'nicht anwendbar' "#92 AK92.14: fehlendes Lock ist kein Fehlerfall (keine Rückfall-Warnung, wie im Factory-Repo)"
printf '{}\n' > "$TG92/factory.lock"; git -C "$TG92" add factory.lock
out_92="$(precommit_92)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.14: ungültiges gestagtes factory.lock → voller Scan"
assert_contains_286 "$out_92" 'nicht anwendbar' "#92 AK92.14: Rückfall auf den vollen Scan wird gemeldet"
assert_contains_286 "$out_92" 'Mögliche hardkodierte Credentials' "#92 AK92.14: ungültiges Lock → übernommene Dateien werden gescannt"
cp "$T23/lock-92.bak" "$TG92/factory.lock"; git -C "$TG92" add factory.lock
out_92="$(precommit_92)"; rc_92=$?
assert_exit 0 "$rc_92" "#92 AK92.14: Lock wiederhergestellt → wieder grün"
# AK92.15 (Security-Review #92): die Ausnahme ist sichtbar, und ein gegenüber HEAD neues/geändertes Lock wird benannt.
assert_contains_286 "$out_92" 'vom Inhalts-Scan ausgenommen' "#92 AK92.15: Ausnahme wird mit Anzahl gemeldet (nicht still)"
assert_contains_286 "$out_92" 'gegenüber HEAD neu oder geändert' "#92 AK92.15: erster Commit (kein HEAD-Lock) → Warnung, dass die Ausnahme auf einem ungeprüften Lock beruht"

# AK92.15: ein im gestagten Lock ergänzter Pfad in einem Projektbereich oder an einer Anpassungsstelle nimmt nichts aus
# dem Scan – sonst reichte ein von Hand eingetragener Hash, um eine Projektdatei am Credential-Check vorbeizuführen.
lock_add_92() { # <pfad> – trägt Pfad + SHA-256 der Arbeitsbaum-Datei ins factory.lock ein und staged beides
  local h; h="$(shasum -a 256 < "$TG92/$1" | cut -c1-64)"
  jq --arg p "$1" --arg h "$h" '.files += [{path: $p, sha256: $h}]' "$T23/lock-92.bak" > "$TG92/factory.lock"
  git -C "$TG92" add -- "$1" factory.lock
}
for prot_92 in tasks/geheim.md CLAUDE.md; do
  mkdir -p "$TG92/$(dirname "$prot_92")"
  printf '%s\n' 'pass''word = "geheim-geheim"' > "$TG92/$prot_92"
  lock_add_92 "$prot_92"
  out_92="$(precommit_92)"; rc_92=$?
  assert_exit 1 "$rc_92" "#92 AK92.15 (Mutation): $prot_92 im gestagten Lock ergänzt → wird trotzdem gescannt (blockiert)"
  assert_contains_286 "$out_92" 'Mögliche hardkodierte Credentials' "#92 AK92.15 (Mutation): Credential in $prot_92 erkannt"
  assert_contains_286 "$out_92" 'geschützte Pfade' "#92 AK92.15 (Mutation): Warnung nennt den Grund für den vollen Scan ($prot_92)"
  git -C "$TG92" rm -q --cached -- "$prot_92" && rm -f "$TG92/$prot_92"
done
rmdir "$TG92/tasks" 2>/dev/null
cp "$T23/lock-92.bak" "$TG92/factory.lock"; git -C "$TG92" add factory.lock
precommit_92 >/dev/null
assert_exit 0 "$?" "#92 AK92.15: Lock ohne geschützte Pfade → wieder grün (Gegenprobe)"

# Ein gestagter Pfad „<lock-pfad><TAB>x" mit Lock-Inhalt darf den Index-Blob des Lock-Pfads nicht überdecken.
TAB_92="$UML_92"$'\t'x
printf '%s\n' 'pass''word = "geheim-geheim"' >> "$TG92/$UML_92"; git -C "$TG92" add -- "$UML_92"
printf 'harmlos\n' > "$TG92/$UML_92"; printf 'harmlos\n' > "$TG92/$TAB_92"; git -C "$TG92" add -- "$TAB_92"
out_92="$(precommit_92)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.14 (Mutation): Tab-Pfad mit Lock-Inhalt verdeckt die gestagte Änderung des Lock-Pfads nicht"
assert_contains_286 "$out_92" 'Mögliche hardkodierte Credentials' "#92 AK92.14 (Mutation): Credential trotz Tab-Pfad erkannt"
git -C "$TG92" rm -q --cached -- "$TAB_92" && rm -f "$TG92/$TAB_92" && git -C "$TG92" add -- "$UML_92"

printf '%s\n' 'pass''word = "geheim-geheim"' >> "$TG92/$UML_92"; git -C "$TG92" add -- "$UML_92"
printf 'harmlos\n' > "$TG92/$UML_92"   # Arbeitsbaum = Lock, Index geändert
out_92="$(precommit_92)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.14 (Mutation): Index ≠ Arbeitsbaum bei Nicht-ASCII-Pfad (core.quotePath) wird gescannt"
assert_contains_286 "$out_92" 'Mögliche hardkodierte Credentials' "#92 AK92.14 (Mutation): Credential im gestagten Umlaut-Pfad erkannt"
git -C "$TG92" update-index --assume-unchanged -- "$UML_92"
out_92="$(precommit_92)"; rc_92=$?
assert_exit 1 "$rc_92" "#92 AK92.14 (Mutation): assume-unchanged verdeckt die gestagte Änderung nicht"
assert_contains_286 "$out_92" 'Mögliche hardkodierte Credentials' "#92 AK92.14 (Mutation): Credential trotz assume-unchanged erkannt"

# AK92.15 Gegenprobe: nach dem ersten Commit ist das Lock im Index = HEAD → keine Warnung mehr, die Ausnahme bleibt gemeldet.
git -C "$TG92" update-index --no-assume-unchanged -- "$UML_92" && git -C "$TG92" add -- "$UML_92"
git_23 -C "$TG92" commit -q --no-verify -m erster-commit
printf 'neu\n' > "$TG92/notiz.md"; git -C "$TG92" add notiz.md
out_92="$(precommit_92)"; rc_92=$?
assert_exit 0 "$rc_92" "#92 AK92.15: Folge-Commit mit unverändertem Lock → grün"
assert_absent "$out_92" 'gegenüber HEAD' "#92 AK92.15: Lock im Index = HEAD → keine Warnung"
assert_contains_286 "$out_92" 'vom Inhalts-Scan ausgenommen' "#92 AK92.15: Ausnahme bleibt sichtbar"

# ── nothra/tch-gastro-services#262 AK8 / AK92.10 strukturell: keine eigenen Hooks, früheres Init-Skript entfällt ─────────
[ -r "$SYNC_23" ]
assert_true "$?" "nothra/tch-gastro-services#262 AK8: factory-sync.sh ist lesbar (Vorbedingung des Abwesenheits-Checks)"
grep -qF '.git/hooks' "$SYNC_23"
assert_true "$([ $? -ne 0 ]; echo $?)" "nothra/tch-gastro-services#262 AK8: factory-sync.sh schreibt keine Hooks selbst (keine .git/hooks-Referenz)"
# Literal geteilt: der Verweis-Guard der Projekt-Suite (AK92.10) sucht den alten Skriptnamen in allen getrackten Dateien
old_init_92="init-""factory.sh"
assert_true "$([ ! -e "$FACTORY_ROOT/scripts/$old_init_92" ]; echo $?)" "#92 AK92.10: scripts/$old_init_92 existiert nicht mehr"

factory_lock_template_unchanged
test_group_finish; exit $?
