# Clean Code Guidelines

Diese Regeln gelten für jeden Code, der in diesem Projekt entsteht.
Sie sind nicht optional – sie sind Teil des Quality Gates.

---

## Naming

**Variablen und Funktionen:**
- Namen beschreiben WAS, nicht WIE: `getUserById` nicht `dbQuery`
- Keine Abkürzungen außer allgemein bekannte: `url`, `id`, `dto`, `ctx`
- Booleans starten mit `is`, `has`, `can`, `should`: `isValid`, `hasPermission`
- Collections sind Plural: `users`, `orderItems`

**Klassen und Module:**
- Substantive, die eine klare Verantwortung benennen: `OrderService`, `UserRepository`
- Keine generischen Namen: nicht `Manager`, `Processor`, `Handler` ohne Kontext
- Keine technischen Suffixe wenn sie nichts sagen: `UserData` statt `UserObject`

**Funktionsnamen:**
- Verben: `calculateTotal`, `validateInput`, `sendEmail`
- Keine irreführenden Namen: wenn `getUser` auch Daten schreibt, ist das falsch

---

## Funktionen & Methoden

- **Eine Sache tun.** Wenn du "und" in der Beschreibung brauchst: aufteilen.
- **Länge:** Orientierung ~20 Zeilen. Kürzer ist fast immer besser.
- **Parameter:** max. 3. Bei mehr: Parameter-Objekt einführen.
- **Keine Flag-Parameter:** `sendEmail(user, true)` → was bedeutet `true`?
  Besser: `sendWelcomeEmail(user)` und `sendConfirmationEmail(user)`
- **Keine Side Effects** die nicht aus dem Namen erkennbar sind

---

## Kommentare

**Gute Kommentare** erklären das WHY:
```
// Preis wird auf 2 Nachkommastellen gerundet, da Kassensystem keine höhere
// Präzision unterstützt (ADR-007)
```

**Schlechte Kommentare** erklären das WHAT (steht schon im Code):
```
// Benutzer laden
User user = userRepository.findById(id);
```

**Keine auskommentierten Code-Blöcke.** Git hat eine History.

---

## Strukturregeln

- **Frühzeitig zurückkehren** (Guard Clauses statt tiefer if-else-Nesting):
  ```
  // Schlecht:
  if (user != null) {
    if (user.isActive()) {
      // ... 30 Zeilen
    }
  }

  // Gut:
  if (user == null) return Optional.empty();
  if (!user.isActive()) return Optional.empty();
  // ... 30 Zeilen
  ```

- **Keine Magic Numbers/Strings:**
  ```
  // Schlecht: if (status == 3)
  // Gut:      if (status == OrderStatus.SHIPPED)
  ```

- **Keine Code-Duplikation:** Wenn du Copy-Paste machst, extrahiere eine Funktion.

- **Keine Fallbacks für vom Typsystem ausgeschlossene Fälle (TypeScript):** Einen `?? fallback` oder
  `!== undefined`-Guard weglassen, wenn der Typ `undefined` ausschließt; bei echter Unsicherheitsquelle
  (externe API, `noUncheckedIndexedAccess`, `Array.find`) behalten. Volltext: [`lessons/code-style.md`](../lessons/code-style.md).

- **Separation of Concerns:** Business Logic nicht in Controller, UI nicht in Services.

---

## Was Clean Code nicht bedeutet

- Kein Over-Engineering: Nicht jede 3-Zeilen-Funktion braucht ein Interface
- Kein Premature Optimization: Erstmal lesbar, dann schnell (wenn nötig)
- Kein Gold-Plating: Nur implementieren was gebraucht wird (YAGNI)

---

## Portabilität in Gate-/Shell-Skripten

Nur POSIX-Regex, Gate-Regex mit Positiv-/Negativtest, Fremdwerte als Daten (`--`, Integer-Guard): [`bash-gotchas.md`](bash-gotchas.md) § 20 (Laden bei: Shell-Skripte).
