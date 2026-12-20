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

- Added optional interactive post-repair verification, including simulated rechecks of original evidence, documented DTCs where present, and confirmation of the customer concern. Successful career verifications are recorded by distinct repair; verification does not modify scores, XP, career rotation or replay rules.
- Added career statistics across 11 diagnostic specialties, including jobs completed, diagnostic accuracy and average score. All 600 Pro orders have stable ID-based specialty assignments; original cases use fault-text classification. New specialty filters and direct practice links use the existing library and Pro entitlement checks.
- Added permanent in-game specialty certifications: solve five distinct career repairs per specialty with a score of 85+, plus a Multi-Specialty Master badge for five certifications. Replay results do not earn career certifications.

- Added local repair-order autosaving with separate career and practice slots, a visible Resume card, Save & Exit, and explicit discard confirmation. Preserves the exact shuffled case, dealer, selected bay/tool, completed inspection findings, diagnosis/repair choices and read-intake state. Library replay filters and rotation are restored. Incomplete instrument readings must be recaptured; completed results remain saved.
- Completed orders automatically clear their draft. Session IDs protect against duplicate scoring after a stale submit or recovery of a completed draft. Explicit local progress reset clears both autosaves; Pro access is rechecked before resuming.

- Locked Pro difficulties open the existing Pro purchase sheet directly, including when an unfinished career order is saved. The sheet uses the existing one-time StoreKit product, localized price and restore flow; no purchase is initiated until the user chooses Unlock Pro. Free difficulties and purchased Pro levels retain normal behavior.

#### Improved
- Grouped repeated original repairs while retaining individual examples and attempts in the repair-order library.
- Prioritize unplayed repairs, then rotate least recently closed cases. Career rotation and per-order records survive the recent-history cap.
- Unified Pro entitlements across career and replay, and migrated original IDs to preserve recorded progress.
- Broadened existing original cases with additional non-productive checks where needed.
- Improved work-order intake documents with separate customer concern, prior-service notes, advisor observations and documented intake DTCs. Original notes remain visible; no hidden diagnostic evidence or fictional intake facts are added.
- Removed legacy platform branding from app content, project files and documentation.

#### Fixed
- Removed automatic binding to the local StoreKit configuration from the shared Xcode launch scheme to avoid missing-path warnings and support Apple sandbox/device testing. The local configuration and explicit StoreKit unit tests are retained; developers can select the file manually for local simulation.
- Achievements now remain earned after a streak breaks, performance changes or older attempts leave the recent-history window. Previously saved history/counters are used to recover identifiable achievements; lifetime qualifying totals are retained independently. Explicit reset clears local career progress and achievements.
- Interactive inspections only count once after all readings are captured and saved; canceling an incomplete instrument session does not record evidence.

#### Verification
- Original Pro catalog expansion: [merged PR #1](https://github.com/FreeRunner34/mechanicsimulation/pull/1); native iOS Debug/Release builds, unit tests and local StoreKit tests passed.
- Achievement, diagnostic-choice and interactive-instrument expansion: local catalog preflight and all native Debug/Release simulator builds, unit tests and local StoreKit tests passed on [PR #2 CI](https://github.com/FreeRunner34/mechanicsimulation/actions/runs/50563300448). A Swift type-checker timeout in the migration test fixture was resolved; the corrected run passed. Physical iPhone play-testing remains before distribution.

- Wiring diagnostic expansion: added automated coverage for registry links, probe/mode/condition matching, and capture completion. Debug and Release simulator builds and native unit/StoreKit tests passed on [PR #3 CI](https://github.com/FreeRunner34/mechanicsimulation/actions/runs/50572391884); merged into main. Physical device verification remains.

- Specialty statistics, certifications, intake and verification: added unit tests for persistence, replay exclusion, duplicate repair prevention, threshold rules, intake and pass/fail outcomes. Local catalog/project preflight and native Debug/Release simulator builds, unit and StoreKit tests passed on [PR #4 CI](https://github.com/FreeRunner34/mechanicsimulation/actions/runs/50573111096); merged into main. Physical device verification remains.

- Autosaving: added tests for exact state restoration, independent career/replay slots, entitlement checks, discard/reset, completion, stale callbacks, recovery after scoring, and duplicate prevention. Local project preflight, native iOS Debug/Release simulator builds, unit and local StoreKit tests passed on [PR #5 CI](https://github.com/FreeRunner34/mechanicsimulation/actions/runs/50576554924); merged into main. Physical device verification remains.

- Locked difficulty purchase entry and StoreKit launch scheme: added difficulty-selection routing tests. Project validation, native Debug/Release simulator builds, unit and local StoreKit tests passed on [PR #6 CI](https://github.com/FreeRunner34/mechanicsimulation/actions/runs/50583071851); merged into main. Physical device verification remains.

### 2026-12-20

#### Fixed
- Fixed archive version metadata: Info.plist now resolves marketing version and build number from Xcode target settings instead of hard-coded 1.0 (1). Set release candidate to version 1.1, build 3 in Debug and Release. Added preflight checks to prevent regression. Native CI and fresh archive verification pending.

#### Release preparation
- Owner selected version 2.0, build 3 for this release; updated all Xcode configurations to match. No gameplay, purchase, or saved-progress changes.
