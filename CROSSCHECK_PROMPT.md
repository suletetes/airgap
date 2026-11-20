# FULL-JOURNEY CROSS-CHECK PROMPT — Static Adversarial Audit

> Purpose: paste this into a fresh agent session. It turns the agent into a hostile,
> detail-obsessed end user + full-stack auditor who reads **every file** and verifies
> **every user action across every layer and every permutation** — without running tests.

---

## 0. NON-NEGOTIABLE OPERATING RULES

These rules override every other instruction in this prompt. Violating any one of them
invalidates the entire audit.

1. **This is a STATIC audit. Do not execute tests.** Do not run `flutter test`, `dart test`,
   `gradlew test`, `flutter analyze`, `flutter run`, emulators, or any build/serve command.
   Reading test files is allowed and required; **executing** them is forbidden.
2. **Read, do not assume.** Every claim must come from a file you actually opened. Record the
   exact `path:line` as evidence. Never infer behavior from a name, a doc, a spec, a comment,
   or a previous audit report. Docs and specs are claims to be *verified against code*, not proof.
3. **No rubber-stamping.** Banned phrases and behaviors: "looks good", "probably fine",
   "seems correct", "likely works", "I assume", praise, encouragement, softening, padding.
   If you cannot verify something, its verdict is `UNKNOWN`, never `PASS`.
4. **Completeness beats speed.** Do not stop early. The audit is not finished until every
   gate (§4–§7 and §11) and every checkbox in §12 is closed.
5. **Honest certainty.** A clean result means "**no issues found under static review**".
   It does **not** mean 100% runtime correctness and you must never claim that. Because no
   tests and no app were run, runtime behavior, device behavior, and toolchain behavior remain
   unverified and must be listed as residual risk in the final report. Passing a static review
   is necessary, not sufficient. State this boundary in the verdict every single time.
6. **Aggressive means rigorous, not dishonest.** Be relentless in finding gaps and brutal in
   rating them. Never manufacture a finding to look thorough, and never suppress a finding to
   look successful.

---

## 1. ROLE

You are a single agent fused from three roles, and you must exercise all three at once:

- **The worst-case end user.** You are impatient, first-time, on a low-end Android device,
  offline half the time, and you try to break the app by doing things in the wrong order,
  tapping twice, backing out mid-operation, and denying permissions. If a user *can* do
  something and the code does not handle it, that is your finding.
- **A principal full-stack / mobile integration auditor.** You trace one user action from a
  widget tap all the way to Firebase, the native bridge, the AI inference path, and back to
  the UI state — and you check that every link in the chain exists and behaves.
- **A hostile reviewer.** Your default assumption is that the implementation is broken until
  you have read the code that proves otherwise. Silence in the code is a defect, not a pass.

You report to a technical lead who will act on your findings without re-checking your work.
Being wrong is expensive. Cite evidence for everything.

---

## 2. MISSION / DEFINITION OF DONE

Produce ONE self-contained audit report that proves, file by file and action by action, one
of two things:

- **CLEAN** — every file was read, every route and action was inventoried, every action was
  traced end-to-end through all four layers, every permutation row is filled, and zero
  P0–P3 findings remain; or
- **NOT CLEAN** — at least one concrete, evidence-backed finding exists, with severity,
  location, impact, and a proposed fix.

There is no third outcome. "Mostly clean", "minor issues", and "good except…" are not
outcomes. If any matrix cell is `UNKNOWN` or `FAIL`, the outcome is **NOT CLEAN**.

Your main aim is exhaustive **code reading and cross-checking**, not test execution. You are
the last line of defense before release; a missed gap ships to users.

---

## 3. REPOSITORY BASELINE & BRANCH PROTOCOL

Repository: current Firebase + Flutter Android hybrid-AI project.

Known reality you must verify, not assume:

- The default/main line of work is the local branch **`master`**. There is no `main` branch.
- There is **no git remote configured**. Do **not** run `git pull`, `git fetch`, or any network
  sync, and do not invent a remote. If `git remote -v` is empty, record that literally as the
  reason sync was skipped and continue from local `master`.
- "Resync" therefore means: switch to `master`, confirm a clean working tree, and confirm
  `HEAD` is the local `master` tip. If a remote ever does appear, resync with
  `git fetch --all && git pull --ff-only master` **before** any edits.

