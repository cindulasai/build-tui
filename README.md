# build-tui

A Claude Code skill that builds terminal UI apps end-to-end from a one-line idea. It researches the closest existing TUIs, confirms your requirements one category at a time, builds with evidence-gated adversarial verification in a real terminal, and packages the app so anyone installs it with one command on Windows, macOS or Linux.

## Install

```
/plugin marketplace add cindulasai/build-tui
/plugin install build-tui@build-tui
```

Local checkout: `/plugin marketplace add C:\path\to\build-tui`.

## Use

```
/build-tui a disk usage explorer that lets me delete big folders safely
```

If your Claude Code lists plugin skills with a namespace, invoke it as `/build-tui:build-tui`.

## What makes it different

- Researches 3–5 comparable TUIs first: adopts what users love, fixes what they complain about
- Blanket-confirm interview: accept a proposal per category, or get grilled until nothing is guessed
- 16-point TUI contract (11 UX + 5 security: keys, resize, NO_COLOR, terminal restore, escape-injection sanitizing, checksums)
- Verification in a real pseudo-terminal, plus an independent adversary attack sweep
- Release pipeline, checksum-verifying one-line installers, CI matrix and VHS demo GIF, proven locally where the host allows (the demo renders in CI when local VHS is broken, e.g. native Windows)
- Never publishes for you: prints the exact commands instead

## License

MIT
