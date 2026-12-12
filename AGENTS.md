# AGENTS.md: operating contract for automated contributors

This file is the working contract of the repository for any coding agent and for humans who want the same rules
in one place. The project documentation is written in Spanish; this file and the root community files are in
English. Code identifiers and comments are in Spanish.

## 1. The rule that governs all others

**`docs/` is the single source of truth.** If the code and `docs/` disagree, there is a defect. A change with
user-facing or architectural impact is not finished until the affected document reflects it.

## 2. Before writing code

| Step | Document |
|---|---|
| 1 | [Constitution](docs/architecture/constitution.md) |
| 2 | [ADR index](docs/adr/README.md) |
| 3 | [Architecture](docs/architecture/README.md) |

## 3. Commands

| Command | Purpose |
|---|---|
| `just setup` | `flutter pub get` and code generation |
| `just test` | `flutter test` |
| `just guardianes` | All guardians |
| `just verify` | Format, analysis, tests and guardians |
| `just apk` | Signed release APKs |

## 4. Non-negotiables

* No network connections from the app, no logs, no telemetry.
* The native channel only queries and opens the suite packages declared in `<queries>`.
* Invitation secrets never touch the disk.
* Every visible string goes through `tr()` with English and Portuguese translations.
* Product names always carry the `NB` prefix. No emoji anywhere.
* Commits follow [the commit convention](docs/developer/commit-convention.md), authored as NB Digital, without
  personal names or co-author trailers.