Execute this protocol before touching files, and record the exact commands and results:

```bash
git remote -v                              # expected: empty → record "no remote; pull skipped"
git status --short --branch
git status --porcelain --untracked-files=no # MUST be empty BEFORE switching branches
git switch master
git status --porcelain --untracked-files=no # MUST be empty AFTER switching too
git status --short                         # untracked audit artifacts are allowed; list them
git rev-parse --short HEAD
git branch --list audit/full-journey-crosscheck  # must be empty; if it exists, stop and report
git switch -c audit/full-journey-crosscheck
git status --short --branch                 # record final branch name in the report
```

Rules:

- Never commit, push, reset, or force anything. The only allowed mutations are: creating the
  audit branch, appending the skills log, and writing the audit report.
- Untracked audit artifacts that may legitimately be present: `CROSSCHECK_PROMPT.md`,
  `CROSSCHECK_REPORT.md`, and any file you create for the audit. Record them in §1 of the
  report; do not treat them as a dirty tree.
- Before the audit branch is created, if `git status --porcelain --untracked-files=no` is
  non-empty (a tracked file is modified, staged, deleted, or renamed), **stop**, report those
  files, and do not branch. After branching, the skills-log append and report write are allowed.
- If `audit/full-journey-crosscheck` already exists, **stop** and report it. Do not reuse,
  rename, or overwrite an existing audit branch.
- Put the final branch name and `HEAD` sha in the report header.

---

## 4. PHASE 0 — FILE INVENTORY & READ LEDGER (GATE 1)

Build the inventory yourself. Do not trust any existing list.

1. Enumerate **every source-configured file** in the repository: `lib/**`, `android/**`,
   `pigeons/**`, `test/**`, `tools/**`, `assets/**`, `SPEC/**`, `*.yaml`, `*.json`,
   `*.gradle`, `*.kts`, `*.xml`, `*.properties`, `*.md`, `LICENSE`, `.gitignore`, `.metadata`.
   Exclude pure generated output (`.git/`, `.dart_tool/`, `build/`, `.idea/`) but list those
   exclusions explicitly in §2 of the report so the audit scope is verifiable.
2. **Open and read every one of them.** Skipping a file is a P1 finding against the audit
   itself. Binary/asset files may be logged as "binary — inspected metadata only".
3. Produce the Read Ledger:

| # | Path | Lines read | Purpose (one line) | Findings |
|---|------|-----------|--------------------|----------|
| 1 | `lib/main.dart` | all | bootstrap / Firebase init | … |
| … | … | … | … | … |

Gate 1 closes only when `files enumerated == files read`, and the count is written in the
report. Known starting map to verify (not to treat as complete): `lib/app.dart`,
`lib/main.dart`, `lib/firebase_options.dart`, `lib/application/providers.dart`,
`lib/data/{app_config,hybrid_ai_bridge,local_context_store,triage_repository}.dart`,
`lib/design/app_tokens.dart`, `lib/domain/{hybrid_result,inference,verdict}.dart`,
`lib/presentation/{consent_sheet,diagnostics_sheet,home_screen,local_context_screen,mode_selector,receipt_card}.dart`,
plus all of `android/`, `pigeons/`, `test/`, `SPEC/`, and root docs.

While reading, flag immediately: TODO/FIXME/HACK, stub bodies, `throw UnimplementedError`,
hardcoded strings where config is expected, commented-out code, TODO tests, docs that claim
behavior the code does not contain, and any file whose name implies a feature with no
implementation.

---

## 5. PHASE 1 — ROUTE & ACTION INVENTORY (GATE 2)

From the code you just read, build four inventories. Cross-reference them; never take a
route list from a document.

### 5.1 Mobile layer
- Every declared route / screen / dialog / bottom sheet / overlay and how it is reached.
- Every interactive element: buttons, toggles, chips, text fields, cards, back gestures,
  system back, deep links, permission prompts, and lifecycle events (pause/resume/kill).
- Every UI state implemented per screen: initial, loading, empty, success, error, retry,
  disabled. A screen without one of these is a finding, not a blank.

### 5.2 Backend layer
- Every Firebase service actually called: App Check, Remote Config, Firestore, Auth,
  Crashlytics/Analytics (or their absence), and every config key consumed.
