# Stack decision matrix

Evaluate rows top-down; first match wins. No match → Go. The user's stated preference always wins. Resolve latest stable versions at build time and pin them in the lockfile.

| Pick | When | UI libs | Test harness | Release | Probe |
|---|---|---|---|---|---|
| **Rust + Ratatui** | ≥100k rows/items, ≥30fps redraw, tight memory, or user's ecosystem is Rust | `ratatui`, `crossterm` | `ratatui::backend::TestBackend` + `insta` snapshots | `cargo-dist` (generates sh/ps1 installers + CI) | `cargo --version` |
| **Python + Textual** | Form/table/markdown-heavy data apps, or user's ecosystem is Python and install-by-binary is not required | `textual` | `App.run_test()` Pilot + `pytest-textual-snapshot` | PyInstaller per-OS in CI matrix → same archives + `templates/` installers | `python --version`, `uv --version` |
| **TypeScript + OpenTUI** | User's ecosystem is JS/React and they accept Bun | `@opentui/core` (+ `@opentui/react`) | microsoft/tui-test only | `bun build --compile --target=<bun-os-arch>` → archives + templates installers | `bun --version` |
| **Go + Bubble Tea v2 (default)** | Everything else: dashboards, managers, clients, explorers | `charm.land/bubbletea/v2`, `charm.land/bubbles/v2`, `charm.land/lipgloss/v2` | `teatest` golden output + unit tests on `Update` | GoReleaser v2 + templates installers | `go version`, `goreleaser --version` |

All stacks also need: `node` (tui-test PTY layer), `vhs` + `ttyd` + `ffmpeg` (demo).

## Known pitfalls

| Stack | Pitfall | Guard |
|---|---|---|
| Go | Bubble Tea v2 missed resize events on Windows (charmbracelet/bubbletea#1601) | UX-6 resize attack on Windows; if it reproduces, poll size on a ticker on Windows |
| Go | Blocking I/O inside `Update` freezes UI | All I/O in `tea.Cmd`; UX-9 proof |
| Rust | Panic leaves raw mode on; a panic hook alone does not cover SIGINT/SIGTERM | Install a panic hook **and** a SIGINT/SIGTERM handler (`tokio::signal` or `signal-hook`) that both restore the terminal (SEC-2) |
| Rust | crossterm on legacy conhost/MinTTY lacks events | README states Windows Terminal is required on Windows |
| Python | Users lack Python | Ship PyInstaller binaries; never require `pip` for end users |
| TypeScript | Native Zig core per platform | Build per target in CI matrix; mark unbuilt targets unverified |
| All | Every stack needs a signal handler, not just Rust | Go: Bubble Tea handles OS signals by default (verify); Python and TypeScript install their own signal/exception handler that restores the terminal (SEC-2) |
| All | East-Asian wide chars and emoji misalign columns | Measure with the library's display-width function, never `len()`; UX-6 attack uses CJK/emoji |
