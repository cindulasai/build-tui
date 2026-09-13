# Ship (local only)

## Toolchain install (Phase 2 end, after one user confirm)

| Tool | Windows (winget, user scope) | macOS (brew) | Linux |
|---|---|---|---|
| Go | `winget install --id GoLang.Go -e` | `brew install go` | official tarball from go.dev/dl → `~/.local/go`, add `~/.local/go/bin` to PATH |
| GoReleaser | `winget install --id goreleaser.goreleaser -e` | `brew install goreleaser` | `go install github.com/goreleaser/goreleaser/v2@latest` |
| Rust | `winget install --id Rustlang.Rustup -e` | `brew install rustup && rustup-init -y` | `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \| sh -s -- -y` |
| cargo-dist | `cargo install cargo-dist --locked` | `brew install cargo-dist` | `cargo install cargo-dist --locked` |
| Python + uv | `winget install --id astral-sh.uv -e` | `brew install uv` | `curl -LsSf https://astral.sh/uv/install.sh \| sh` |
| Bun | `winget install --id Oven-sh.Bun -e` | `brew install oven-sh/bun/bun` | `curl -fsSL https://bun.sh/install \| bash` |
| Node (tui-test) | `winget install --id OpenJS.NodeJS.LTS -e` | `brew install node` | distro package `nodejs` ≥ 20 or nvm |
| VHS | `winget install --id charmbracelet.vhs -e` + `tsl0922.ttyd` + `Gyan.FFmpeg` | `brew install vhs` | `go install github.com/charmbracelet/vhs@latest` + distro `ttyd` `ffmpeg` |

If a winget id is not found, run `winget search <name>` and use the exact id. Re-probe in a new shell after installing.

## Release config per stack

**Go (GoReleaser v2)**: `app/.goreleaser.yaml`
```yaml
version: 2
project_name: <app>
builds:
  - env: [CGO_ENABLED=0]
    goos: [linux, darwin, windows]
    goarch: [amd64, arm64]
    ldflags: ["-s -w -X main.version={{ .Version }}"]
archives:
  - name_template: "{{ .ProjectName }}_{{ .Os }}_{{ .Arch }}"
    formats: [tar.gz]
    format_overrides:
      - goos: windows
        formats: [zip]
checksum:
  name_template: checksums.txt
snapshot:
  version_template: "{{ incpatch .Version }}-snapshot"
release:
  disable: true
```
`release.disable: true` is required for `goreleaser check`/`goreleaser release --snapshot --clean` to pass in a repo with no git remote yet (the local-proof phase, before `gh repo create`). Once the repo has a real GitHub remote and is ready to publish, remove that key (or set it `false`) so `release.yml`'s `release` job can actually publish; `goreleaser check` was confirmed on GoReleaser 2.18.1 to reject running with no configured remote otherwise (`scm releases: no remote configured to list refs from`). Package managers only if the user accepted them in category 7: add `homebrew_casks`, `scoops`, `winget` sections, then run `goreleaser check`.

**Rust**: `dist init` (select shell + powershell installers, github CI); it generates checksum-verifying installers and its own release workflow. Use those instead of `templates/install.sh`, `templates/install.ps1` and `templates/release.yml`.

**Python**: PyInstaller `--onefile` per OS in the CI matrix; archive as `<app>_<os>_<arch>` with the same naming; generate `checksums.txt` with `sha256sum`; reuse the templates installers.

**TypeScript (Bun)**: `bun build --compile --target=bun-<linux|darwin|windows>-<x64|arm64> ./src/index.tsx --outfile dist/<app>`; archive with the same naming + `checksums.txt`; reuse the templates installers.

## Fill templates

Copy into `app/` and replace every token:

| Template | Destination | Tokens |
|---|---|---|
| `templates/install.sh` | `app/install.sh` | APP, OWNER, REPO |
| `templates/install.ps1` | `app/install.ps1` | APP, OWNER, REPO |
| `templates/release.yml` | `app/.github/workflows/release.yml` | none (Go); adapt build/test steps for other stacks |
| `templates/demo.tape` | `app/demo.tape` | SHELL (`bash`, `zsh`, `powershell`), RUN (command launching the built binary): the token *values* are `Set Shell "powershell"` / `RUN=.\<app>.exe` on Windows, `Set Shell "bash"` (or `"zsh"`) / `RUN=./<app>` on macOS/Linux. The tape file must be saved **without a UTF-8 BOM**; `Set-Content -Encoding utf8` in Windows PowerShell 5.1 writes a BOM that VHS's parser rejects (`Invalid command: <BOM bytes>`) — use `[IO.File]::WriteAllText(path, content, (New-Object System.Text.UTF8Encoding($false)))` instead. **Known blocker, native Windows only**: on this host `vhs demo.tape` hangs indefinitely with no error message, for *every* shell tried (`Set Shell "cmd"` and `Set Shell "powershell"` both hang identically — this is a hang, not a rejection of either value). Diagnosis: VHS's own terminal server and its headless-Chrome CDP connection both come up correctly (a `chrome.exe` child spawns, `http://127.0.0.1:<port>/json/version` answers, the CDP websocket connects), but VHS never spawns the target shell as a child process at all — `Get-CimInstance Win32_Process -Filter "ParentProcessId=<vhs pid>"` shows only the chrome subtree, no `cmd.exe`/`powershell.exe` — and `vhs.exe`'s CPU time stays ~0 for minutes (a permanent block, not a slow start). A standalone `ttyd -p 7681 cmd` works fine in isolation, so the break is in VHS's own PTY-spawn path, not in ttyd or Chrome. This matches an open, unresolved upstream report, [charmbracelet/vhs#631](https://github.com/charmbracelet/vhs/issues/631) ("Recording doesn't work on windows 11" — freezes with no error even with ttyd+ffmpeg on PATH; no fix or workaround posted), and is a different bug from the older, already-closed Windows/PowerShell parsing issue (#289). Tried working around it by running vhs inside WSL2 (a real Linux kernel, where creack/pty's Unix path applies): installed matching-version `vhs`, `ttyd`, and a static `ffmpeg` under `/tmp` with no root needed, and it got further — vhs's terminal server and CDP client started, and rod auto-downloaded its own headless Chromium (`https://storage.googleapis.com/chromium-browser-snapshots/...`) since no browser was preinstalled in that minimal WSL image — but the downloaded Chromium binary then failed to execute at all (`chrome: not found`, the classic Linux "missing dynamic linker/shared library" error), and fixing that needs `apt-get install` of Chromium's runtime deps (libnss3, libgbm1, libasound2, etc.), which needs root; this sandbox's WSL user has no passwordless `sudo`. So the WSL path is blocked by a different, fixable-with-root cause, not vhs#631. **Workaround**: render `demo.tape` in CI (`ubuntu-latest`/`macos-latest` runners ship a working Chromium/Chrome and full apt access, so both the native-Windows bug and the minimal-WSL missing-libs problem are avoided) or record it once on a real macOS/Linux machine (or a WSL image with `sudo apt-get install -y chromium-browser` or equivalent already run) and commit the resulting `demo.gif`/`demo.txt`; do not block shipping on a native-Windows `vhs` run until upstream fixes #631. `templates/release.yml`'s CI matrix does not invoke `vhs` at all, so this has no effect on CI. |
| `templates/README.md.tmpl` | `app/README.md` | APP, OWNER, REPO, DESCRIPTION, USAGE (3 spec scenarios as short steps), CONFIG (path per OS + example) |

OWNER/REPO: the user's answer in category 7; else `git config user.name` and the slug. After filling, `grep -rE "\{\{(APP|OWNER|REPO|DESCRIPTION|SHELL|RUN|USAGE|CONFIG)\}\}" app/` must return nothing (GoReleaser `{{ .Version }}` and Actions `${{ }}` expressions are expected).

## Local proof (Phase 6)

1. Snapshot build for all targets (`goreleaser release --snapshot --clean`, `dist build`, or the stack's script) → PKG-1 evidence.
2. Host-OS install from local artifacts with a space in the install dir:
   - Windows: `$env:INSTALL_BASE="file://<dist path with forward slashes>"; $env:INSTALL_DIR="<dir with space>"; powershell -NoProfile -ExecutionPolicy Bypass -File app\install.ps1`
   - macOS/Linux: `INSTALL_BASE=file://<abs dist path> INSTALL_DIR="/tmp/<app> bin" sh app/install.sh`
   - Then run the installed binary `--version` plus one PTY smoke test → PKG-2 evidence. Remove any PATH entry the proof added.
3. Tamper test (contract SEC-5).
4. `actionlint` on the workflow → PKG-4 evidence.
5. `vhs demo.tape` → PKG-5 evidence (see verify.md "VHS smoke"). On native Windows this can hit the vhs#631 hang above — fall back to CI or a macOS/Linux machine for the recording and note it as `unverified: needs non-Windows host (vhs#631)` rather than skipping PKG-5 silently.
6. On Windows with WSL available, also prove `install.sh` under WSL: target the distro explicitly (`wsl -d <DistroName> -e sh -c ...`) — `wsl` with no `-d` runs whatever distro is marked default, which may not be a normal Linux userland (e.g. the `docker-desktop` internal distro has no `sed`/`curl` and no `/mnt/c` in the expected shape). Check with `wsl -l -v` first.

## Publish commands (print, never run)

```
cd builds/<slug>/app
gh repo create <owner>/<repo> --public --source . --push
git tag v0.1.0 && git push origin v0.1.0
```
CI then tests on Windows/macOS/Linux and publishes the release; the README one-liners work once the release exists.
