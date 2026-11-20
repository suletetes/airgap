# AIRGAP v2 — Product Requirements Specification

**Status:** Baseline v1.0 · **Date:** 18 November 2026 · **Owner:** Project lead
**Scope:** Flutter Android application, hybrid on-device/cloud inference via Firebase AI Logic
**Source of truth:** This document. `DESIGN.md` covers experience; `TASKS.md` covers technical baseline and execution.

---

## 1. Product Vision & Goals

**Vision:** Every AI answer should carry proof of where it was computed and what data crossed the device boundary. AIRGAP turns hybrid inference into a user-enforceable privacy policy rather than a hidden routing decision.

| ID | Goal | Measurable target |
|---|---|---|
| G1 | Verifiable boundary | 100% of responses display source, mode, model, latency, transmitted-data class, and reason |
| G2 | Local-context necessity | On-device answer depends on ≥1 local-context item the cloud never receives |
| G3 | Zero-friction judge path | Bundled demo reaches first verdict in ≤20 s with no typing or sign-up |
| G4 | Four-mode demonstrability | All four inference modes executable and labelled in ≤90 s |
| G5 | Honest degradation | Every unsupported/offline/error state names the exact cause; no simulated source badge |
| G6 | Submission completeness | Public repo, visible Apache-2.0 license, public YouTube video ≤3:00, JUDGES.md, sideloadable APK |

**Non-goal:** winning is not guaranteed and is not a requirement in this document. Judging is discretionary; these goals remove controllable failure modes only.

## 2. Target Users & Personas

**P1 — "Amina," 34, investigative journalist.** Handles source messages and confidential notes. Goal: AI assistance without uploading source material. Pain: every cloud assistant creates a disclosure risk. Constraint: Pixel 9+ she already owns. Success: sees `Sent to cloud: NOTHING` and can explain it to an editor.

**P2 — "Mrs. Okafor," 72, retired teacher.** Receives delivery-scam SMS on a shared family phone. Goal: decide whether to act without forwarding the message to an online scanner. Pain: shame, confusion, low patience. Constraint: large text, one obvious button. Success: taps DEMO, reads plain-language verdict, does not click the link.

**P3 — "Daniel," 41, community-health worker.** Clinics with poor connectivity; carries patient-relevant notes. Goal: structured guidance offline. Pain: no signal, no time. Constraint: one-handed phone use. Success: airplane-mode triage returns a verdict with `ON DEVICE`.

## 3. Core Problem Statement

Cloud AI requires transmitting the input, which creates disclosure risk for sensitive content. Pure on-device AI protects privacy but cannot access fresh, grounded knowledge. Existing apps conceal which engine answered, so the user cannot verify the boundary. AIRGAP resolves this by treating on-device inference as a **trusted enclave for non-redactable local context** and the cloud as a **fresh knowledge source**, with a visible, user-enforced boundary.

## 4. Functional Requirements

| ID | Requirement | Testable condition |
|---|---|---|
| FR-01 | Accept text input via paste or bundled demo | Input ≤4,000 tokens; over-limit routed to cloud with visible reason |
| FR-02 | Local-context CRUD: known senders, couriers, prior reports, prior verdicts | Persists across restarts; every item labelled "never transmitted" |
| FR-03 | Triage via `PREFER_ON_DEVICE` returning typed `Verdict` | Response contains risk, reason, nextAction, confidence |
| FR-04 | Private mode via `ONLY_ON_DEVICE` | When unavailable, throws and **zero** cloud call occurs |
| FR-05 | Quality-first via `PREFER_IN_CLOUD` | Offline triggers local fallback with reason |
| FR-06 | Cloud-only via `ONLY_IN_CLOUD` | Deep check uses Google Search grounding and returns sources |
| FR-07 | Data-boundary receipt on every result | Six fields visible; `source` matches native `inferenceSource` |
| FR-08 | Consent sheet before transmission | Explicit confirm required; cancel produces no network call |
| FR-09 | Model status at startup | `checkStatus()` → AVAILABLE / DOWNLOADABLE / DOWNLOADING / UNAVAILABLE |
| FR-10 | User-initiated model download with progress | Explicit action; progress, completion, failure rendered |
| FR-11 | `warmUp()` on first supported session | First-inference latency recorded in diagnostics |
| FR-12 | Fallback reason derivation | Priority order: ONLY_ON_DEVICE blocked → PREFER fallback cause → PREFER_IN_CLOUD offline → success |
| FR-13 | Offline triage | Airplane mode + AVAILABLE model → successful local verdict |
| FR-14 | Hashed history only | Only `sha256(input)` + verdict stored; no plaintext anywhere |
| FR-15 | Remote Config keys | `cloud_model_name`, `on_device_category`, `default_mode`, `prompt_version`, `deep_check_enabled` |
| FR-16 | Local hashed history | 20-entry cap in SharedPreferences; no plaintext input; no Firestore or Auth in v1 |
| FR-27 | Context-safe routing | Local-context items are appended only to `ONLY_ON_DEVICE` prompts; every cloud-bound prompt is context-free by construction |
| FR-17 | Diagnostics drawer | Status, mode, source, reason, latency, model, error codes, App Check state |
| FR-18 | Demo loader | Scam SMS + legitimate SMS bundled as assets |
| FR-19 | Unsupported-device state | Exact reason shown; no `ON_DEVICE` claim; supported-device clip linked |
| FR-20 | Error mapping | BUSY → backoff 250/500/1000/2000 ms max 4; 403 → token steps; 601/606 → AICore guidance |
| FR-21 | Accessibility | ≥48 dp targets, semantic labels, screen-reader order, no colour-only status |
| FR-22 | English-only UI and materials | All submission text and video in English |

