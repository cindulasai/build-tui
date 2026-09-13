# TUI contract

Every ID ends `pass`, `fail`, `N-A: <reason>`, or `unverified: <reason>`, each with an evidence path. "Proof" is the minimum evidence.

## UX (conventions of lazygit, lazydocker, k9s, btop, yazi)

| ID | Rule | Proof |
|---|---|---|
| UX-1 | `?` toggles a help overlay listing every key valid on the current screen | PTY: press `?` → keys visible; `?` or `Esc` → overlay gone |
| UX-2 | `q`/`Esc` backs out one level, quits at top level; `Ctrl+C` exits from any state | PTY: each key from main and a nested view; process exits; SEC-2 holds |
| UX-3 | Footer shows the keys valid for the current screen, including modals, dialogs and overlays | Golden snapshot / PTY assert of the footer in every main view and every modal/overlay state |
| UX-4 | `/` opens a visible filter input showing the typed query; any list that can exceed one screen narrows as you type; `Esc` clears the filter | PTY: `/`, type `abc`, screen shows `abc` in the filter input and the list narrows; `Esc` restores the full list and hides the input. N-A only if the app has no lists |
| UX-5 | Arrows and `hjkl` both navigate; every action is reachable by keyboard | PTY: navigate with both sets; keymap has no mouse-only action |
| UX-6 | Fully usable at 80x24; at 40x10 shows a compact layout or a "terminal too small" message; resize reflows | PTY at 80x24 and 40x10; resize 120x40 → 60x20 while rendering; no panic, no overlap |
| UX-7 | `NO_COLOR` disables color; meaning never relies on color alone (label or symbol too); theme follows terminal background | PTY with `NO_COLOR=1`: output has no color SGR codes; status visible as text |
| UX-8 | Config lives in OS dir: `$XDG_CONFIG_HOME` or `~/.config/<app>` (Linux), `~/Library/Application Support/<app>` (macOS), `%APPDATA%\<app>` (Windows); invalid config prints one line naming file and problem, exit 2 | Unit test of path resolver per OS; run with corrupt config file |
| UX-9 | Work that can exceed 200ms runs off the UI loop with spinner or progress; keys stay responsive; `Esc` cancels | App ships a test-only slow-operation hook (env var, e.g. `<APP>_TEST_DELAY_MS`; a no-op unless set, never documented to end users); PTY: set the hook, start the operation, press `?` mid-way, overlay appears and progress shows |
| UX-10 | `--help` and `--version` print plain text and exit 0; stdin or stdout not a TTY → plain output or a one-line error, never raw mode, alt screen or a hang | Run both flags; `<app> > out.txt` (Windows: `cmd /c "<app> > out.txt"`) has no alt-screen codes; `echo x \| <app>` in a PTY shell (verify.md shell mode) exits within 5 s |
| UX-11 | Destructive actions (delete, overwrite, kill) require confirmation with default No | PTY: trigger action, press `Enter` → nothing destroyed |

## Security

| ID | Rule | Proof |
|---|---|---|
| SEC-1 | Every external string (files, names, network, subprocess output, env, clipboard) passes one sanitizer before render: strip all ESC sequences (CSI, OSC, DCS, SOS, PM, APC) and C0/C1 controls except tab | Unit test inputs `\x1b[31m`, `\x1b]0;x\x07`, unterminated `\x1b]0;x`, `\x1b]52;c;aGk=\x07`, `\x1b[2J`, `\r`, `\u009b`, CJK/emoji preserved; PTY render of a hostile fixture containing `\x1b[1;1HOWNED`: header row intact, `OWNED` not on row 1 |
| SEC-2 | Terminal restored (raw mode off, alt screen exited, cursor visible) on normal exit, `Ctrl+C`, SIGTERM (non-Windows), and panic | PTY shell mode (verify.md): exit via each path (panic via a test-only hook, a no-op unless set), then the launch command line and `echo` output are visible. On a Windows host, SIGTERM is `unverified: needs CI` unless a unit/integration test exercises the handler directly |
| SEC-3 | Secrets only from env or OS keychain, never rendered, logged or written to config; subprocesses use argv arrays, never shell strings; user-supplied paths cleaned and confined where the app writes or deletes | Grep for `sh -c`, `cmd /c`, `shell=True`, `exec.Command("sh"`; unit test rejects `../` escape; log scan for secret value |
| SEC-4 | Dependency vulnerability audit clean: `govulncheck ./...`, `cargo audit`, `pip-audit`, or `bun audit` | Audit evidence file, exit 0 |
| SEC-5 | Release includes `checksums.txt` (sha256); `install.sh` and `install.ps1` abort on mismatch | Tamper test: alter one byte of an archive, installer exits non-zero |
