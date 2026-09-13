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
# GORELEASER_LOCAL=1 is set only for the local no-remote proof (see ship.md); CI leaves it unset so releases publish normally.
release:
  disable: '{{ isEnvSet "GORELEASER_LOCAL" }}'
```
This snippet must **never** hard-disable releases (`disable: true`) — that would make `release.yml`'s `release` job "succeed" on every tag push without ever publishing a GitHub Release, silently. `release.disable` is a template string gated on the `GORELEASER_LOCAL` env var, which is unset in CI (so `isEnvSet` is `false` and releases are enabled there) and set to `1` only for the local Phase 6 no-remote proof (`goreleaser check` / `goreleaser release --snapshot --clean` — see "Local proof" step 1), where GoReleaser would otherwise refuse to run at all in a repo with no git remote yet (confirmed on GoReleaser 2.18.1: without the switch set, `check` fails with `scm releases: no remote configured to list refs from` — this is expected and is not a config bug; it disappears once `gh repo create ... --push` gives the repo a remote). Package managers only if the user accepted them in category 7: add `homebrew_casks`, `scoops`, `winget` sections, then run `goreleaser check`.

**Rust**: run `dist init` with `app/` as the working directory (select shell + powershell installers, github CI) so its generated `.github/workflows/release.yml` lands at `app/.github/workflows/release.yml`, not at the build repo root. cargo-dist 0.32.0's generated `install.ps1` does **not** verify checksums (no hash check before install) — replace it with `templates/install.ps1` (adapt tokens to dist's archive names + sha256 source) or patch it to verify, then re-run the SEC-5 tamper test before shipping. Use dist's own `install.sh`/release workflow otherwise instead of `templates/install.sh` and `templates/release.yml`.

**Python**: PyInstaller `--onefile` per OS in the CI matrix; archive as `<app>_<os>_<arch>` with the same naming; generate `checksums.txt` with `sha256sum`; reuse the templates installers.

**TypeScript (Bun)**: `bun build --compile --target=bun-<linux|darwin|windows>-<x64|arm64> ./src/index.tsx --outfile dist/<app>`; archive with the same naming + `checksums.txt`; reuse the templates installers.

## Fill templates

Copy into `app/` and replace every token:

| Template | Destination | Tokens |
|---|---|---|
| `templates/install.sh` | `app/install.sh` | APP, OWNER, REPO |
| `templates/install.ps1` | `app/install.ps1` | APP, OWNER, REPO |
| `templates/release.yml` | `app/.github/workflows/release.yml` | none (Go); adapt build/test steps for other stacks. Includes a `demo` job (`ubuntu-latest`) that builds the binary and renders `demo.tape` via `charmbracelet/vhs-action@v2`, uploads `demo.gif`/`demo.txt` as an artifact, and fails the job if `demo.txt` contains a panic/crash signature — this is how PKG-5 gets proven for real, since native Windows can't run `vhs` (see the `demo.tape` row below). |
| `templates/demo.tape` | `app/demo.tape` | SHELL, RUN — fill as `SHELL` = `bash` and `RUN` = `./<app>` **on every host, including an app built on Windows**: the committed `app/demo.tape` is only ever rendered on a POSIX runner (the CI `demo` job on `ubuntu-latest`, or a real macOS/Linux machine), never on native Windows, because native-Windows VHS hangs (vhs#631, diagnosed below) — never fill `demo.tape` with `powershell`/`cmd`/`.exe` values. The tape file must be saved **without a UTF-8 BOM**; `Set-Content -Encoding utf8` in Windows PowerShell 5.1 writes a BOM that VHS's parser rejects (`Invalid command: <BOM bytes>`) — use `[IO.File]::WriteAllText(path, content, (New-Object System.Text.UTF8Encoding($false)))` instead. **Known blocker, native Windows only**: on this host `vhs demo.tape` hangs indefinitely with no error message, for *every* shell tried (`Set Shell "cmd"` and `Set Shell "powershell"` both hang identically — this is a hang, not a rejection of either value). Diagnosis: VHS's own terminal server and its headless-Chrome CDP connection both come up correctly (a `chrome.exe` child spawns, `http://127.0.0.1:<port>/json/version` answers, the CDP websocket connects), but VHS never spawns the target shell as a child process at all — `Get-CimInstance Win32_Process -Filter "ParentProcessId=<vhs pid>"` shows only the chrome subtree, no `cmd.exe`/`powershell.exe` — and `vhs.exe`'s CPU time stays ~0 for minutes (a permanent block, not a slow start). A standalone `ttyd -p 7681 cmd` works fine in isolation, so the break is in VHS's own PTY-spawn path, not in ttyd or Chrome. This matches an open, unresolved upstream report, [charmbracelet/vhs#631](https://github.com/charmbracelet/vhs/issues/631) ("Recording doesn't work on windows 11" — freezes with no error even with ttyd+ffmpeg on PATH; no fix or workaround posted), and is a different bug from the older, already-closed Windows/PowerShell parsing issue (#289). Tried working around it by running vhs inside WSL2 (a real Linux kernel, where creack/pty's Unix path applies): installed matching-version `vhs`, `ttyd`, and a static `ffmpeg` under `/tmp` with no root needed, and it got further — vhs's terminal server and CDP client started, and rod auto-downloaded its own headless Chromium (`https://storage.googleapis.com/chromium-browser-snapshots/...`) since no browser was preinstalled in that minimal WSL image — but the downloaded Chromium binary then failed to execute at all (`chrome: not found`, the classic Linux "missing dynamic linker/shared library" error), and fixing that needs `apt-get install` of Chromium's runtime deps (libnss3, libgbm1, libasound2, etc.), which needs root; this sandbox's WSL user has no passwordless `sudo`. So the WSL path is blocked by a different, fixable-with-root cause, not vhs#631. **Workaround**: `templates/release.yml` now includes a `demo` job that renders `demo.tape` on `ubuntu-latest` via `charmbracelet/vhs-action@v2` and uploads `demo.gif`/`demo.txt` as a build artifact — Linux CI runners have a working Chromium/Chrome and full apt access, so both the native-Windows bug and the minimal-WSL missing-libs problem are avoided there. Use that job's output for PKG-5, or record `demo.tape` once on a real macOS/Linux machine (or a WSL image with `sudo apt-get install -y chromium-browser` or equivalent already run) and commit the resulting `demo.gif`/`demo.txt`; do not block shipping on a native-Windows `vhs` run until upstream fixes #631. |
| `templates/README.md.tmpl` | `app/README.md` | APP, OWNER, REPO, DESCRIPTION, USAGE (3 spec scenarios as short steps), CONFIG (path per OS + example). Install/uninstall paths must match the installer actually shipped: template defaults (`~/.local/bin`, `%LOCALAPPDATA%\Programs\<app>`) are correct only when `templates/install.sh`/`install.ps1` ship; a generated installer (e.g. cargo-dist's `CARGO_HOME`) means read its real install dir instead |

OWNER/REPO: the user's answer in category 7; else `git config user.name` and the slug. After filling, `grep -rE "\{\{(APP|OWNER|REPO|DESCRIPTION|SHELL|RUN|USAGE|CONFIG)\}\}" app/` must return nothing (GoReleaser `{{ .Version }}` and Actions `${{ }}` expressions are expected).

## Local proof (Phase 6)

1. Snapshot build for all targets (`goreleaser release --snapshot --clean`, `dist build`, or the stack's script) → PKG-1 evidence.
2. Host-OS install from local artifacts with a space in the install dir:
   - Windows: `$env:INSTALL_BASE="file://<dist path with forward slashes>"; $env:INSTALL_DIR="<dir with space>"; powershell -NoProfile -ExecutionPolicy Bypass -File app\install.ps1`
   - macOS/Linux: `INSTALL_BASE=file://<abs dist path> INSTALL_DIR="/tmp/<app> bin" sh app/install.sh`
   - Then run the installed binary `--version` plus one PTY smoke test → PKG-2 evidence. Remove any PATH entry the proof added.
3. Tamper test (contract SEC-5).
4. `actionlint` on the workflow → PKG-4 evidence.
5. `vhs demo.tape` → PKG-5 evidence (see verify.md "VHS smoke"). On native Windows this can hit the vhs#631 hang above — fall back to the `demo` job in `templates/release.yml` (runs on `ubuntu-latest`, uploads `demo.gif`/`demo.txt` as a build artifact) or a macOS/Linux machine for the recording, and note it as `unverified: host vhs defect (charmbracelet/vhs#631)` rather than skipping PKG-5 silently.
6. On Windows with WSL available, also prove `install.sh` under WSL: target the distro explicitly (`wsl -d <DistroName> -e sh -c ...`) — `wsl` with no `-d` runs whatever distro is marked default, which may not be a normal Linux userland (e.g. the `docker-desktop` internal distro has no `sed`/`curl` and no `/mnt/c` in the expected shape). Check with `wsl -l -v` first.

## Publish commands (print, never run)

The published repo is `app/` alone — its own git root, containing `.github/workflows/release.yml`; interview/spec/ledger/evidence stay in the private build repo. Publish from a clean copy of `app/` made outside the build repo, so `git init`/`--source .`/`--push` never run inside the tracked `builds/<slug>/` tree or touch its history. The copy has no `.gitignore` (the build repo's lives at `builds/<slug>/`, not `app/`) — delete `dist/`, `node_modules/`, `target/` (whichever exist for the stack) from the copy before `git add -A`.

Before tagging, confirm the copy's `.goreleaser.yaml` will not silently no-op the release: macOS/Linux `grep -n "disable" .goreleaser.yaml` (run inside `<repo>-release`); Windows PowerShell `Select-String -Path .goreleaser.yaml -Pattern 'disable'`. Either must show no match, or a match whose value is the `GORELEASER_LOCAL`-gated template (`disable: '{{ isEnvSet "GORELEASER_LOCAL" }}'`) — never a bare `disable: true`, which would make CI's `release` job exit 0 without publishing anything.

macOS/Linux:
```
cp -R builds/<slug>/app ../<repo>-release && cd ../<repo>-release
rm -rf dist node_modules target
git init -b main && git add -A && git commit -m "<app> v0.1.0"
gh repo create <owner>/<repo> --public --source . --push
git tag v0.1.0 && git push origin v0.1.0
```

Windows (PowerShell):
```
Copy-Item -Recurse builds\<slug>\app ..\<repo>-release; Set-Location ..\<repo>-release
Remove-Item -Recurse -Force dist, node_modules, target -ErrorAction SilentlyContinue
git init -b main; git add -A; git commit -m "<app> v0.1.0"
gh repo create <owner>/<repo> --public --source . --push
git tag v0.1.0; git push origin v0.1.0
```
CI then tests on Windows/macOS/Linux and publishes the release; the README one-liners work once the release exists.
