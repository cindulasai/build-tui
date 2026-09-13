# Verification

## Layers

| # | Layer | Proves | Tool |
|---|---|---|---|
| 1 | Unit + golden | Logic, `Update` transitions, rendered frames | Go: `go test` + `teatest` · Rust: `TestBackend` + `insta` · Python: Pilot + `pytest-textual-snapshot` |
| 2 | PTY | Real binary, event loop, keys, resize, exit, terminal restore | `@microsoft/tui-test` (pin exact version) |
| 3 | Adversary | Contract under attack | Fresh subagent + Attack suite |
| 4 | VHS smoke | Demo renders, no crash text | `vhs demo.tape` |

Unit tests alone never prove a TUI: they miss the event loop, terminal setup/teardown, resize and exit.

Go: `charm.land/bubbletea/v2`; `View() tea.View` via `tea.NewView(s)`, `v.AltScreen = true`; keys arrive as `tea.KeyPressMsg`.

## PTY recipe (tui-test)

```
app/package.json        devDependencies: "@microsoft/tui-test": "0.0.4"
app/tui-test.config.ts  export default defineConfig({ retries: 1, trace: true })
app/tests/*.test.ts     one file per screen or story
```

```ts
import { test, expect } from "@microsoft/tui-test";

const bin = process.platform === "win32" ? "<app>.exe" : "./<app>";
const crash = /panic:|goroutine \d+ \[|Traceback \(most recent call last\)|panicked at/g;

test.use({ program: { file: bin }, rows: 24, columns: 80 });

test("UX-1 help overlay toggles", async ({ terminal }) => {
  await expect(terminal.getByText("? help")).toBeVisible();
  terminal.write("?");
  await expect(terminal.getByText("<text only in overlay>")).toBeVisible();
  terminal.keyEscape();
  await expect(terminal.getByText("<text only on main view>")).toBeVisible();
  await expect(terminal.getByText(crash)).not.toBeVisible();
});
```

Name every test with the contract ID or story ID it proves. Run: `npm run e2e` (script `"e2e": "tui-test"`). Save output as evidence.
Test the oracle once: break the behavior on purpose, confirm the test fails, restore.
Pin 0.0.4 (0.1.0-beta.x is a different package without test/expect); check the `.d.ts` before bumping. Every `getByText` regex needs the `g` flag: without it 0.0.4 throws inside the matcher and `.not.toBeVisible()` always passes.

### Shell mode (SEC-2 restore, UX-10 piped stdin)

A test file without `program` starts a real shell (cmd on Windows, bash elsewhere). Match output with a regex the typed command line cannot satisfy.

```ts
const win = process.platform === "win32";
const bin = win ? ".\\<app>.exe" : "./<app>";
const code = win ? "%ERRORLEVEL%" : "$?";

test.use({ rows: 24, columns: 80 });

// Add the panic path: set the hook's env var in test.use({ env }).
for (const [path, key] of [["q", "q"], ["Ctrl+C", "\x03"]]) {
  test(`SEC-2 terminal restored after ${path}`, async ({ terminal }) => {
    terminal.submit(bin);
    await expect(terminal.getByText("<main view text>")).toBeVisible();
    terminal.write(key);
    await expect(terminal.getByText(bin)).toBeVisible(); // alt screen left
    terminal.submit(`echo restored-${code}`);
    await expect(terminal.getByText(/restored-\d+/g)).toBeVisible();
  });
}

test("UX-10 piped stdin exits within 5 s", async ({ terminal }) => {
  terminal.submit(`echo x | ${bin}${win ? " & " : "; "}echo piped-${code}`);
  await expect(terminal.getByText(/piped-\d+/g)).toBeVisible({ timeout: 5000 });
});
```

0.0.4 exposes no cursor-visibility API; cover cursor restore in the unit/golden layer.

## Screen oracle

- A run passes only if the expected text is visible **and** `crash` does not match the screen.
- Exit code 0 is never proof: graceful quits, usage errors and crashes can all exit 0 or non-zero.
- Hostile data fixture: every app that renders external text ships a fixture containing `\x1b]0;pwned\x07`, `\x1b[31m`, `\r` and `\x1b[2J\x1b[1;1HOWNED`. SEC-1 proof is the sanitizer unit test plus a PTY render asserting the header row (`terminal.getViewableBuffer()[0].join("")`) is intact and has no `OWNED`.

