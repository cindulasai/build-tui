Free, open-source hobby project. No affiliation.

<h1 align="center">build-tui</h1>

<p align="center">
  <b>Turn a one-line idea into a real terminal app —<br>
  researched, tested in an actual terminal, and installable with one command.</b>
</p>

<p align="center">
  <code>build-tui</code> · Windows · macOS · Linux · MIT · zero dependencies
</p>

---

## The one layer this adds

Plenty of tools can turn an idea into code. Terminal apps are where that
quietly goes wrong: the unit tests pass, and then the real terminal tells a
different story — keys that do nothing, a screen that shreds on resize, a
crash that leaves your shell in raw mode, a filename that injects escape codes,
an installer that only works on the machine that built it.

So `build-tui` takes the evidence-gated build loop from
[build-something](https://github.com/cindulasai/build-something) and adds one
thing on top, just for TUIs:

> **Nothing ships until it passes a 16-point TUI contract inside a real
> pseudo-terminal, an independent adversary has attacked it there, and a
> non-technical user can install it with one line on their OS.**

That one idea is the whole point. Everything else just supports it.

## Who is this for?

- **Makers who live in the terminal** and want their own lazygit / k9s / btop-style
  tool without learning a TUI framework first.
- **Non-experts** who can describe the tool they want but can't tell whether the
  AI's "it works!" survives a real terminal — the contract and evidence do that
  telling for them.
- **Busy engineers** who want a working, packaged first version with CI and
  installers already wired, so review starts from something that runs.
- **Anyone who's been burned** by a TUI that passed its tests and broke the moment
  a real person pressed Ctrl+C.

## When to use it (and when not)

**Reach for it when** you want a complete, interactive terminal app — keyboard-first,
resize-safe, installable — from a short prompt, and you care about it actually
working on someone else's machine.

**Maybe skip it when** you need a one-shot script with no UI, a GUI or web app, or
surgical edits inside a large existing codebase. For general apps,
[build-something](https://github.com/cindulasai/build-something) is the better fit.

## What can you build with it?

It shines on **interactive terminal tools with a testable core**:

- Explorers — disk usage, logs, JSON/CSV, git history, processes
- Clients — HTTP/API, database, Kubernetes, message queues
- Dashboards — system monitors, CI status, cost trackers
- Workflow tools — todo/habit boards, snippet managers, launchers

**Try pasting one of these:**

```text
/build-tui a disk usage explorer that lets me delete big folders safely
/build-tui an API request client that saves requests in collections and pretty-prints JSON
/build-tui a log viewer that tails several files, filters by level and highlights errors
/build-tui a kanban board for my todo.md file with vim keys
/build-tui a system monitor with CPU, memory and a sortable process list
/build-tui a SQLite browser: tables on the left, query editor and results on the right
```

Rule of thumb: **if you'd use it in a terminal every day, this loop makes sure it
behaves like the tools you already trust.**

## How it works

One seed idea runs through eight phases, and every artifact lands in one git repo:

| Phase | What happens |
|---|---|
| 0 · Probe | Detects your OS, shell, terminal and toolchains |
| 1 · Research | Studies the 3–5 closest existing TUIs — what users love, what they complain about, security incidents |
| 2 · Interview | 8 categories (purpose, features, screens with ASCII mockups, keymap, data, stack, packaging, security) — **accept a proposal per category, or get grilled until nothing is guessed** |
| 3 · Plan | Spec → plan → stories with Gherkin acceptance criteria |
| 4 · Build | Walking skeleton first; evidence-gated stories; a fresh-context adversary re-checks each one |
| 5 · Attack sweep | An adversary attacks the release build in a real terminal: tiny sizes, resize mid-render, NO_COLOR, piped stdin, hostile escape codes, CJK/emoji, Ctrl+C |
| 6 · Ship (local) | Release config, checksum-verifying `curl \| sh` and `irm \| iex` installers, CI matrix, VHS demo — proven locally, **publish commands printed, never run** |
| 7 · Report | Honest scoreboard: `done` / `done-self` / `done-unverified` / `blocked` |

Stack is chosen per app from a decision matrix: **Go + Bubble Tea v2** by default,
**Rust + Ratatui** for heavy data or high refresh, **Python + Textual** for
widget-rich apps, **TypeScript + OpenTUI** for JS shops.

## The TUI contract

Every build is held to 16 checks, each needing evidence that can actually fail:

- **UX (11)** — `?` help, `q`/`Esc`/`Ctrl+C` always work, footer shows the keys for
  the current screen *including dialogs*, `/` filter with a visible query, arrows and
  `hjkl`, usable at 80×24 and graceful at 40×10, NO_COLOR, OS-standard config paths,
  no frozen UI, sane non-TTY behavior, destructive actions default to No.
- **Security (5)** — every external string stripped of escape/control sequences,
  terminal restored on exit/signal/panic, secrets never rendered or logged and no
  shell-string commands, a clean dependency audit, and installers that abort on a
  checksum mismatch.

## This isn't a pitch — it's measured

The skill was built test-first: an agent built the same kind of app **without** it,
then pilot builds ran **with** it, each scored by a *separate* agent that re-ran
everything itself against a fixed 26-item rubric (the 16 contract checks plus
packaging and process). Every failure became a skill fix, then a fresh pilot ran on
the final version.

| Run | Skill | Pass | Fail | Unverified |
|---|---|:---:|:---:|:---:|
| Disk explorer, Go | none | 8 | 17 | 0 |
| Disk explorer, Go | early version | 21 | 2 | 3 |
| API client, Rust | early version | 20 | 5 | 1 |
| API client, Rust | **final version** | **22** | **2** | **2** |

Real catches along the way — each now a rule in the skill:

- a delete confirm where **Enter meant yes**
- an app that **hung forever** when stdin was piped
- a filter box whose **typed query was invisible**
- a Rust app with **no SIGTERM handler**, and a cargo-dist installer that
  **installed a swapped binary** without checking its hash
- publish steps that could have **pushed `.env` files and build junk** to a public repo
- a terminal-test crash check that **could never fail** (a tui-test regex quirk)

The final run's two fails — a security advisory published after the build, and an
installer accepting an architecture the release didn't ship — are closed by checks
added afterwards. Full score files live in [`eval/results`](eval/results).

## Install

**macOS / Linux**

```bash
git clone https://github.com/cindulasai/build-tui.git
cp -r build-tui/skills/build-tui ~/.claude/skills/
```

**Windows (PowerShell)**

```powershell
git clone https://github.com/cindulasai/build-tui.git
Copy-Item -Recurse build-tui\skills\build-tui $HOME\.claude\skills\
```

Then describe the terminal app you want, or run `/build-tui <idea>` in Claude Code.
Copy the whole folder — the skill loads its `references/` and `templates/` on demand.

## What build-tui does

| | |
|---|:---:|
| Research of comparable TUIs before building | ✅ |
| Accept-or-grill interview, one category at a time | ✅ |
| Spec → plan → stories → evidence-gated build | ✅ |
| **16-point TUI contract proven in a real pseudo-terminal** | ✅ |
| **Independent adversary attack sweep on the release build** | ✅ |
| **Checksum-verifying one-line installers + CI matrix for Windows, macOS, Linux** | ✅ |
| Never publishes for you — prints the exact commands | ✅ |

## Honest limitations

- **It costs tokens and time.** A full build with research, per-story adversaries
  and an attack sweep is a long run; on smaller plans it can span usage-limit
  resets. It resumes from its ledger, but budget for it.
  [RTK](https://github.com/rtk-ai/rtk) and
  [caveman](https://github.com/juliusbrussee/caveman) help trim output overhead.
- **Validated on a Windows host.** macOS and Linux paths are covered by the
  generated CI matrix, not by local runs. Things a Windows machine can't observe —
  SIGTERM, the VHS demo render (a
  [known VHS hang](https://github.com/charmbracelet/vhs/issues/631)) — are marked
  `unverified` and handed to CI rather than faked.
- **The evidence is a small study.** Four scored runs across two apps and two
  stacks, judged by Claude-based scorers against a fixed rubric — real signal, not
  a controlled trial. The last fixes were verified by tests and review, not by
  another full pilot, and Python/TypeScript stacks haven't had a pilot yet.
- **"Passes the contract" means the checks ran and passed**, not "bug-free." Pure
  look-and-feel still rests on judgment and is labeled that way.

## A note from me

I built this because terminal apps are the tools I trust most — and the easiest
place for an AI build to look done when it isn't. It stands on
[build-something](https://github.com/cindulasai/build-something),
[Superpowers](https://github.com/obra/superpowers) and Spec Kit, and on the TUIs
that taught the conventions: lazygit, k9s, btop and yazi. If it helps you ship a
terminal tool that actually works, that's enough for me. Contributions, critiques
and forks are warmly welcome. 💛

## License

[MIT](LICENSE) — use it, change it, sell what you build with it. Attribution
appreciated, never required.

---

<p align="center"><i>Built test-first, the same way it builds for you:<br>
no rule without a failing run that proved it was needed.</i></p>
