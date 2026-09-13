---
name: build-tui
description: Use when the user wants a terminal UI (TUI) app, interactive console tool, or terminal dashboard built — "build a TUI for...", "terminal app that...", "lazygit/k9s/btop-style tool for...", "make this CLI interactive" — especially from a rough or one-line idea that must run on macOS, Windows, or Linux.
argument-hint: <one-line TUI idea>
---

# build-tui

Turn one seed idea into a researched, user-confirmed, adversarially verified, installable TUI. Deliverable: `builds/<slug>/` (one git repo) plus the Phase 7 summary.

**Seed:** the skill argument; if empty, the user's message.

## Gate

The request is not for an interactive terminal app (GUI, web, non-interactive script, a question)? Say so in one line and stop.

## Rules

1. **Evidence or it didn't happen.** Evidence file: `.txt`, first line `COMMAND: <exact command>`, last line `EXIT_CODE: <int>`, UTF-8 **without BOM** — Windows PowerShell 5.1 `Out-File`/`Set-Content -Encoding utf8` add one; write with `[IO.File]::WriteAllText($path, $text, (New-Object Text.UTF8Encoding $false))` or from Bash/Node instead. TUI behavior is proven by screen output in a real PTY (references/verify.md), never by exit code or unit tests alone.
2. **The user decides; you propose.** Phase 2 is the only questioning phase. After it, ask nothing except the Phase 7 blocked question.
3. **OS-aware.** Detect the host OS once. Every command, path, installer and README line matches the target OS: PowerShell + winget on Windows, zsh + brew on macOS, sh + distro packages on Linux.
4. **Never:** invent secrets, publish or push, run destructive or paid actions, install tools without the Phase 2 toolchain confirm.
5. **Resume.** `builds/<slug>/00-seed.txt` exists with the same seed → reconcile from `05-ledger.md` and continue. Different seed → suffix `-2`, `-3`.
6. **Lean context.** Journal ≤ 8 lines per story. Evidence files hold output; the ledger holds paths.

## Layout

```
builds/<slug>/
  00-seed.txt  00-interview.md  01-research.md  02-spec.md
  03-plan.md   04-stories.md    05-ledger.md     06-sweep.md
  evidence/US-<n>/   evidence/sweep/<ID>-<attack>.txt   committed proof
  adversary/         gitignored scratch
  app/               the product
```

## Phase 0 — Probe

1. Write `00-seed.txt`. Detect OS, arch, shell, terminal.
2. Probe every toolchain listed in references/stacks.md (version commands only). Record the results; install nothing yet.

## Phase 1 — Research → `01-research.md`

1. Search the web and GitHub for the 3–5 existing TUIs closest to the seed. Prefer high stars and a release in the last 12 months. No close match → nearest category plus lazygit, k9s, btop, yazi.
2. Per app: stars, language/framework, loved features, keymap highlights, top 3 complaints from its issues, security incidents.
3. End with **Adopt** (what users expect), **Beat** (complaints we fix = our edge), **Trends**. ≤ 1 page.

## Phase 2 — Interview → `00-interview.md`, `02-spec.md`

Categories, in order: 1 Purpose & users · 2 MVP features (in/out) · 3 Screens · 4 Keymap · 5 Data & config · 6 Stack · 7 Platforms, packaging & repo owner/name/visibility · 8 Security & privacy.

For each category:
1. Draft a proposal from seed + research: stack from references/stacks.md; keymap and security from references/contract.md; packaging from references/ship.md. Screens = an ASCII mockup at 80x24 for every main view.
2. Ask with AskUserQuestion: proposal in the question text; options **Accept all (Recommended)** and **Adjust**. Up to 4 categories per call.
3. Accept → category locked, never asked again.
4. Adjust → grill rounds of up to 4 questions, 2–4 options each, recommended option first, always including "You decide (recommended: X)". Continue until nothing decision-changing is open. Never override or guess an answer.
5. "Just build" / "stop asking" → every remaining category takes its proposal.

Log every question and answer verbatim in `00-interview.md`. Write `02-spec.md` (≤ 1 page): product statement; top 3 scenarios as keystroke-level steps; features F1..Fn; out of scope; screens; keymap; stack; platforms; security notes; assumptions table (delegated decisions only).

**Toolchain confirm:** tools missing for the locked stack → one AskUserQuestion listing the exact install commands for this OS from references/ship.md. Yes → install, re-probe in a new shell. No → next matrix stack whose toolchain is present (tell the user), else continue and mark affected items `unverified`.

## Phase 3 — Plan & stories → `03-plan.md`, `04-stories.md`

- Plan: architecture ≤ 10 lines, file tree, milestones (M1 walking skeleton: launches, renders a frame, quits cleanly, terminal restored), test strategy per references/verify.md, exact run commands.
- Stories `US-<n>`: statement; Gherkin with happy path plus ≥ 1 negative scenario; checklist naming each oracle by behavior; files touched. Every plan task belongs to a story.
- Mandatory stories, with checklists citing contract IDs: **UX contract** (UX-1..UX-11), **Security** (SEC-1..SEC-4), **Packaging & install** (SEC-5, local proof), **Demo** (VHS).