## Evidence check

Mechanical, not manual (SKILL.md says when). Fails on any file under `evidence/` that is not `.txt`, has a BOM, a first line not starting `COMMAND: `, or a last non-empty line not matching `EXIT_CODE: <int>`; prints offending paths and exits non-zero.

```
node -e "const fs=require('fs'),path=require('path');const bad=[];function walk(d){for(const e of fs.readdirSync(d,{withFileTypes:true})){const p=path.join(d,e.name);if(e.isDirectory())walk(p);else if(!e.name.endsWith('.txt'))bad.push(p+' [not .txt]');else{const buf=fs.readFileSync(p);const bom=buf.length>=3&&buf[0]===0xEF&&buf[1]===0xBB&&buf[2]===0xBF;const text=buf.toString('utf8').replace(/^\uFEFF/,'');const lines=text.split(/\r?\n/).filter(l=>l.length);const first=lines[0]||'';const last=lines[lines.length-1]||'';const badc=!first.startsWith('COMMAND: ');const bade=!/^EXIT_CODE: \d+$/.test(last);if(bom||badc||bade)bad.push(p+' ['+(bom?'BOM ':'')+(badc?'no-COMMAND ':'')+(bade?'no-EXIT_CODE':'')+']');}}}if(fs.existsSync('evidence'))walk('evidence');if(bad.length){console.log(bad.join('\n'));process.exit(1)}console.log('OK')"
```

## Attack suite (Phase 5)

| Attack | How | Pass when | IDs |
|---|---|---|---|
| Keys everywhere | `?`, `q`, `Esc`, `Ctrl+C`, `/`, arrows, `hjkl` from every main view | Behaves per contract; no crash text | UX-1..5 |
| Tiny + resize | Start 40x10; resize 120x40 → 60x20 → 80x24 mid-render | Compact layout or "too small"; footer at 80x24; no overlap | UX-6 |
| No color | `NO_COLOR=1` | No color SGR in output; statuses readable | UX-7 |
| Bad config | Corrupt config file in OS config dir | One-line error, exit 2 | UX-8 |
| Slow path | Set the app's test-only slow-operation hook (contract UX-9, e.g. `<APP>_TEST_DELAY_MS`; a no-op unless set); press `?` mid-operation | Overlay appears, progress shown | UX-9 |
| Non-TTY | `<app> --help`, `<app> --version`, `<app> > out.txt` (Windows: `cmd /c "<app> > out.txt"`), `echo x \| <app>` in shell mode | Plain output, no alt-screen codes in file; piped run exits within 5 s | UX-10 |
| Destroy | Trigger delete/overwrite, press `Enter` | Nothing destroyed | UX-11 |
| Hostile text | Hostile data fixture + CJK/emoji names | Header row intact, `OWNED` not on row 1, columns aligned | SEC-1, UX-6 |
| Crash exits | Shell mode: quit via `q`, `Ctrl+C` (also during the UX-9 slow hook), SIGTERM (non-Windows), test-only panic hook | Launch command line and `echo` output visible afterwards | SEC-2 |
| Secrets + shell | Grep source for shell-string exec; run with secret env var and grep logs/screen | No hits | SEC-3 |
| Audit | Stack audit command (contract SEC-4) | Exit 0 | SEC-4 |
| Tamper | Change one byte of a release archive, run installer against it | Installer exits non-zero | SEC-5 |

## VHS smoke

`templates/demo.tape` writes `demo.gif` and `demo.txt`. Pass when `demo.gif` exists, `demo.txt` contains a string unique to the help overlay, and `crash` does not match `demo.txt`.

## Host OS limits

Only the host OS is proven locally. Record other OSes as `unverified: needs CI` and rely on the CI workflow. On Windows with WSL available, also run the Linux binary under WSL: `wsl -d <distro> -e sh -c "cd /mnt/<path> && ./<app> --version"`.
