# Verification

## Layers

| # | Layer | Proves | Tool |
|---|---|---|---|
| 1 | Unit + golden | Logic, `Update` transitions, rendered frames | Go: `go test` + `teatest` · Rust: `TestBackend` + `insta` · Python: Pilot + `pytest-textual-snapshot` |
| 2 | PTY | Real binary, event loop, keys, resize, exit, terminal restore | `@microsoft/tui-test` (pin exact version) |
| 3 | Adversary | Contract under attack | Fresh subagent + Attack suite |
| 4 | VHS smoke | Demo renders, no crash text | `vhs demo.tape` |

Unit tests alone never prove a TUI: they miss the event loop, terminal setup/teardown, resize and exit.

## Go (Bubble Tea v2) notes

Confirmed on this host (Go 1.27.0, windows/amd64):

- Module path `charm.land/bubbletea/v2` resolved directly via `go get charm.land/bubbletea/v2@latest` (installed `v2.0.9`) — no fallback to `github.com/charmbracelet/bubbletea/v2` was needed.
- `View() tea.View`, `tea.NewView(string)`, `v.AltScreen = true`, and `tea.KeyPressMsg` all compiled as written with no signature changes required.
- `go build -o . .` produced `hello-tui.exe` on the first try; no API adaptation was needed for this fixture.

## PTY recipe (tui-test)

```
app/package.json        devDependencies: "@microsoft/tui-test": "<exact version>"
app/tui-test.config.ts  export default defineConfig({ retries: 1, trace: true })
app/tests/*.test.ts     one file per screen or story
```

```ts
import { test, expect } from "@microsoft/tui-test";

const bin = process.platform === "win32" ? "<app>.exe" : "./<app>";
const crash = /panic:|goroutine \d+ \[|Traceback \(most recent call last\)|panicked at/;

test.use({ program: { file: bin }, rows: 24, columns: 80 });

test("UX-1 help overlay toggles", async ({ terminal }) => {
  await expect(terminal.getByText("? help")).toBeVisible();
  terminal.write("?");
  await expect(terminal.getByText("<text only in overlay>")).toBeVisible();
  terminal.keyEscape();
  await expect(terminal.getByText(crash)).not.toBeVisible();
});
```

Name every test with the contract ID or story ID it proves. Run: `npm run e2e` (script `"e2e": "tui-test"`). Save output as evidence.
Test the oracle once: break the behavior on purpose, confirm the test fails, restore.

### Pinned version note (confirmed on this host)

`@microsoft/tui-test@0.1.0-beta.3` — the version named in earlier drafts of this recipe — exists on npm but ships a completely different package: its own `package.json` describes it as "Node bindings for the tui_test terminal engine" and its `dist/` exports only `TuiTest`, `createTerminal`/`withTerminal`, and low-level session/client APIs. It has **no** `test`, `expect`, `defineConfig`, or Playwright-style `terminal` fixture, so none of the recipe above (or the API names below) exist in that version.

`@microsoft/tui-test@0.0.4` — description "An end-to-end terminal testing framework for CLI and TUI experiences" — is the version that actually matches this recipe. Confirmed by reading `node_modules/@microsoft/tui-test/lib/**/*.d.ts` after installing it:

- `test`, `test.use(options)`, `expect`, `defineConfig(config)` are exported from the package root (`lib/test/test.d.ts`, `lib/config/config.d.ts`).
- `test.use` options (`lib/test/option.d.ts`): `shell`, `rows`, `columns`, `env`, `program: { file, args? }` — matches `test.use({ program: { file: bin }, rows: 24, columns: 80 })` exactly.
- `tui-test.config.ts` options (`lib/config/config.d.ts`): `retries`, `trace`, `timeout`, `expect.timeout`, `reporter`, `projects` — matches `defineConfig({ retries: 1, trace: true })` exactly.
- `Terminal` methods used in tests (`lib/terminal/term.d.ts`): `write(data: string)`, `resize(columns: number, rows: number)`, `keyEscape(count?)`, `getByText(text: string | RegExp, options?)` — `getByText` accepts a `RegExp`, so the `crash` regex pattern works directly.
- Matchers (`lib/test/test.d.ts`, `lib/test/matchers/toBeVisible.d.ts`): `expect(locator).toBeVisible()` and `.not.toBeVisible()` both work as written.
- `node-pty` (the native PTY dependency of `0.0.4`) ships Windows x64 prebuilds (`node_modules/node-pty/prebuilds/win32-x64/*.node`), so `npm install` needs no native build toolchain on Windows.

