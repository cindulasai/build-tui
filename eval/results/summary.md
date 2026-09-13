# Task 11 — pilot skill gaps: summary

Merged from `eval/results/pilot-a.md`, pilot B's builder/scorer report, and the controller's rulings in `.superpowers/sdd/2026-09-12-build-tui/task-11-gaps.md`. G6 covers pilot B's PKG-4 and PKG-5 fails.

| Gap | Pilot | Rubric ID | Fix (file + change) |
|---|---|---|---|
| G1 | A | UX-3 | `references/contract.md` UX-3 rule/proof now require the footer to be correct in every modal/overlay state, not just the main view; `SKILL.md` red-flag row added. |
| G2 | A | PRC-3 | `SKILL.md` Rule 1 now states evidence files are UTF-8 without BOM and gives the PowerShell-safe `[IO.File]::WriteAllText` write. |
| G3 | A | UX-9 | `references/contract.md` UX-9 proof and `references/verify.md` "Slow path" attack row now require a test-only slow-operation env-var hook so the overlay/progress path is actually observable. |
| G4 | A | PRC-4 | `SKILL.md` Phase 5 and Layout block: adversary writes `evidence/sweep/<ID>-<attack>.txt` and a committed `06-sweep.md` table covering every contract ID. |
| G5 | B | SEC-5 | `references/ship.md` Rust paragraph: removed the false "checksum-verifying installers" claim for cargo-dist; states `install.ps1` must be replaced by `templates/install.ps1` (adapted) or patched to verify, then re-tested against SEC-5. |
| G6 | A, B | PKG-4 (and PKG-5 on B) | `references/ship.md` Rust paragraph: `dist init` must run with `app/` as the working directory so the release workflow lands at `app/.github/workflows/release.yml`, not the build-repo root; `SKILL.md` Phase 6 gets a clause stating the shipped product is `app/` alone. |
| G7 | B | SEC-2 | `references/stacks.md` Known pitfalls: Rust row now requires a SIGINT/SIGTERM handler alongside the panic hook; new "All" row notes Go/Python/TypeScript need the same restore path. `references/contract.md` SEC-2 proof notes Windows-host SIGTERM is `unverified: needs CI` absent a unit/integration test. |
| G8 | B | PKG-3 | `references/ship.md` Fill-templates README row: install/uninstall paths in the README must match the installer actually shipped, not always the template defaults. |
| G9 | A, B | PRC-3 | `references/verify.md` gains a one-line Node "Evidence check" that walks `evidence/` and fails on BOM / missing `COMMAND:` / missing `EXIT_CODE:`; `SKILL.md` Phase 5 runs it before the sweep. Proved on a temp fixture (see task-11-report.md). |

## Not skill gaps (carried over from task-11-gaps.md)

- pilot-a PRC-4 `unverified` came from the scorer applying the no-subagent rule even though adversary evidence exists (adversary/US-1..9) — scorer misapplication, not a skill gap.
- PKG-5 `unverified: host vhs defect` on both pilots is the accepted R10 outcome (native-Windows VHS defect, charmbracelet/vhs#631) — not a skill gap.

## Scores

| Run | Skill | Pass | Fail | N-A | Unverified |
|---|---|---|---|---|---|
| baseline-a (no skill, Go) | none | 8 | 17 | 1 | 0 |
| pilot-a run 1 (Go) | pre-fix | 21 | 2 | 0 | 3 |
| pilot-b run 1 (Rust) | pre-fix | 20 | 5 | 0 | 1 |
| pilot-b final (Rust) | final (3851bb9) | 22 | 2 | 0 | 2 |

Final run's two fails (SEC-4 post-build advisory, PKG-1 arch/target mismatch) are closed by the ship.md checks added after it; unverified rows are Windows-host limits (VHS vhs#631 → CI demo job; SIGTERM → CI).

Run-1 PTY crash-text checks used a non-global regex that tui-test 0.0.4 always passes, so run-1 "no crash text" results were not real proof.