## Phase 4 — Build loop → `05-ledger.md`, `evidence/`

Setup: `git init` in `builds/<slug>/`; `.gitignore`: `adversary/`; `app/.gitignore`: the app binaries, `dist/`, `target/`, `node_modules/`, `.venv/`, `__pycache__/`, `.env*`, `.tui-test/`, `tui-traces/`. Ledger:

```
# Ledger — <slug>
seed: <seed> | os: <os/arch/shell> | stack: <stack> | toolchain: <status>
SCOREBOARD: done=0 self=0 unverified=0 blocked=0 todo=<N>

| ID | Title | Deps | Status | Attempts | Evidence | Last result |
|----|-------|------|--------|----------|----------|-------------|

## Journal
## Impediments
```

Per story (first `todo` whose deps are finished):
1. **Build** the smallest correct slice in `app/`; write unit/golden tests and, for user-facing stories, PTY tests named by story or contract ID.
2. **Prove**: tests, lint/vet, build, PTY run → `evidence/US-<n>/<seq>-<oracle>.txt`, then run the references/verify.md evidence check. Re-run a test before citing it.
3. **Commit** `US-<n>: <title>` (app/ plus that story's evidence only).
4. **Adversary**: fresh subagent given only the story's Gherkin and checklist, references/contract.md, references/verify.md and the committed app path. It verifies HEAD, re-runs oracles into `adversary/US-<n>/`, and reports pass/fail per item. On a re-check it may be told the one-line prior failure. If it dies, respawn once; if it dies again, run a same-thread check and cap at `done-self`.
5. **Status**: all proven + fresh adversary pass → `done` · adversary same-thread or judgment-only criterion → `done-self` · toolchain missing → `done-unverified` · any fail → attempt+1, fix, re-prove · attempt 3 fails or needs a secret, paid or destructive action → `blocked`.
6. Update the ledger row, SCOREBOARD and journal.

## Phase 5 — Terminal attack sweep

A fresh adversary runs the references/verify.md Attack suite against a release build (no fresh subagent available → same-thread sweep, affected stories capped at `done-self`). Every contract ID gets pass / fail / N-A / unverified, evidence at `evidence/sweep/<ID>-<attack>.txt`, and a row in committed `06-sweep.md` (`| ID | result | evidence |`). Then:
- Run the verify.md evidence check over all of `evidence/`; any failure reopens the owning story.
- Replay the 3 spec scenarios keystroke by keystroke in a PTY.
- Re-run the full test suite from clean.
- Check that every done story has a commit touching its declared files.
- Invoke every feature F1..Fn in the running app.

Any fail → reopen the story → Phase 4.

## Phase 6 — Ship (local) → references/ship.md

The shipped product is `app/` alone, workflows under `app/.github/workflows/`. Fill templates/install.sh, templates/install.ps1, templates/release.yml, templates/demo.tape and templates/README.md.tmpl into `app/` per references/ship.md. Run its local proof: snapshot build of all targets, host-OS one-line install from local artifacts (install dir with a space), tamper test, workflow lint, VHS demo. VHS broken on the host (native Windows, charmbracelet/vhs#631) → PKG-5 `unverified: host vhs defect`, rendered by the CI `demo` job; never block shipping on it. After the local proof passes, commit `app/` (`ship: fill install/CI/demo templates`) — the publish export only contains committed files. Print the publish commands; never run them.

## Phase 7 — Report

- All `done` → "All stories machine-verified."
- Otherwise → exact counts and the IDs that need CI or human review. More than half `done-unverified` → do not claim success.
- Any `blocked` → list IDs and blockers, then ask once: "N stories need your input — take them up now?"

Print only: slug · stack · one-line product statement · artifact paths · SCOREBOARD · contract result (pass/fail/N-A/unverified counts) · install one-liner per OS · publish commands · material assumptions.

## Red flags

| Thought | Reality |
|---|---|
| "Unit tests pass, so the TUI works" | They miss the event loop, resize, exit and terminal restore. PTY evidence required. |
| "Exit code 0, no crash" | Scan the screen for panic/traceback text. |
| "Can't test macOS from here, call it done" | Mark `unverified: needs CI`; the CI matrix covers it. |
| "The user obviously wants X" | Not in the locked spec → it goes in the Assumptions table or it is not built. |
| "Stripping color codes is enough sanitizing" | Strip every ESC sequence and C0/C1 control (SEC-1). |
| "The installer works on my machine" | Prove it from local artifacts in a dir with a space, then run the tamper test. |
| "Publishing is one command, just do it" | Never. Print the commands. |
| "Research is overkill for a small tool" | Phase 1 feeds every Phase 2 proposal; skipping it makes you guess. |
| "Filtering narrows the list, so UX-4 passes" | The typed query must be visible on screen while filtering; assert the query text in the PTY test (UX-4). |
| "Footer is correct on the main screen" | Every modal, dialog and overlay state needs its own footer assertion (UX-3). |