**Pin `0.0.4`, not `0.1.0-beta.3`, until Microsoft ships a version of the beta line that reintroduces the test-runner API.** Before pinning any version for a real project, run `npm view @microsoft/tui-test versions --json` and read `node_modules/@microsoft/tui-test/**/*.d.ts` for the version you actually installed — do not assume a "beta" or "latest" tag carries forward the same API as an earlier release.

## Screen oracle

- A run passes only if the expected text is visible **and** `crash` does not match the screen.
- Exit code 0 is never proof: graceful quits, usage errors and crashes can all exit 0 or non-zero.
- Hostile data fixture: every app that renders external text ships a fixture containing `\x1b]0;pwned\x07`, `\x1b[31m` and `\r`. The sanitizer unit test is the proof for SEC-1 (a title-changing sequence is invisible on screen either way); the PTY run of the fixture must show the surrounding text and no crash.

## Evidence check (Phase 5)

Mechanical, not manual: run after every story and before the sweep. Fails on any `evidence/**/*.txt` with a BOM, a first line not starting `COMMAND: `, or a last non-empty line not matching `EXIT_CODE: <int>`; prints offending paths and exits non-zero.

```
node -e "const fs=require('fs'),path=require('path');const bad=[];function walk(d){for(const e of fs.readdirSync(d,{withFileTypes:true})){const p=path.join(d,e.name);if(e.isDirectory())walk(p);else if(e.name.endsWith('.txt')){const buf=fs.readFileSync(p);const bom=buf.length>=3&&buf[0]===0xEF&&buf[1]===0xBB&&buf[2]===0xBF;const text=buf.toString('utf8').replace(/^\uFEFF/,'');const lines=text.split(/\r?\n/).filter(l=>l.length);const first=lines[0]||'';const last=lines[lines.length-1]||'';const badc=!first.startsWith('COMMAND: ');const bade=!/^EXIT_CODE: \d+$/.test(last);if(bom||badc||bade)bad.push(p+' ['+(bom?'BOM ':'')+(badc?'no-COMMAND ':'')+(bade?'no-EXIT_CODE':'')+']');}}}if(fs.existsSync('evidence'))walk('evidence');if(bad.length){console.log(bad.join('\n'));process.exit(1)}console.log('OK')"
```

## Attack suite (Phase 5)

| Attack | How | Pass when | IDs |
|---|---|---|---|
| Keys everywhere | `?`, `q`, `Esc`, `Ctrl+C`, `/`, arrows, `hjkl` from every main view | Behaves per contract; no crash text | UX-1..5 |
| Tiny + resize | Start 40x10; resize 120x40 → 60x20 → 80x24 mid-render | Compact layout or "too small"; footer at 80x24; no overlap | UX-6 |
| No color | `NO_COLOR=1` | No color SGR in output; statuses readable | UX-7 |
| Bad config | Corrupt config file in OS config dir | One-line error, exit 2 | UX-8 |
| Slow path | Set the app's test-only slow-operation hook (contract UX-9, e.g. `<APP>_TEST_DELAY_MS`); press `?` mid-operation | Overlay appears, progress shown | UX-9 |
| Non-TTY | `<app> --help`, `<app> --version`, `<app> > out.txt` | Plain output, no alt-screen codes in file | UX-10 |
| Destroy | Trigger delete/overwrite, press `Enter` | Nothing destroyed | UX-11 |
| Hostile text | Hostile data fixture + CJK/emoji names | No `pwned`, columns aligned | SEC-1, UX-6 |
| Crash exits | Quit via `Ctrl+C`, SIGTERM (non-Windows), test-only panic hook | Next typed text echoes normally | SEC-2 |
| Secrets + shell | Grep source for shell-string exec; run with secret env var and grep logs/screen | No hits | SEC-3 |
| Audit | Stack audit command (contract SEC-4) | Exit 0 | SEC-4 |
| Tamper | Change one byte of a release archive, run installer against it | Installer exits non-zero | SEC-5 |

## VHS smoke

`templates/demo.tape` writes `demo.gif` and `demo.txt`. Pass when `demo.gif` exists, `demo.txt` contains a string unique to the help overlay, and `crash` does not match `demo.txt`.

## Host OS limits

Only the host OS is proven locally. Record other OSes as `unverified: needs CI` and rely on `templates/release.yml`. On Windows with WSL available, also run the Linux binary under WSL: `wsl -e sh -c "cd /mnt/<path> && ./<app> --version"`.