## 5. Non-Functional Requirements

| Category | Requirement |
|---|---|
| Performance | On-device verdict ≤1.5 s post-warm-up; cloud ≤6 s; 16 ms frame budget |
| Security | App Check enforced for AI Logic; debug token never committed; no production keys; R8 minify |
| Privacy | Analytics/Crashlytics disabled; no raw input persisted; hash brute-force caveat disclosed |
| Offline | Full core value offline when model AVAILABLE; honest degradation otherwise |
| Accessibility | WCAG 2.2 AA: ≥4.5:1 body text, ≥3:1 UI components, focus order, dynamic type |
| Compatibility | minSdk 26; target 36; locked bootloader; AICore installed/updated |
| Reliability | No crash path; every failure yields a named state |
| Localisation | English only in v1 |

## 6. User Stories / Jobs-to-be-Done

- **JTBD-1:** When I receive a suspicious message, help me decide **without sending it anywhere**.
- **JTBD-2:** When offline, give me the same core answer I would get online.
- **JTBD-3:** When I choose privacy over power, **block** the cloud rather than quietly falling back.
- **JTBD-4:** When an answer arrives, let me verify where it ran and what left my phone.
- **JTBD-5:** When my device cannot run the local model, tell me exactly why instead of faking success.

## 7. Acceptance Criteria (critical features)

| Feature | Given / When / Then |
|---|---|
| Private mode | Given model UNAVAILABLE, when Private mode runs, then error states "nothing transmitted" and network capture shows zero AI requests |
| Receipt | Given any verdict, when the card renders, then all six fields are visible and `source` matches `inferenceSource` |
| Offline | Given airplane mode and AVAILABLE model, when triage runs, then result is `ON_DEVICE` with reason "local model available" |
| Deep check | Given consent confirmed, when deep check runs, then mode `ONLY_IN_CLOUD`, sources listed, transmitted class truthful |
| Demo | Given fresh install, when DEMO tapped, then verdict appears in ≤20 s |
| Accessibility | Given TalkBack, when navigating Home, then every control is focusable and labelled; no colour-only status |

## 8. Out of Scope

iOS, Web/Chrome, desktop; multi-turn chat; image generation; audio/video input; external weather/news APIs; accounts beyond anonymous Auth; raw message storage; production attestation providers; multi-language UI; push notifications; verdict uploads.

## 9. Constraints & Assumptions

- Flutter `firebase_ai` 5.2.0 has **no** hybrid API — a native bridge is mandatory.
- Hybrid is Experimental, no SLA; on-device is single-turn, ≤4,000 tokens, English/Korean validated, foreground only, one Bitmap max.
- `firebase-ai-ondevice` requires minSdk 26; on-device fails on unlocked bootloaders.
- Deadline: 30 Nov 14:00 PT = 23:00 WAT. Sprint 3 quota: 25 Nov 10:00 PT = 19:00 WAT.
- Eligibility excludes named jurisdictions; Nigeria is not excluded.
- Requires a physical supported device for the on-device proof.

## 10. Success Metrics

Judge-facing: four modes demoable in 90 s; receipt on 100% of answers; ≤20 s to first verdict; public video ≤3:00. Engineering: `flutter analyze` clean; unit tests pass; zero raw-input writes; zero secrets in repo; fresh-device judge path ≤60 s.
