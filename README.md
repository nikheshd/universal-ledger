# Universal Ledger

A local-first, highly customizable universal tracking app (Expenses, Workouts, Habits, Fuel) powered by a generic SQLite schema.

## 📚 Documentation

Welcome to the project documentation! To keep things organized, our rules and phase-by-phase progress are split into separate documents:

- [🤖 AGENTS.md](./AGENTS.md): The core architectural boundaries, tech stack rules, and AI coding guidelines for this project. **(Read this first)**
- [🎨 ledger-final-design-doc.md](./docs/ledger-final-design-doc.md): The overarching product design, feature requirements, and architecture plan.
- [📁 PROJECT_STRUCTURE.md](./docs/PROJECT_STRUCTURE.md): A beginner-friendly breakdown of how this Flutter project is organized.
- [📝 phase-1-plan.md](./docs/phase-1-plan.md): Progress tracker and checklist for Phase 1 (Foundation & Dogfooding).
- [📝 phase-2-plan.md](./docs/phase-2-plan.md): Progress tracker and checklist for Phase 2 (Cool & Usable UI).
- [📥 import-logs-design-doc.md](./docs/import-logs-design-doc.md): System architecture and design specification for AI-assisted category log import.
- [📝 phase-3-import-plan.md](./docs/phase-3-import-plan.md): Implementation checklist and progress tracker for Phase 3 (Import Engine).
- [📝 phase_4_plan.md](./docs/phase_4_plan.md): Implementation plan and specifications for Phase 4 (Settings, Google Sync & Interactive Home Hub).
- [🔐 cloud-auth-backup-architecture.md](./docs/cloud-auth-backup-architecture.md): Architecture, Mermaid sequence/flow diagrams, and setup guide for zero-popup Google Sign-In, Firebase Cloud Functions OAuth refresh, and WorkManager background auto-backup.
- [🚀 play-store-and-auth-troubleshooting.md](./docs/play-store-and-auth-troubleshooting.md): Play Store release signing, Play Billing donations setup, and Google Sign-In (`[16] Account reauth failed.`) troubleshooting guide.
- [🎯 phase-4-2-goals-plan.md](./docs/phase-4-2-goals-plan.md): Implementation plan, architecture, and chunked roadmap for Phase 4.2 (Goals & Goal History Engine).
- [📊 dashboards_plan.md](./docs/dashboards_plan.md): Architecture, shape-driven variants, and phased implementation plan for category-agnostic Goal Dashboards.

## Getting Started

This project uses Flutter and `drift` (SQLite). Ensure you have Flutter installed and your environment configured.

To run the app:
```bash
flutter run
```

If you modify the database schema (`lib/database/database.dart`), you must regenerate the SQLite mapping code:
```bash
dart run build_runner build --delete-conflicting-outputs
```
