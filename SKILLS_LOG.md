# Skills & Expertise Log

Explicitly logged as required by the project brief. Each entry states what was applied and where it changed the work.

## Explicitly activated skills

| Skill | Where it changed the work |
|---|---|
| `hackathon-champion` | Rubric-first scoring, 25% skeleton gate, feature freeze/code lock milestones, demo-before-code, early submission, "randomness is real" honesty |
| `senior-prompt-engineer` | Structured-output schema design (`@Generable` + JSON contract), explicit format enforcement, validation of model outputs in Dart |
| `anti-sycophancy` | Rejected the "unique / fantastic / guaranteed win" claims; stated verdicts before evidence; accepted corrections to the 20/20 score |
| `idea-autopsy` | Kill-list check, five filters, free-AI test, live-market verification; exposed Google's built-in hybrid scam detection and same-hackathon competitors; rejected Path B as a duplicate |

## Domain expertise applied

| Domain | Concrete application |
|---|---|
| Product Requirements Definition | `SPEC/REQUIREMENTS.md` — FR-01…FR-27, NFRs, personas, acceptance criteria, out of scope |
| UX Research & Information Architecture | Personas P1–P3, three-route sitemap, primary/secondary flows, empty/loading/error/success states |
| High-End UI/UX Design (Visual + Interaction) | `DESIGN.md` + `AppTokens` — calm-instrument philosophy, semantic colour system, type scale, 4 dp grid, motion rules, branded icon/splash |
| Accessibility (WCAG 2.2 AA) | Text+icon+colour status, ≥48 dp targets, TalkBack semantics, live regions, reduced-motion; second audit measured contrast ratios and raised hairline alpha to 36% for 3.3:1 non-text contrast |
| Flutter Frontend Architecture | Riverpod providers/AsyncNotifier, go_router, repository pattern, domain/data/presentation layering, Material 3 theming |
| Native Android / Kotlin Bridge Design | MethodChannel + Pigeon contract, `Dispatchers.IO` → main-thread replies, structured error codes, `Tool.googleSearch()`, `OnDeviceExtension.warmUp()` |
| Privacy & Security Engineering | Context-safe routing invariant, hashed-only history, App Check debug provider, disabled telemetry, no secrets in repo, cleartext disabled |
| System Design / Technical Decision Making | Bridge-vs-plugin decision, single-turn vs chat decision, Firestore cut decision, STABLE vs PREVIEW_FAST enrollment trade-off |
| Task Breakdown & Estimation | `SPEC/TASKS.md` — epics, priorities, effort, dependencies, acceptance criteria, critical path, kill criteria |
| Risk & Constraint Analysis | `GAP_ANALYSIS.md`, `AUDIT_REPORT.md` — cross-document gaps, competitor risk, device risk, submission risks and mitigations |
| Tooling Research (primary-source verified) | Pigeon 30.0.4, flutterfire_cli 1.5.0, flutter_launcher_icons 0.14.4, flutter_native_splash 2.4.8, flutter_lints 6.0.0, firebase_remote_config 7.1.0, KSP 2.3.14; rejected Native Interop, `gemini_nano_android`, unlisted YouTube |
| Forensic Code Audit | Full read of every Dart/Kotlin/Gradle/resource/test/spec file; bytecode inspection of `firebase-ai-18.2.0.aar` via `javap` to verify real API shapes; WCAG contrast math; debug and release build verification |

## Audit rounds

1. **Round 1 — `AUDIT_REPORT.md`:** critical local-context leak, Remote Config not wired, no grounding, no backoff, no download UI, no warm-up, stale specs, white-flash theme, weak tests.
2. **Round 2 — this log + code fixes:** WCAG non-text contrast measured and fixed, status-bar theming, `default_mode` wired to the initial mode, `warm` surfaced in diagnostics, `MissingPluginException` mapped to a friendly error, release/R8 build verification, `todo.md` resource checklist.
