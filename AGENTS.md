# MasterMechanic repository guidance

- Maintain `CHANGELOG.md` for all development changes from December 19, 2026 onward until the owner requests otherwise. Add dated entries under Unreleased for every feature, fix, behavior change and verification result. Preserve earlier entries. Use it for App Store update descriptions and patch notes.
- Preserve stable repair-order IDs, saved player progress, existing Pro entitlements and the one-time StoreKit product ID. Use simulated vehicle-specific readings and fictional manufacturers.
- Run `python3 scripts/validate_project.py` and the native iOS unit/StoreKit tests for changes. Report unverified device behavior honestly.
