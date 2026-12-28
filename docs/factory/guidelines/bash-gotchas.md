# Bash-Gotchas (codifiziert aus echten Bugs)

Stolpersteine, die in den Factory-Skripten wiederholt zu „Tests grün, Verhalten falsch"
geführt haben. Beim Schreiben/Reviewen von Bash gegen diese Liste prüfen.

> Bewusst **nicht** per `@import` in `CLAUDE.md` geladen (Kontext schlank halten). Beim
> Arbeiten an Shell-Skripten gezielt lesen.

---

## 1. `if cmd; then …; fi` ohne `else` setzt `$?` auf 0

Ein `if`-Statement ohne `else` liefert exit 0, wenn die Bedingung falsch ist. Das
**überschreibt den Exit-Code des Befehls** – ihn danach noch zu lesen, ergibt 0.

```bash
# FALSCH – $? ist hier 0, nicht der echte Fehlercode:
if mycmd; then return 0; fi
reason="mycmd endete mit exit $?"      # → "exit 0", obwohl mycmd fehlschlug

# RICHTIG – im else-Zweig abgreifen:
if mycmd; then return 0; else rc=$?; reason="exit $rc"; fi
# oder mit &&:
mycmd && return 0
reason="exit $?"                        # korrekter Code
```

**Bit uns 2×:** `post-merge-verify.sh` (nothra/tch-gastro-services#23 und nochmal nothra/tch-gastro-services#24, CMD-Exit-Code wurde als 0 gemeldet).

---

## 2. `grep -c` bei 0 Treffern: zweizeiliger Wert UND non-zero-Exit

`grep -c` gibt bei 0 Treffern `0` aus **und** endet exit 1. Das macht **zwei** Fallen auf:

1. `|| echo 0` hängt ein **zweites** `0` an → `"0\n0"`, bricht Zahl-/Tabellen-Logik.
2. Lässt man das `|| echo 0` einfach weg, schluckt nichts mehr den exit 1 → unter
   `set -e` **bricht die Zuweisung ab** (genau die Querregel unten).

```bash
# FALSCH (Falle 1): n = "0\n0"
n=$(grep -c foo file || echo 0)

# FALSCH (Falle 2): bricht unter `set -e` ab, wenn 0 Treffer
n=$(grep -c foo file 2>/dev/null); n=${n:-0}

# RICHTIG: non-zero schlucken (|| true), Leerwert separat abfangen
n=$(grep -c foo file 2>/dev/null || true); n=${n:-0}
```

**Bit uns:** `metrics.sh`/`interrupt-log`-Zählung (nothra/tch-gastro-services#12); und Falle 2 nochmal in
`run-pipeline.sh` `pipeline_summary` — eingeführt **beim Fix von Falle 1** (nothra/tch-gastro-services#33). Lehrstück:
der naive Fix einer Gotcha lief direkt in die nächste.

---

## 3. `grep -q` in einer Pipe + `set -o pipefail` → SIGPIPE-Falschrot

`grep -q` beendet sich beim ersten Treffer sofort und schließt die Pipe. Der Producer links
bekommt SIGPIPE (exit 141); mit `pipefail` färbt das die ganze Pipe rot – obwohl der Match
erfolgreich war.

```bash
# FALSCH (unter set -o pipefail):
producer | grep -q muster            # exit 141, wenn producer noch schreibt

# RICHTIG – Output erst einfangen, dann greppen:
out=$(producer)
printf '%s' "$out" | grep -q muster
```

**Bit uns:** Test-Suite-Fälle (nothra/tch-gastro-services#23, nothra/tch-gastro-services#24 – Vorrang-/Guard-Checks wurden fälschlich rot).

**Verschärfung bei Negation (aus nothra/tch-gastro-services#284):** Wird das Pipe-Ergebnis zusätzlich negiert
(`! producer | grep -q muster`, etwa um „Muster NICHT gefunden" zu prüfen), kippt die
SIGPIPE-Falle von Falschrot in **Falschgrün**: Im Fund-Fall liefert die Pipe unter `pipefail`
exit 141 (SIGPIPE des Producers), die vorangestellte Negation macht daraus 0 – der Guard meldet
„nicht gefunden", obwohl das Muster da war. Betroffen ist damit ausgerechnet der Fall, den der
Guard fangen soll; ein still versagender Guard ohne sichtbaren Fehlschlag. Fix bleibt identisch:
Producer-Output zuerst einfangen (Variable/Here-String), dann greppen – keine Pipe, die ein
SIGPIPE erzeugen kann. In nothra/tch-gastro-services#284 bewusst so konstruiert (Here-String statt Pipe für
`poll_trigger_guard`), bevor die Falle zuschlagen konnte.

---

## 4. `"${arr[@]}"` bei leerem Array unter `set -u` → „unbound variable" (bash < 4.4 / macOS 3.2)

Auf **bash < 4.4** – und der macOS-Default ist **3.2.57** (`/usr/bin/env bash`) – wirft ein
**leeres** Array, das mit `"${arr[@]}"` expandiert wird, unter `set -u` **„unbound variable"**.
(Ab bash 4.4 ist das behoben.) Der Guard ist die `+`-Alternativ-Expansion:

```bash
# FALSCH – crasht unter set -u auf bash 3.2, wenn opts leer ist:
local -a opts=()
[ -n "$repo" ] && opts=(--repo "$repo")
gh issue create "${opts[@]}" --title "$t"        # opts leer → unbound variable

# RICHTIG – `+`-Guard: expandiert zu nichts, wenn das Array leer/ungesetzt ist:
gh issue create ${opts[@]+"${opts[@]}"} --title "$t"
```

**Zwei Ebenen, die das tückisch machen:**

1. **Command-Substitution unterdrückt `set -e`, aber NICHT `set -u`.** Auf bash 3.2 (kein
   `inherit_errexit`) läuft der Code in `num=$(create_issue …)` **ohne** errexit – ein
   `-e`-abhängiger Bug bleibt dort also stumm. **nounset gilt trotzdem.** Darum schlägt genau
   der Array-Guard-Bug auch im gefangenen Aufruf zu, während ein errexit-Bug sich versteckt.
2. **Eine gesourcte Lib immer unter den Shell-Optionen der echten Aufrufer testen**
   (`set -euo pipefail`). Ein Test-Harness, das ohne `set -u` sourct (`bash -c 'source …'`
   ohne `set -u`), ist **nachsichtiger als die Produktion** und übersieht genau diese Klasse.
   Faustregel: Wenn die Aufrufer `set -euo pipefail` setzen, muss mindestens ein Test die
   Funktion unter `set -euo pipefail` fahren – inkl. der Grenzfälle mit leeren Arrays.

**Bit uns:** nothra/tch-gastro-services#82 (`create-issue.sh`) – der no-repo-Pfad (`repo_args` leer, der dokumentierte
gh-Auto-Erkennungs-Pfad, den die Skills nutzen) crashte unter `set -u` auf bash 3.2. Der
„deckende" Test lief ohne `set -u` und übersah es; erst der **unabhängige Review** fand den
Bug. `${#arr[@]}` und `${arr[@]+"${arr[@]}"}` sind unter `set -u` sicher – die eine leere
Expansion war vergessen worden.

> Kein zuverlässiges Gate: unguarded `"${arr[@]}"` maschinell zu finden erzeugt zu viele
> False-Positives (Nutzung innerhalb `[ ${#arr[@]} -gt 0 ]`-Guards ist sicher). Bleibt eine
> Review-/Checklisten-Regel – ein Gate, das nicht verlässlich greift, ist schlechter als keins.

---

## 5. Shell-Test-Isolation: alle `source`-Abhängigkeiten mitkopieren

Tests, die ein Skript in ein isoliertes Temp-Verzeichnis kopieren, müssen **alle** Dateien
mitkopieren, die das Skript direkt oder transitiv per `source`/`. ` einbindet.

Fehlt eine Source-Abhängigkeit, bricht das Skript unter `set -euo pipefail` **sofort beim
`source`-Aufruf** ab – noch vor dem eigentlich getesteten Code. Der Test schlägt fehl, aber
aus dem **falschen Grund** (fehlende Datei statt echtem Bug) – was den echten Befund verdeckt.

```bash
# FALSCH – report-verdict.sh fehlt im Temp-Verzeichnis:
cp scripts/run-pipeline.sh "$tmp/"
bash "$tmp/run-pipeline.sh" …      # → sofortiger Abbruch: source scripts/lib/report-verdict.sh

# RICHTIG – alle Source-Abhängigkeiten mitkopieren:
cp scripts/run-pipeline.sh "$tmp/"
mkdir -p "$tmp/scripts/lib"
cp scripts/lib/report-verdict.sh "$tmp/scripts/lib/"
bash "$tmp/run-pipeline.sh" …
```

**Faustregel:** Nach jedem `cp <skript> $tmp`: `grep -E '^\. |source ' "$skript"` prüfen –
alle gefundenen relativen Pfade müssen ebenfalls in `$tmp` landen.

**Bit uns:** nothra/tch-gastro-services#91 – 3 Self-Tests liefen nach dem Patch rot, weil `run-pipeline.sh` neu
`scripts/lib/report-verdict.sh` sourct und die Testaufbauten die Kopie fehlten.

---

## 6. `printf '%f'` ist locale-abhängig – Zahlenformatierung in `jq`/`awk` statt bash

`bash printf '%.1f'` parst sein `%f`-Argument über `strtod()`, das **locale-abhängig** ist.
Unter einer Locale mit Komma-Dezimaltrenner (z. B. `de_DE.UTF-8`) schlägt das Parsen eines
Punkt-Dezimalwerts wie `"1.6436..."` fehl (`printf: ... invalid number`). `printf` fällt dann
**still auf `0,0` zurück** – kein non-zero Exit (erst recht nicht wenn `metrics.sh` mit
`set -uo pipefail` ohne `-e` läuft), kein sichtbarer Fehler im Report.

```bash
# FALSCH – schlägt unter de_DE-Locale fehl:
avg_h=$(jq -r '((add/length)/3600)' <<< "$prs")   # liefert "1.6436..."
printf '%.1f h' "$avg_h"   # → "printf: invalid number: 1.6436..." stderr, Output "0,0 h"

# RICHTIG – Formatierung komplett in jq (Punkt-Dezimaltrenner, immer locale-unabhängig):
avg_h=$(jq -r '((add/length)/3600 * 10 | round) / 10 | tostring' <<< "$prs")
echo "${avg_h} h"   # → "1.6 h", unabhängig von LC_NUMERIC/LC_ALL
```

**Alternativen:**
- `LC_NUMERIC=C printf '%.1f h' "$value"` – Quick-Fix; funktioniert nicht, wenn der Aufrufer
  `LC_NUMERIC` global per `export` setzt. Strukturell schwächer als Umzug in `jq`.
- `awk 'BEGIN{printf "%.1f h\n", v}' v="$value"` – `awk` nutzt i. d. R. den C-Locale für
  `printf`, aber das ist nicht portabel garantiert.

**`jq tostring` bei ganzzahligem Ergebnis:** `2.0` → `"2"` (kein `.0`), `"2.0"` → `"2.0"`.
Falls ein festes `x.x`-Format nötig ist, mit `if . == floor then tostring + ".0" else tostring end`
erzwingen. In rein indikativen KPI-Reports (wie Lead-Time) ist das YAGNI.

**Bit uns:** `metrics.sh` (nothra/tch-gastro-services#96) – Lead-Time zeigte unter `de_DE.UTF-8` `0,0 h` statt dem
korrekten Wert; beobachtet bei Task 67.

---

## 7. Substring-Match in strukturellen Guards: spezifischen String verwenden

`grep -q 'make test'` trifft auch die Zeile `COVERAGE_CMD="…:-make test-coverage"` als
Substring. Wird der Coverage-Befehl auf z. B. `make coverage` geändert, bleibt der Guard
fälschlich grün (false positive). Das Gate prüft dann nicht mehr, was es zu prüfen vorgibt.

```bash
# FALSCH – 'make test' trifft als Substring auch 'make test-coverage':
grep -q 'make test' run-pipeline.sh      # schlägt nicht an, obwohl coverage-Zeile fehlt

# RICHTIG – immer den spezifischsten (längsten) String verwenden:
grep -q 'make test-coverage' run-pipeline.sh   # trifft nur die Coverage-Zeile
grep -qF -- 'make test-coverage' run-pipeline.sh  # -F: kein Regex, kein Fehlinterpretieren
```

**Faustregel:** Prüft ein Guard auf einen Befehlsstring, immer **den vollständigen,
spezifischsten String** nehmen – nie eine Abkürzung, die als Substring einer längeren
Variante aufgehen könnte. Zur Absicherung: einen Test mit Negativ-Beispiel schreiben
(geänderter Befehl → Guard schlägt an).

**Bit uns:** nothra/tch-gastro-services#101 – `grep -q 'make test'` im Default-Guard deckte `make test-coverage`
implizit ab; eine Änderung des Coverage-Befehls wäre unentdeckt geblieben.

---

## 8. `${VAR-default}` vs `${VAR:-default}`: leerer Wert als bewusster Opt-out

`${VAR:-default}` (Doppelpunkt-Bindestrich) nimmt den Default, wenn `VAR` **unset ODER leer**
ist. `${VAR-default}` (nur Bindestrich) nimmt den Default **nur bei unset** – ein bewusst
`VAR=""` gesetzter Wert bleibt leer. Wer will, dass ein *leer gesetzter* Env-Wert ein Gate
**deaktiviert** (echter Opt-out), muss `-` nehmen. Mit `:-` fällt der leere Wert still auf den
enforcing Default zurück – der vermeintliche Opt-out verpufft, das Gate bleibt scharf.

```bash
# Ziel: unset → Default-Gate scharf; FACTORY_X="" → Gate bewusst aus.

# FALSCH – :- behandelt "" wie unset, fällt auf den Default zurück (kein Opt-out):
CMD="${FACTORY_X:-make gate}"     # FACTORY_X="" → CMD="make gate" (Gate läuft doch)

# RICHTIG – einfaches - : unset → Default (fail-closed), "" → leer → else-Zweig (aus):
CMD="${FACTORY_X-make gate}"      # FACTORY_X="" → CMD="" → Gate deaktiviert
if [ -n "$CMD" ]; then eval "$CMD"; else echo "Gate deaktiviert (FACTORY_X leer)"; fi
```

**Faustregel:** Soll ein leerer Env-Wert ein bewusster Opt-out sein → `${VAR-default}`
(einfacher Bindestrich). Soll leer wie unset behandelt werden (immer Default) → `${VAR:-default}`.
Die Wahl explizit im WHY-Kommentar begründen; sie ist auf den ersten Blick unsichtbar.

**Struktur-Guard darauf abstimmen (Querbezug §7 + PROJECT-CONTEXT nothra/tch-gastro-services#114):** Ein Struktur-Test,
der so ein Gate absichert, muss den **vollständigen `${VAR-default}`-Ausdruck** pinnen
(`grep -qF '${FACTORY_X-make gate}'`), nicht nur den Bezeichner `FACTORY_X` – der steht meist
auch in der Kommentar-Prosa und matcht dann fälschlich. Das pinnt zugleich den **Default-Literal**,
den ein Verhaltens-Test **nicht** abdeckt: wer im Test den Override immer explizit setzt
(`FACTORY_X=false/true/""`), prüft nie den unset-Default. Ein versehentlich auf `true` geänderter
Default (Gate per Default aus) bliebe sonst grün.

**Bit uns:** nothra/tch-gastro-services#149 – Format-Gate in `pre-push.sh`. Erst `:-` gewählt (leerer Override sollte
deaktivieren, tat es aber nicht → Test rot); auf `-` korrigiert. Der Struktur-Grep matchte
anfangs die Kommentar-Prosa (`format:check`); erst der Grep auf `${FACTORY_FORMAT_COMMAND-make format-check}`
pinnte Default + Semantik code-eindeutig.

---

## 9. `commit-msg`-Hook: Git säubert Kommentarzeilen erst NACH dem Hook – jeder Aufrufpfad hinterlässt anderen Rohinhalt

Ein `commit-msg`-Hook bekommt den Pfad zur Message-**Datei** übergeben, bevor Git irgendetwas
daraus entfernt (`--cleanup`). Was in dieser Datei tatsächlich steht, hängt vom Aufrufpfad ab –
ein Hook, der nur den `-m`-Fall testet, übersieht mindestens zwei weitere:

```bash
# `-m` (kein Editor): Datei enthält NUR die Message – der einfache Fall.
git commit -m "--help"                     # Datei: "--help\n"

# Editor-Pfad (kein -m/-e/--amend/Merge): Datei enthält die Message PLUS das
# unbearbeitete Template – jede Zeile mit Kommentar-Präfix (Default '#').
git commit                                 # Datei: "--help\n\n# Please enter …\n#\n# On branch …\n"

# Verbose-Pfad (`-v`/`--verbose`, mit ODER ohne -m): Git hängt den Diff UNTER der
# Scissors-Zeile ("# ---- >8 ----") an – OHNE Kommentar-Präfix. Ein Filter, der nur
# präfigierte Zeilen verwirft, lässt den unpräfigierten Diff in der Message stehen.
git commit -v                              # Datei: "--help\n…\n# ---- >8 ----\ndiff --git a/x b/x\n@@ …\n+x\n"
```

Ein reiner Trim-Vergleich (`TRIMMED = message`) greift nur auf dem `-m`-Pfad. Ein Filter, der
nur Kommentarzeilen verwirft, greift auf dem Editor-Pfad, aber nicht mehr auf dem Verbose-Pfad
– der Diff ist nicht präfigiert. Beide Lücken wurden empirisch erst in **zwei separaten**
Review-Runden gefunden (Editor-Pfad, dann Verbose-Pfad), weil sie wie derselbe Fix aussehen,
aber unterschiedliche Zeilen im Guard betreffen.

**Faustregel:** Beim Schreiben eines `commit-msg`-Hooks (oder eines anderen Hooks, der eine
von Git verwalteten Datei roh liest) **vor der ersten Implementierung** alle bekannten
Aufrufpfade auflisten und je einen End-to-End-Test dagegen schreiben – nicht nur den, an den
man zuerst denkt (meist `-m`). Für `commit-msg` mindestens: `-m`, Editor ohne `-m`, `-v`/
`--verbose`, `--cleanup=scissors`. Ein Filter muss zusätzlich an einer strukturellen
Abbruchmarke (hier: der Scissors-Zeile) stoppen, nicht nur zeilenweise nach Präfix filtern –
sonst rutscht unpräfigierter Inhalt unterhalb der Abbruchmarke durch.

**Bit uns:** nothra/tch-gastro-services#262 – Editor-Pfad-Lücke in Review-Runde 2 gefunden und gefixt, Verbose-Pfad-Lücke
(dieselbe Fehlerklasse, andere Ursache) erst in Review-Runde 3.

---

## 10. `git diff --cached --quiet` beweist nicht „kein `git add`" – vergleicht Index gegen HEAD, nicht gegen leer

Ein Test will belegen, dass ein Guard `git add` verhindert hat, und prüft dafür
`git diff --cached --quiet` (exit 0 = „nichts staged"). Das stimmt nur, solange kein
nachfolgender Commit lief. Läuft trotz entferntem Guard die volle Kette `git add -A && git
commit`, ist der Index nach dem Commit identisch mit dem **neuen** HEAD – der Vergleich liefert
wieder „keine Differenz" und die Assertion bleibt grün, obwohl `git add` (und sogar der Commit)
tatsächlich passiert ist.

```bash
# FALSCH – vergleicht Index gegen HEAD, nicht gegen "nichts staged":
git diff --cached --quiet                  # exit 0 auch nach vollem add+commit (Index==neuer HEAD)

# RICHTIG – prüft direkt, dass die Datei nie den Tracked-Zustand verlassen hat:
[ "$(git status --porcelain -- datei.txt)" = "?? datei.txt" ]   # nur wahr, wenn `git add` NIE lief
```

**Faustregel:** Soll ein Test beweisen, dass ein bestimmter Git-Schritt (hier: `add`) NICHT
gelaufen ist, den Zustand direkt gegen das erwartete Ergebnis dieses Schritts prüfen (Datei
bleibt `??` untracked), nicht über einen Index-vs-HEAD-Vergleich, der auch durch einen ganz
anderen, weiter gelaufenen Schritt (ein Commit) wieder "leer" werden kann.

**Bit uns:** nothra/tch-gastro-services#262 – die Assertion „führt kein `git add` aus" wäre bei entferntem Guard trotzdem
grün geblieben, weil der nachfolgende Commit den Index wieder mit HEAD in Deckung gebracht hätte.

---

## 11. Die eigene Aufräumzeile im Fehlerpfad braucht selbst eine `set -e`-Absicherung

Ein Fehlerpfad, der bei einem gescheiterten Befehl (z. B. `cp`) den eigenen Teilzustand wieder
entfernt (`rm -f datei`), steht oft als **unbedingte** Zeile im `elif`/`else`-Zweig – sie läuft
also außerhalb der Bedingung, die den ursprünglichen Fehler bereits abgefangen hat. Scheitert
genau diese Aufräumzeile selbst (`ENOTDIR`, `EACCES`, schreibgeschütztes Zielverzeichnis), bricht
`set -e` das ganze Skript an dieser Stelle **wortlos** ab – exakt der stille Abbruch, den die
Fehlerbehandlung eigentlich verhindern sollte.

```bash
# FALSCH – rm selbst kann fehlschlagen und bricht unter set -e wortlos ab:
if cp -p "$src" "$dst"; then
  ENV_COPIED=true
else
  echo "⚠️  Kopieren fehlgeschlagen"
  rm -f "$dst"                      # scheitert dieser Befehl, endet das Skript hier – ohne Meldung
fi

# RICHTIG – Aufräumzeile trägt eine eigene Absicherung:
rm -f "$dst" 2>/dev/null || true
```

**Faustregel:** Jeder Befehl in einem Fehlerbehandlungs-Block braucht seine eigene Absicherung
gegen `set -e` – auch (gerade) der Befehl, der selbst zur Fehlerbehandlung gehört. „Das ist doch
schon der Fehlerpfad" ist kein Freibrief; der Fehlerpfad ist Code wie jeder andere und kann
selbst scheitern.

**Bit uns:** nothra/tch-gastro-services#236 – Review-Runde 3 fand die Lücke, Runde 4 fixte sie über zwei sich ergänzende
Wege: `rm -f … 2>/dev/null || true` (deckt jeden `rm`-Fehler ab) **und** eine
Nicht-Verzeichnis-Guard-Bedingung am Blockeintritt (deckt den konkret reproduzierten
`ENOTDIR`-Fall, verhindert zugleich, dass der Kopier-Block zum neuen, früheren Abbruchpunkt
des Skripts wird).

---

## 12. EXIT-Trap: `return`/letzter Befehl des Handlers bestimmt NICHT den Skript-Exit-Code

Ein `trap … EXIT`-Handler kann den ursprünglichen Exit-Code lesen (`$?` als erste Anweisung),
aber sein eigener `return`-Wert verändert **nicht**, womit die Shell am Ende exitet – solange
der Handler selbst kein `exit N` aufruft. Bash behält den auslösenden Exit-Code unabhängig vom
`return`-Wert der Handler-Funktion bei. Die echte Gefahr liegt woanders: Läuft der Handler unter
`set -e`, und der **letzte tatsächlich ausgeführte Befehl** im Handler schlägt fehl **ohne**
`|| true`-Schutz, überschreibt DAS den finalen Exit-Code – `set -e` löst an dieser Stelle selbst
einen impliziten Abbruch mit diesem Fehlercode aus.

```bash
# Trugschluss: "return $rc" am Ende sichert den Exit-Code
foo() {
  local rc=$?
  echo "cleanup"
  return "$rc"          # wirkungslos für den Skript-Exit-Code (weder nötig noch schädlich)
}
trap foo EXIT
exit 5                  # Skript endet trotzdem mit exit 5, ob "return $rc" dasteht oder nicht

# Echte Gefahr: ein ungeschützter Fehlschlag als letzter Befehl im Handler
foo() {
  local rc=$?
  false                  # schlägt fehl, KEIN || true → überschreibt den Exit-Code auf 1
}
trap foo EXIT
exit 5                  # Skript endet mit exit 1, nicht 5!

# RICHTIG: jeden Befehl im Handler || true-schützen, kein exit im Handler aufrufen
foo() {
  local rc=$?
  false || true
}
trap foo EXIT
exit 5                  # Skript endet korrekt mit exit 5
```

**Faustregel:** In einem EXIT-Trap-Handler schützt **nicht** ein `return $rc` am Ende den
ursprünglichen Exit-Code – das übernimmt Bash automatisch, solange kein `exit` im Handler steht.
Schützen muss man stattdessen **jeden Befehl im Handler mit `|| true`**, sonst kann ein
Fehlschlag darin unter `set -e` den Exit-Code überschreiben. Eine Behauptung, ein
`return`-Statement sei dafür „tragend", ist ein Trugschluss – mit drei unabhängigen
Standalone-Tests und einer echten Mutation (`return`-Zeilen aus dem Skript entfernt, Exit-Code
blieb erhalten) widerlegt.

**Bit uns:** nothra/tch-gastro-services#314 – ein Review-Sub-Agent behauptete, `return "$_exit_code"` am Ende von
`measure_process_metrics_on_exit()` (`run-pipeline.sh`, heute `on_pipeline_exit`) sei „empirisch geprüft" tragend für den
Exit-Code-Erhalt. Zwei unabhängige Gegenproben (Koordinator-Session + separate Review-Runde)
widerlegten das (siehe `docs/factory/lessons/factory-workflow.md` → „Review-Sub-Agent kann eine
falsche Bash-/Shell-Verhaltensbehauptung als 'empirisch geprüft' ausgeben").

---

## 13. `$((summe + ""))` ist kein Fehler, sondern `+ 0` – ein Gate wird davon still grün

Eine leere Variable in einem Arithmetik-Kontext ist in bash **kein Fehler**: `$((total + ""))`
und `$((total + ))` werten beide zu `total + 0` aus, ohne Meldung und mit Rückgabewert 0. Wer
eine Zahl aus einem Kommando bezieht, hat damit einen stillen Nullwert im System, sobald das
Kommando fehlschlägt:

```bash
lines="$(awk 'END { print NR }' "$datei")"   # schlägt fehl → lines=""
total=$((total + lines))                     # kein Fehler, addiert 0
[ "$total" -gt "$GRENZE" ] || exit 0         # → grün, obwohl nichts gemessen wurde
```

Das ist besonders tückisch in **fail-closed-Gates**: der Check meldet „0 von 1100" und Exit 0,
also genau das Bild eines erfolgreich bestandenen Laufs. Ein Gate, das seine Fail-closed-
Eigenschaft zusichert, verliert sie hier lautlos (beobachtet in nothra/tch-gastro-services#319: ein fehlschlagendes `awk`
machte den @import-Deckel grün, während der Kontext die Grenze um das Doppelte riss).

**Gegenprobe zum Verständnis:** Ein **nicht-numerischer** Wert verhält sich anders – `lines="abc"`
lässt bash den Namen `abc` als Variable auflösen und bricht unter `set -u` mit „unbound variable"
ab (Exit ≠ 0, also rot). Nur der *leere* Wert ist der stille Fall. Wer nur den nicht-numerischen
Fall testet, hält das Gate fälschlich für abgesichert.

**Regel:** Jeder von außen bezogene Wert wird **vor** dem arithmetischen Gebrauch als Integer
abgesichert – dieselbe Guard-Klausel, die § 20 („Portabilität in Gate-/Shell-Skripten")
für Vergleiche fordert, gilt für Additionen genauso:

```bash
lines="$(awk 'END { print NR }' "$datei" 2>/dev/null)" || lines=""
case "$lines" in
  ''|*[!0-9]*) echo "✗ Zeilenzahl nicht ermittelbar: $datei (fail-closed)"; failed=1; continue ;;
esac
total=$((total + lines))
```

---

## 14. `echo "$wert"` mit fremdem Wert: ein führendes `-n`/`-e`/`-E` ist eine Option, der Wert geht verloren

Steht ein von außen bezogener Wert (Pfad aus einem Manifest, Dateiname, Eingabezeile) als **erstes** Argument von `echo`, behandelt der
Builtin `-n`, `-e` und `-E` als Optionen und gibt den Wert **nicht** aus (bash 3.2 und 5.x gleich):

```bash
echo "-n" >> findings.txt          # schreibt NICHTS (kein Zeilenumbruch, kein Text)
echo "-e" | od -c                  # nur "\n" – der Text „-e“ fehlt
```

Besonders tückisch, wenn die Zeilen **gezählt** werden: In `ownership-check.sh` ging so ein nicht getrackter Lock-Pfad `-n` aus dem Fundzähler
verloren – die `✗`-Meldung kam noch (sie beginnt mit einem Literal), der Zähler blieb 0, das Gate endete mit **Exit 0**. Ein fail-closed-Gate wurde damit
durch einen Dateinamen fail-open (Factory-Task #22, bei der Gegenprüfung des `/security-review`; weder der Sicherheitsagent noch eine der drei Review-Runden hatte es gesehen).

**Regel:** Fremde Werte nie als erstes `echo`-Argument – `printf '%s\n' "$wert"` (oder `echo -- …` ist **nicht** portabel: manche `echo` geben `--` mit aus).
Ein Test mit `-n`, `-e`, `-E` als Wert gehört zu jedem Zähler/jeder Sammelschleife über fremde Zeilen.

---

## 15. Rückgabewerte als Zähler: Exit-Codes laufen modulo 256 um – es gibt keinen Deckel bei 255

`return "$n"` / `exit "$n"` liefern `n mod 256`: `return 300` ergibt `44`, `return 256` ergibt `0` (verifiziert, bash 3.2). Wer die Zahl der Funde als
Funktionsrückgabe weiterreicht und zusätzlich auf 255 „kappt“, meldet bei mehr Funden eine falsche Zahl („255 Fund(e)“ bei 300 `✗`-Zeilen); ohne Kappung
wäre bei genau 256 Funden das Ergebnis `0` = „alles gut“.

**Regel:** Mengen zählen **nicht** über Exit-Codes, sondern über Daten: Funde in eine Datei/Variable schreiben und dort zählen (`grep -c ''`, `wc -l`),
den Exit-Code nur als Wahrheitswert (0/≠0) verwenden. Der Kommentar nennt dann „modulo 256“, nicht „gekappt“. Ein Test mit mehr als 255 Funden
(hier: 300) sichert es ab.

---

## 16. `git ls-files` quotet Nicht-ASCII-Pfade – Vergleiche gegen Klartext-Pfade schlagen falsch-rot an

Mit der Git-Voreinstellung `core.quotepath=true` liefert `git ls-files` `"docs/f\303\274r.md"` statt `docs/für.md`. Ein Check, der getrackte Dateien mit Pfaden aus
einem Manifest vergleicht, meldet dann „nicht getrackt“, obwohl die Datei da ist.

**Regel:** Skripte, die Pfade aus Git mit Klartext vergleichen, rufen `git -c core.quotepath=false ls-files` auf (oder `-z`). Der zugehörige Test läuft gegen **echtes**
`git` (nicht gegen eine Dateiliste, die das Quoting nie zeigt) und isoliert sein Fixture-Repo von der globalen Konfiguration
(`git -C <repo> config core.quotepath true`), sonst ist er auf Rechnern mit `core.quotepath=false` zufällig grün.

---

## 17. `[ -e datei ]` folgt Symlinks: ein hängender Symlink gilt als „nicht vorhanden“

Hängt die **Moduswahl** eines Skripts an der Existenz einer Datei (`[ -e factory.lock ]` → Lock-Modus, sonst Tabellenmodus), fällt ein hängender Symlink
(`factory.lock -> /nicht/vorhanden`) still in den anderen Modus zurück – genau das Rückfallverhalten, das ein fail-closed-Gate verhindern soll. `-L` erkennt den Link selbst.

**Regel:** `[ -e "$f" ] || [ -L "$f" ]`, wenn „es gibt etwas unter diesem Namen“ gemeint ist; danach die eigentliche Prüfung (`[ -r … ]` mit Exit 2) entscheiden lassen.
Zusätzlich gilt: Wo die bloße Existenz einer Datei ein Gate umschaltet, braucht das Repo, in dem diese Datei **nicht** liegen darf, einen Guard-Test (dort: kein
`factory.lock` im Factory-Repo).

---

## 18. Ungequotetes Heredoc und Doppelquotes führen Backticks und `$(…)` aus

Markdown-Text mit Inline-Code (Backticks) in `<<EOF` oder in einem `"…"`-String wird von der Shell als Kommando-Ersetzung ausgewertet: Aus `` `factory` `` wurde
`command not found: factory`, aus `` `tasks/review-22.md` `` ein Ausführungsversuch (`permission denied`) – harmlos nur, weil das Ziel nichts tat.

**Regel:** Text mit Backticks oder `$` immer über ein **gequotetes** Heredoc (`<<'EOF'`) oder eine Datei schreiben (Editor-/Write-Werkzeug), nie über
`<<EOF` oder einen Doppelquote-String. Das gilt auch für `python3 - <<EOF`-Aufrufe, die Markdown in Dateien schreiben.

---

## 19. Pfade aus fremden Quellen: `dirname`, `rmdir`, `cp` & Co. lesen ein führendes `-` als Option

`dirname "-d/x.sh"` bricht mit `illegal option` ab und liefert **leer** – kein Exit-Code-Check im `$(…)`, und eine nachfolgende Schleife
„bis `.` erreicht ist“ läuft ins Leere. In `factory-sync.sh` hieß das: Die Symlink-Prüfung der Elternverzeichnisse wurde übersprungen, eine
Abholung schrieb über einen Symlink `-d` **außerhalb des Repos** (Repro im Security-Bericht von Factory-Task #23). Das Hashen war schon mit `./`-Präfix
gehärtet, `dirname` und `rmdir -p` desselben Pfads nicht.

**Regel:** Jeder Befehl, der einen Pfad aus Manifest/Lock/Fremdinhalt bekommt, steht mit `--` (`dirname -- "$p"`, `rmdir -p -- "$d"`) oder mit absolutem
Ziel (`"$ROOT/$p"`). Wird eine Fehlerklasse an **einer** Stelle gehärtet, per `grep -n` alle Aufrufe desselben Befehlsfamilien-Musters im Skript prüfen – nicht
nur die gemeldete Zeile. Ein Test braucht einen Pfad mit führendem `-` **und** die Gegenprobe, dass ein legitimer solcher Pfad weiter funktioniert.

---

## 20. Portabilität in Gate-/Shell-Skripten

Quality-Gates (`scripts/checks/`) laufen lokal (macOS/BSD) **und** in CI (GNU/Alpine).
Nicht-portable Regex bricht still oder läuft ins Leere – ein Gate, das nicht greift,
ist gefährlicher als gar keins.

- **Nur POSIX-Regex in `grep -E`.** Kein `\s`, `\d`, `\w` (nutze `[[:space:]]`,
  `[[:digit:]]`); kein PCRE-Lookahead/-behind (`(?!…)`, `(?=…)`).
- Brauchst du Lookahead-Logik, nimm `awk` oder eine zweistufige Pipe statt `grep -P`
  (`grep -P` ist auf BSD-grep nicht verfügbar).
- Ein Gate-Regex gehört durch einen Test abgesichert, der das echte Gate gegen
  ein Positiv- **und** ein Negativ-Beispiel laufen lässt – sonst merkt niemand,
  wenn das Muster nicht mehr greift.
- **Config-/nutzerkontrollierte Werte als Daten behandeln, nie als Optionen/Code**
  (aus nothra/tch-gastro-services#36-Codify, ADR-010): Bei `grep -F`/`grep` mit variablem Suchwert immer `--`
  vor das Pattern setzen (`grep -qxF -- "$wert"`), sonst wird ein Wert wie `-x` als
  Option interpretiert. Werte vor arithmetischen Tests (`[ "$n" -lt 1 ]`) erst per
  `case "$n" in ''|*[!0-9]*)` als Integer absichern. Faustregel für Validierungs-Gates:
  fail-closed – im Zweifel ablehnen, nie still durchwinken.

---

## 21. Prozess-Substitution verschluckt den Exit-Code

`while …; done < <(cmd)` liest die Ausgabe von `cmd`, aber nicht seinen Exit-Code: Scheitert `cmd` (kaputter Index, fehlende
Berechtigung), liest die Schleife einfach nichts und endet still mit Exit 0 – `set -e` und `pipefail` greifen nicht, und bash 3.2
kann auf eine Prozess-Substitution nicht warten. Eine Prüfung über die Schleife wird so fail-open. In nothra/tch-gastro-services#427
entstand das als Regression im Rework (`while … done < <(git ls-files -z)`, fail-open bei kaputtem Index) und fiel erst in
Review-Iteration 3 auf.

```bash
# FALSCH – scheitert git ls-files, läuft die Schleife leer und meldet Erfolg
while IFS= read -r -d '' path; do
  check "$path"
done < <(git ls-files -z)

# RICHTIG – Ausgabe fail-closed in eine Temp-Datei, dann daraus lesen
list="$(mktemp)"
trap 'rm -f "$list"' EXIT
git ls-files -z >"$list" || die "git ls-files fehlgeschlagen"
while IFS= read -r -d '' path; do
  check "$path"
done <"$list"
```

**Regel:** Hängt eine Prüfung an der Ausgabe eines Befehls, der scheitern kann, diese Ausgabe nie über `< <(…)` einlesen. Erst mit
explizitem Fehlerzweig (`|| die`) in eine Temp-Datei schreiben, dann daraus lesen. Der Test bricht den Producer (Stub mit Exit ≠ 0)
und erwartet ein rotes Ergebnis, nicht nur leere Ausgabe.

---

## 22. INT/TERM-Trap mit `exit 130`: das aufrufende Skript läuft nach Strg-C weiter

Ein Aufräum-Trap, der mit `exit 130` endet, beendet das Skript normal. Bash des **aufrufenden** Skripts hält das für einen
gewöhnlichen Fehlschlag, nicht für einen Abbruch durch Strg-C: Es bricht nur dann ab, wenn sein Kind **am selben Signal gestorben
ist** („wait and cooperative exit"). In Factory-Task #55 räumte das Gate den Container sauber weg, `pre-push.sh` startete danach
trotzdem die nächste Suite im Hook (Review-Runde 2).

```bash
# FALSCH – Aufrufer sieht nur „Exit 130" und macht weiter
trap 'cleanup; exit 130' INT

# RICHTIG – aufräumen, Handler zurücksetzen, mit demselben Signal sterben
_abort() { cleanup; trap - "$1"; kill -s "$1" "$$"; }
trap '_abort INT' INT
trap '_abort TERM' TERM
```

**Regel:** Ein Signal-Trap räumt auf und stirbt dann am selben Signal (`trap - SIG; kill -s SIG $$`), nie per `exit 130`/`143`.
`$$` ist in `$(…)`/`( … )` die Hauptshell – nicht aus einer Subshell aufrufen. Der Test läuft über den **echten** Aufrufer
(`pre-push.sh` in einer Fixture), schickt INT an die ganze Prozessgruppe und belegt, dass der Folgeschritt nicht mehr startet
(Stub-Log), statt nur den Exit-Code des Kindes zu prüfen.

## 23. `shopt -p` liefert Exit 1, wenn die Option aus ist – `restore="$(shopt -p …)"` bricht unter `set -e`

Ein Helfer setzte `nullglob` lokal und sicherte den Zustand mit `restore="$(shopt -p nullglob)"`. `shopt -p` meldet eine
**ausgeschaltete** Option mit Exit 1; unter `set -euo pipefail` beendet schon die Zuweisung das Skript (Factory-Task #91,
Review-Runde 2 – Regression aus dem Rework, der Test lief ohne `-e`).

```bash
# FALSCH – bricht unter set -e, sobald nullglob vorher aus war
restore="$(shopt -p nullglob)"; shopt -s nullglob; …; eval "$restore"

# RICHTIG – Zustand per Exit-Code lesen, explizit zurückstellen
if shopt -q nullglob; then was_on=1; else was_on=0; fi
shopt -s nullglob; …
[ "$was_on" -eq 1 ] || shopt -u nullglob
```

**Regel:** Shell-Optionen des Aufrufers nie über `$(shopt -p …)` sichern, sondern mit `shopt -q`. Der Test für einen solchen
Helfer läuft unter `set -euo pipefail` und deckt beide Ausgangszustände ab (Option an / aus).

---

## 24. `$var` direkt vor einem Nicht-ASCII-Zeichen: bash 3.2 liest das erste Byte als Teil des Namens

Ein Testname `"… „$section_134“"` lief unter bash 5 (Linux-Container des pre-push-Gates) grün. Auf dem macOS-Runner
(`/bin/bash` 3.2, UTF-8-Locale) brach die Gruppe mit `section_134�: unbound variable` ab: bash 3.2 zählt das erste Byte
von `“` zum Variablennamen, unter `set -u` ist der Name unbekannt (Factory-Task #134, CI `factory-self-test-macos`).

```bash
# FALSCH – unter bash 3.2 + UTF-8-Locale wird „section_134\xe2“ gesucht
echo "Abschnitt „$section_134“"

# RICHTIG – geschweifte Klammern beenden den Namen eindeutig
echo "Abschnitt „${section_134}“"
```

**Regel:** Folgt auf eine Variable ohne Trennzeichen ein Nicht-ASCII-Zeichen (typografische Anführungszeichen, Umlaut,
Pfeil), steht sie als `${name}`. Prüfen lässt es sich mit
`LC_ALL=C grep -nE '\$[A-Za-z_][A-Za-z0-9_]*[^ -~[:space:]]' <datei>`; der Gegenlauf geht mit
`LC_ALL=en_US.UTF-8 /bin/bash <datei>` auf macOS.

---

## 25. `sort -u` und `uniq` vergleichen nach Kollation: verschiedene Namen gelten als gleich

In `de_DE.UTF-8` und `en_US.UTF-8` (macOS) setzt `sort -u` z. B. `040-α.md` und `040-β.md` gleich und verwirft
einen davon. Ein Dubletten-Gate meldet dann grün. Ein Regex wie `.*` übergeht dort außerdem Namen mit ungültigem UTF-8.

```bash
# FALSCH – Ergebnis hängt von der Locale des Aufrufers ab:
printf '%s' "$names" | sort -u

# RICHTIG – im Gate-Skript einmal am Anfang, dann byteweise:
export LC_ALL=C
printf '%s' "$names" | sort -u
```

**Regel:** Ein Gate, das Namen oder Pfade sortiert, dedupliziert oder filtert, läuft byteweise (`export LC_ALL=C`).
Der Test setzt die UTF-8-Locale ausdrücklich und nutzt Namen, die sich nur in Nicht-ASCII-Zeichen unterscheiden.
Aus Factory-Task #147 (`/review` Runde 3; der Fehler kam mit dem Fix aus Runde 2).

---

## Querregel

`set -euo pipefail` ist Default, aber **`-e` bewusst weglassen, wo Befehls-Fehler explizit
ausgewertet werden** (z. B. API-Aufrufe, die fehlschlagen dürfen). Dann den Fehlerfall
*aktiv* behandeln (Rückgabewert prüfen), nicht auf `-e` verlassen.
