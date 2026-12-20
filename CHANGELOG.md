# MasterMechanic changelog

This is the running record of changes from December 19, 2026 onward, for future App Store update descriptions and patch notes. Changes are grouped by development date; version assignment is deferred until release preparation. Keep all changes here, including later fixes, and mark verification status accurately.

## Unreleased

### 2026-12-19

#### Added
- Expanded MasterMechanic Pro with 600 original repairs: 100 at each of six difficulties, for 707 total repair orders (643 distinct repair groups).
- Available across five fictional manufacturers in Mixed and Dealer modes; the same new fault keeps its ID when a dealer changes.
- New case-specific findings, diagnostic alternatives and post-repair evidence review.
- Added interactive diagnostic instruments to 32 inspections across Technician, Senior Specialist, Master Technician and Diagnostic Specialist. Players select simulated conditions/channels, compare actual and reference readings, capture each result, then save the inspection. Includes scan-tool data, multimeter readings and illustrative oscilloscope traces with zoom.
- Added more non-productive diagnostic options across the catalog, with minimums of 2 at Entry and Apprentice, 3 at Technician and Senior, 4 at Master and 5 at Diagnostic Specialist. Existing productive evidence, repair IDs and answers are retained.

- Added 22 case-specific interactive electrical schematics for advanced multimeter inspections, with probe selection, simulated operating conditions, voltage / voltage-drop / isolated resistance modes, measurement capture and a worksheet. Existing interactive instruments remain available as an alternative on compatible inspections.
- Circuit labs cover heater and injector windings, relay contacts, harness isolation and connector drops, sensor references, ground paths and network termination.

#### Improved
- Grouped repeated original repairs while retaining individual examples and attempts in the repair-order library.
- Prioritize unplayed repairs, then rotate least recently closed cases. Career rotation and per-order records survive the recent-history cap.
- Unified Pro entitlements across career and replay, and migrated original IDs to preserve recorded progress.
- Broadened existing original cases with additional non-productive checks where needed.
- Removed legacy platform branding from app content, project files and documentation.

#### Fixed
- Achievements now remain earned after a streak breaks, performance changes or older attempts leave the recent-history window. Previously saved history/counters are used to recover identifiable achievements; lifetime qualifying totals are retained independently. Explicit reset clears local career progress and achievements.
- Interactive inspections only count once after all readings are captured and saved; canceling an incomplete instrument session does not record evidence.

#### Verification
- Original Pro catalog expansion: [merged PR #1](https://github.com/FreeRunner34/mechanicsimulation/pull/1); native iOS Debug/Release builds, unit tests and local StoreKit tests passed.
- Achievement, diagnostic-choice and interactive-instrument expansion: local catalog preflight and all native Debug/Release simulator builds, unit tests and local StoreKit tests passed on [PR #2 CI](https://github.com/FreeRunner34/mechanicsimulation/actions/runs/50563300448). A Swift type-checker timeout in the migration test fixture was resolved; the corrected run passed. Physical iPhone play-testing remains before distribution.

- Wiring diagnostic expansion: added automated coverage for registry links, probe/mode/condition matching, and capture completion. Native CI and device verification pending.
