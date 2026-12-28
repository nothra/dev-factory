# Sicherheitsrichtlinie

Danke, dass du hilfst, die Development Factory sicher zu halten.

## Eine Schwachstelle melden

**Bitte melde Sicherheitslücken nicht über öffentliche GitHub-Issues, Pull Requests
oder Diskussionen** – so wäre die Lücke für alle sichtbar, bevor ein Fix bereitsteht.

Nutze stattdessen den vertraulichen Kanal:

- **GitHub Private Vulnerability Reporting:** Reiter **„Security" → „Report a vulnerability"**
  im Repository. Der Bericht ist nur für die Maintainer sichtbar.

Bitte gib im Bericht so viel wie möglich an:

- Art der Schwachstelle (z. B. Command-Injection, Secret-Leak, umgehbares Gate)
- Betroffene Datei, Skript oder Skill und Factory-Version
- Schritte zum Reproduzieren oder ein Proof-of-Concept
- Mögliche Auswirkung (was in einem Konsumenten-Repo passieren kann)

## Was du erwarten kannst

- **Eingangsbestätigung** in der Regel innerhalb von 7 Tagen.
- Wir bewerten den Bericht, halten dich über den Fortschritt auf dem Laufenden und
  informieren dich, sobald ein Fix veröffentlicht ist.
- Als kleines, ehrenamtlich betriebenes Projekt können wir kein Bug-Bounty
  oder feste Reaktionszeiten zusagen – wir behandeln Sicherheitsmeldungen aber vorrangig.

## Geltungsbereich

Relevant sind insbesondere:

- Ausführung fremder Inhalte durch Skripte, Hooks oder Skills
- Umgang mit Secrets und Zugangsdaten
- Umgehung von Gates und Schutzmechanismen
- Daten, die aus einem Konsumenten ins Factory-Repo gelangen

**Nicht im Geltungsbereich:** Angriffe, die einen bereits kompromittierten Account oder
physischen Gerätezugriff voraussetzen, sowie Findings in Dritt-Werkzeugen ohne
konkreten Ausnutzungsweg in der Factory (bitte dort beim jeweiligen Projekt melden).

## Verantwortungsvolle Offenlegung

Bitte gib uns angemessene Zeit, eine gemeldete Schwachstelle zu beheben, bevor du sie
öffentlich machst. Wir nennen dich – wenn gewünscht – gern in den Release-Notes des Fixes.