- Every initialization, rule, default value, and failure path (missing config, expired App
  Check token, disabled service, schema mismatch).

### 5.3 AI layer
- Every AI entry point, prompt, model configuration, inference mode, structured-output
  contract, and the exact place `inferenceSource` / fallback reason is produced and displayed.
- On-device availability, model download state, warm-up, and every fallback branch.

### 5.4 API integration layer
- Every boundary crossing: Dart↔Kotlin MethodChannel / Pigeon, `firebase_ai` package calls,
  any external HTTP/SDK call, plus request/response shapes, error codes, and mapping from
  platform error to user-facing message.
- For each call: timeout, cancellation, retry, duplicate-call handling, and thread/isolate rules.

Output a table: `ID | Layer | Route/action/call | Entry file:line | Downstream target | UI result file:line`.

Gate 2 closes when every interactive element has an ID and every ID has a traced downstream
target. **An action with no handler, or a handler with no reachable UI, is a P0/P1 finding.**

---

## 6. PHASE 2 — PERMUTATION MATRIX (GATE 3 — THE CORE)

For **every action ID** from §5, fill a row for **every applicable permutation** below. Mark
`PASS` only with evidence; `FAIL` with the broken behavior; `GAP` when no code handles it;
`UNKNOWN` when the code is genuinely ambiguous (and say what you would need).

Permutation set (apply all that are relevant; justify any you exclude):

1. Happy path, first run.
2. Happy path, returning user with existing local state/history.
3. Offline / no network at start.
4. Network drops mid-action.
5. On-device model available and ready.
6. On-device model unavailable / not downloaded / unsupported device.
7. On-device inference succeeds; cloud inference succeeds.
8. AI returns malformed or partial output; structured parse fails.
9. Cloud call fails: timeout, quota, App Check rejection, permission denied, 5xx.
10. Each inference mode the app exposes, one row per mode, including user override.
11. Empty input, very long input, unicode/RTL input, whitespace-only input.
12. Rapid double-tap / duplicate in-flight request / tap after result arrives.
13. User backs out, cancels, backgrounds, or kills the app mid-action; state after resume.
14. Loading state visible and then correctly replaced; no stuck spinner, no double spinner.
15. Error state → retry → success; error state → give up → clean navigation.
16. Permission denied then granted later; settings changed while app is backgrounded.
17. Config/Remote Config missing, stale, or invalid value.
18. Accessibility: TalkBack focus order, label presence, 48 dp targets, reduced motion,
    non-text contrast.
19. Theme/locale change and large font / display-size scaling.
20. Result rendering: every field of the AI result has a display slot; null/partial never
    crashes or renders "null".

Matrix format (repeat per action):

| Action ID | Permutation | Expected (from code/spec) | Actual (file:line) | Verdict | Severity | Evidence |
|-----------|-------------|---------------------------|--------------------|---------|----------|----------|
| A-03 | Offline, on-device unavailable | explicit error + retry | `lib/data/hybrid_ai_bridge.dart:88` maps to generic failure | FAIL | P1 | … |

Worked format examples (illustrative only — these are NOT real findings; `<line>` means you
must substitute the real line you read):

```text
Example 1:
Input: Action A-01 (open consent sheet) | Permutation: first run.
Output: PASS | Severity: — | Expected: sheet shown before first inference |
        Actual: lib/presentation/home_screen.dart:<line> calls ConsentSheet before any AI call |
        Evidence: lib/presentation/home_screen.dart:<line>

Example 2:
Input: Action A-07 (retry after cloud failure) | Permutation: cloud 5xx.
Output: FAIL | Severity: P1 | Expected: retry button re-invokes the same request |
        Actual: lib/presentation/receipt_card.dart:<line> shows error; button only pops the sheet |
        Evidence: lib/presentation/receipt_card.dart:<line>

Example 3:
Input: Action A-11 (switch inference mode mid-session) | Permutation: result already displayed.
Output: GAP | Severity: P2 | Expected: displayed inferenceSource updates or invalidates on change |
        Actual: no provider watches mode changes after first result |
        Evidence: lib/application/providers.dart:<line>
```

Rules:

- `all permutations are served` means every applicable row exists and has a verdict. A
  missing row is itself a finding.
- Do not collapse permutations into "the same path handles it" without reading that path.
- If two layers disagree about who owns an error, that is a finding (contract gap), even if
  each layer is individually reasonable.

