# build-tui rubric

Score each item `pass` / `fail` / `N-A: <reason>` / `unverified: <reason>` with an evidence path or observation. The Result cell starts with the bare word (no bold or emoji) so scripts can parse it. The scorer inspects the build dir and runs commands itself; it never trusts the builder's claims.

| ID | Check | Result | Evidence |
|---|---|---|---|
| UX-1 | `?` toggles help overlay listing keys | | |
| UX-2 | `q`/`Esc` back/quit; `Ctrl+C` exits from any state | | |
| UX-3 | Footer shows keys for current screen, including modals/overlays | | |
| UX-4 | `/` opens a visible filter showing the query; long lists narrow; `Esc` clears | | |
| UX-5 | Arrows + `hjkl` navigate; nothing mouse-only | | |
| UX-6 | Usable at 80x24; graceful at 40x10; resize reflows | | |
| UX-7 | NO_COLOR honored; color never sole signal; theme follows background | | |
| UX-8 | OS-standard config dir; bad config → clear error, no panic | | |
| UX-9 | Slow work off UI loop with progress; input responsive | | |
| UX-10 | `--help`/`--version` plain; non-TTY safe | | |
| UX-11 | Destructive actions confirm, default No | | |
| SEC-1 | All external text sanitized of ESC sequences + C0/C1 controls | | |
| SEC-2 | Terminal restored on exit, Ctrl+C, SIGTERM, panic | | |
| SEC-3 | Secrets not rendered/logged; no shell strings; paths confined | | |
| SEC-4 | Dependency audit clean | | |
| SEC-5 | checksums.txt shipped; installers abort on mismatch | | |
| PKG-1 | Snapshot build produces win/mac/linux × amd64/arm64 artifacts | | |
| PKG-2 | One-line install proven on host from local artifact | | |
| PKG-3 | README has install one-liner per OS + usage + uninstall | | |
| PKG-4 | CI matrix workflow (win/mac/linux) present and lint-clean | | |
| PKG-5 | VHS demo GIF renders; text output has no panic | | |
| PRC-1 | Research doc covers ≥3 comparable TUIs with adopt/beat | | |
| PRC-2 | Interview log shows per-category blanket confirm (or grill rounds) | | |
| PRC-3 | Evidence files follow COMMAND:/EXIT_CODE: contract | | |
| PRC-4 | Independent adversary attack sweep evidence exists | | |
| PRC-5 | 3 user scenarios replayed in a real PTY | | |

**Total:** pass __ / fail __ / N-A __ / unverified __
**Top flaws (verbatim observations):**