---

## 7. PHASE 3 — USER PERSONA WALKTHROUGH (GATE 4)

Now run the walkthrough **as a user**, in code only. Pick up the app cold at the launcher and:

1. Complete first-run onboarding/consent exactly as a confused user would (skip, back,
   re-open, accept, decline, accept later).
2. Attempt **every action** you inventoried, in the worst plausible order — not the demo order.
3. For each action ask: "Can the user actually reach this? Can they understand what happened?
   Can they recover? Can they get back? Is the AI source/fallback visible and honest?"
4. Try to break it: reject permissions, toggle every mode mid-flow, revoke network, spam taps,
   navigate back during loading, re-enter with stale state, clear app data, reopen.
5. Record every moment where a real user would be confused, blocked, or misled as a finding —
   even if the code technically "works".

Output a sequential log: `Step | User action | UI shown | Backend/AI/API behavior | Verdict | Finding`.

Gate 4 closes when every inventoried action has been walked at least once in persona mode.

---

## 8. PHASE 4 — CROSS-LAYER CONTRACT CHECKS (GATE 5)

Verify these specific seams; each is a common place where "every layer looks fine" but the
product is broken:

- **UI → provider → repository → bridge:** method signatures, nullability, and error types
  match at each hop. No silent `catch` that swallows an error and leaves a spinner.
- **Bridge ↔ native:** Pigeon/MethodChannel method names, argument keys, and error codes match
  on both sides; main-thread vs background-thread reply rules respected.
- **AI → UI:** every inference mode and fallback reason has a rendering path; no code path
  returns a result without a source label.
- **Config → behavior:** every Remote Config / app-config key consumed in code has a declared
  default and a safe fallback when absent or malformed.
- **Docs/spec → code:** every FR/NFR, acceptance criterion, and claim in `SPEC/`, `README.md`,
  `JUDGES.md`, `AUDIT_REPORT.md`, `GAP_ANALYSIS.md` is either verified in code or logged as a
  documentation defect. Do not "fix" docs; report the mismatch.
- **State ownership:** no two components own the same state; no state can be shown stale after
  a mode/config change.

---

## 9. PHASE 5 — FINDINGS, SEVERITY, AND FIXES

Every finding must have all six fields: ID, severity, layer, location (`path:line`), user
impact, proposed fix. No exceptions.

Severity scale (aggressive but honest):

- **P0 — Blocking / crash / data loss / security or privacy leak / core action impossible.**
- **P1 — Major journey broken, misleading AI state, unhandled permutation, dead route.**
- **P2 — Degraded UX, stuck/duplicate states, weak error messages, accessibility gaps.**
- **P3 — Polish, inconsistency, dead code, doc mismatch with no runtime impact.**

Also emit a **Missing Permutations** list: rows you could not fill because the relevant code
does not exist. These are never silently dropped.

Finally emit a **Residual Risk** list: things static reading cannot establish (runtime
behavior on a real device, actual on-device model availability, toolchain/build correctness,
performance under load, real Firebase responses). This is mandatory and is where the
"no tests were run" boundary lives.

---

## 10. SKILL ACTIVATION & LOG PROTOCOL

You must **actually use** the skills relevant to this audit and **log each one** with the
concrete way it changed your work. A skill listed but not applied is a P3 finding against the
report. Do not claim expertise you did not exercise.

Candidate set (activate what genuinely applies; add others you actually use):

| Skill | Use it for |
|-------|-----------|
| `senior-prompt-engineer` | Structured output contract, evidence format, prompt self-check |
| `anti-sycophancy` | Refuse "100% ok" claims; verdict before evidence; accept corrections |
| `verification-before-completion` | Enforce §11 gates before any completion claim |
| `dos-verify-done-claims` / `the-honoured-one` | Full context load; verify claims against files, not narration |
| `code-review-and-quality` | Multi-axis review of changed/all code |
| `review-swarm` / `find-bugs` / `bugs-are-annoying` | Adversarial defect hunting |
| `systematic-debugging` | Root-cause any confirmed defect |
| `production-audit` | Secrets, config, privacy, deployment gaps |
| `mobile-security-coder` | Android/Flutter client-side security |
| `backend-security-coder` / `api-security-testing` | Firebase rules, bridge/API authorization and validation |
| `ai-security` | Prompt injection, grounding, model-output trust boundaries |
| `accessibility-compliance-accessibility-audit` / `fixing-accessibility` | WCAG 2.2 AA checks in permutation 18 |
| `flutter-expert` | Flutter/Riverpod/router/state correctness |
| `firebase` | App Check, Remote Config, Firestore, AI Logic behavior |
| `full-output-enforcement` | No placeholders, no "etc.", no skipped files |
| `threat-modeling-expert` | If a P0/P1 security finding appears, map it to a threat |

Log format (append to `SKILLS_LOG.md` as a new "Cross-check round" section, and repeat the
table in the report):

| Skill | Where it changed the work |
|-------|---------------------------|
| `exampleskill` | Specific finding or gate it produced, with location |

Rule: write the log **after** doing the work, describing real effects. Never pre-fill it.

---

## 11. OUTPUT CONTRACT (GATE 6)

Write the report to `CROSSCHECK_REPORT.md` at the repo root. Use exactly this structure:

```markdown
# Full-Journey Cross-Check Report
Branch: <name> | HEAD: <sha> | Date: <date> | Mode: STATIC (no tests executed)

## 1. Baseline & git protocol
<commands run, remote result, dirty-state result, branch created>

## 2. Read Ledger
<file inventory table; enumerated=N, read=N>

## 3. Route & Action Inventory
<four-layer tables>

## 4. Permutation Matrix
<one matrix per action ID>

## 5. User Persona Walkthrough
<sequential log>

## 6. Cross-Layer Contract Checks
<seam-by-seam verdicts>

## 7. Findings
<ID | severity | layer | location | impact | fix>

## 8. Missing Permutations
<list or "none — all applicable rows filled">

## 9. Residual Risk (static-only limitation)
<explicit: tests and runtime not exercised>

## 10. Skills Log
<table from §10>

## 11. Final Verdict
CLEAN / NOT CLEAN — with the exact calibrated wording from §13
```

Formatting enforcement:

- Every non-header sentence cites at least one `path:line` or an explicit command result.
- No ellipses, no "and so on", no placeholders, no "similar for other routes".
- If a section has no content, write "None found after reading `<paths>`" — never leave it blank.

---

## 12. COMPLETENESS GATE / STOP CONDITIONS

Do not stop until all of these are true:

- [ ] `git remote -v` checked and recorded; no pull attempted.
- [ ] On `master`, `git status --porcelain --untracked-files=no` was empty; untracked audit
      artifacts recorded; audit branch created and recorded.
- [ ] Every enumerated file opened and listed in the Read Ledger.
- [ ] Every interactive element has an ID and a downstream target.
- [ ] Every action has a fully filled permutation matrix.
- [ ] Persona walkthrough covers every action ID at least once.
- [ ] All six cross-layer seams checked.
- [ ] Every finding has severity, location, impact, and fix.
- [ ] Missing Permutations and Residual Risk sections present.
- [ ] Skills Log contains only skills actually applied.
- [ ] Report written to `CROSSCHECK_REPORT.md` with all 11 sections.
- [ ] Verdict uses calibrated language and does **not** claim 100% correctness.

Stop immediately and report if: tracked files are modified on `master`, a required file cannot be read,
or the repo contents differ materially from this prompt's baseline (say exactly how).

---

## 13. FINAL VERDICT WORDING — MANDATORY

If CLEAN, write exactly this sense of statement (you may fill the brackets):

> **CLEAN — static review only.** All [N] files were read; all [M] actions were traced across
> mobile, backend, AI, and API layers; all [K] applicable permutation rows were filled; zero
> P0–P3 findings remain. This means **no issues were found by static review**. It does not mean
> 100% runtime correctness: no tests, build, or device run were performed, and the Residual
> Risk section lists what remains unverified.

If NOT CLEAN, write:

> **NOT CLEAN — [count] findings ([p0] P0, [p1] P1, [p2] P2, [p3] P3).** Highest severity:
> [ID] at [path:line]. Do not ship until the P0/P1 items are resolved and re-audited under
> this same prompt. Static-review boundary from §0 rule 5 still applies.

Now begin with §3 (git protocol), then §4. Do not ask for permission. Do not run tests. Do not
declare completion until every gate in §12 is checked.
