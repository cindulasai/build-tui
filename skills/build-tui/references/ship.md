# Ship (local only)

## Toolchain install (Phase 2 end, after one user confirm)

| Tool | Windows (winget) | macOS (brew) | Linux |
|---|---|---|---|
| Go | `winget install --id GoLang.Go -e` (needs admin; user scope: unzip the go.dev/dl `.zip` to `%LOCALAPPDATA%\Programs\go`, add its `bin` to user PATH) | `brew install go` | official tarball from go.dev/dl → `~/.local/go`, add `~/.local/go/bin` to PATH |
| GoReleaser | `winget install --id goreleaser.goreleaser -e` | `brew install goreleaser` | `go install github.com/goreleaser/goreleaser/v2@latest` |
| Rust | `winget install --id Rustlang.Rustup -e` | `brew install rustup && rustup-init -y` | `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \| sh -s -- -y` |
| cargo-dist | `cargo install cargo-dist --locked` | `brew install cargo-dist` | `cargo install cargo-dist --locked` |
| Python + uv | `winget install --id astral-sh.uv -e` | `brew install uv` | `curl -LsSf https://astral.sh/uv/install.sh \| sh` |
| Bun | `winget install --id Oven-sh.Bun -e` | `brew install oven-sh/bun/bun` | `curl -fsSL https://bun.sh/install \| bash` |
| Node (tui-test) | `winget install --id OpenJS.NodeJS.LTS -e` (needs admin; user scope: `winget install --id Schniz.fnm -e`, then `fnm install --lts`) | `brew install node` | distro package `nodejs` ≥ 20 or nvm |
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
Never `disable: true`: CI's `release` job would pass without publishing. GoReleaser refuses to run in a repo with no remote (`scm releases: no remote configured`), so only the local proof sets `GORELEASER_LOCAL=1`. Package managers only if accepted in category 7: add `homebrew_casks`, `scoops`, `winget` sections, run `goreleaser check`; publishing to them needs a PAT secret, not `GITHUB_TOKEN`.

| Stack | Release tool | Archive name | Checksum source | Installer |
|---|---|---|---|---|
| Go | GoReleaser via templates/release.yml | `<app>_<os>_<arch>.tar.gz` / `.zip` | `checksums.txt` | templates as is |
| Rust | cargo-dist: set `repository` in `app/Cargo.toml`, then in `app/` run `dist init --yes --hosting github --ci github --installer shell --installer powershell`; never edit its `release.yml` (dist regenerates and checks it) | `<app>-<target triple>.tar.xz` / `.zip`, e.g. `x86_64-pc-windows-msvc` | `<archive>.sha256` | templates with the naming lines set (dist 0.32.0's `install.ps1` skips checksum verification) |
| Python | `release.yml` matrix: PyInstaller `--onefile` per OS → archive; final job `sha256sum * > checksums.txt` and `gh release create "$GITHUB_REF_NAME" *` | as Go | `checksums.txt` | templates as is |
| TypeScript (Bun) | as Python, building with `bun build --compile --target=bun-<linux\|darwin\|windows>-<x64\|arm64> ./src/index.tsx --outfile <app>` | as Go | `checksums.txt` | templates as is |

Every OS/arch `install.sh`/`install.ps1` accept must be in this row's target list (GoReleaser goos/goarch, dist targets, CI matrix); drop any other arch from the installer so it errors "unsupported architecture" before any download instead of a 404, and Local proof step 2 confirms this match.

Every non-Go stack also writes `app/.github/workflows/ci.yml`: templates/release.yml's `test` and `demo` jobs with the stack's build and test steps (PKG-4, PKG-5).

## Fill templates

Copy into `app/` and replace every token:

| Template | Destination | Tokens |
|---|---|---|
| `templates/install.sh` | `app/install.sh` | APP, OWNER, REPO; the naming lines per the stack table |
| `templates/install.ps1` | `app/install.ps1` | APP, OWNER, REPO; the naming lines per the stack table |
| `templates/release.yml` | Go: `app/.github/workflows/release.yml`; other stacks: `app/.github/workflows/ci.yml` (see above) | none for Go. Its `demo` job renders `demo.tape` on `ubuntu-latest`, uploads `demo.gif`/`demo.txt`, and fails on crash text (PKG-5) |
| `templates/demo.tape` | `app/demo.tape` | SHELL = `bash`, RUN = `./<app>` on every host: the tape renders only on POSIX (the CI `demo` job), since native-Windows VHS hangs ([charmbracelet/vhs#631](https://github.com/charmbracelet/vhs/issues/631)). Save without a BOM |
| `templates/README.md.tmpl` | `app/README.md` | APP, OWNER, REPO, DESCRIPTION, USAGE (3 spec scenarios as short steps), CONFIG (path per OS + example). Uninstall paths must match the installer actually shipped |

OWNER/REPO: the user's answer in category 7; else `gh api user -q .login` and the slug. After filling, `grep -rE "\{\{(APP|OWNER|REPO|DESCRIPTION|SHELL|RUN|USAGE|CONFIG)\}\}" <build>/app/` must return nothing (GoReleaser `{{ .Version }}` and Actions `${{ }}` expressions are expected).

The installers read two overrides, used by the local proof: `<APP>_INSTALL_BASE` (artifact base URL, `file://` allowed) and `<APP>_INSTALL_DIR`, where `<APP>` is the app name upper-cased with `-` → `_` (e.g. `HELLO_TUI_INSTALL_DIR`).

## Local proof (Phase 6)

`<build>` is the absolute `builds/<slug>` path; `<dist>` the absolute artifact dir.

1. Re-run the stack's SEC-4 dependency audit (contract.md's command: `govulncheck ./...`, `cargo audit`, `pip-audit`, or `bun audit`) immediately before shipping — any finding reopens the Security story (upgrade/patch, re-prove). Then snapshot build → PKG-1 evidence. Go: `GORELEASER_LOCAL=1 goreleaser release --snapshot --clean` (PowerShell: `$env:GORELEASER_LOCAL='1'; goreleaser release --snapshot --clean`). Rust: `dist build` (targets the host cannot cross-compile, e.g. macOS from Windows, are `unverified: needs CI`). Others: the stack's script.
2. Host-OS install from local artifacts into a dir with a space. First confirm `install.sh`/`install.ps1`'s arch cases match the target list exactly (no extra, none missing):
   - Windows: `$env:<APP>_INSTALL_BASE='file://<dist, forward slashes>'; $env:<APP>_INSTALL_DIR='<dir with space>'`, then both `powershell -NoProfile -ExecutionPolicy Bypass -File <build>\app\install.ps1` and `Get-Content -Raw <build>\app\install.ps1 | iex` (the real `irm | iex` path)
   - macOS/Linux: `<APP>_INSTALL_BASE=file://<dist> <APP>_INSTALL_DIR="/tmp/<app> bin" sh <build>/app/install.sh`
   - Then run the installed binary `--version` plus one PTY smoke test → PKG-2 evidence. Remove the PATH entry the proof added.
3. Tamper test (contract SEC-5).
4. `actionlint` on every workflow → PKG-4 evidence.
5. `vhs demo.tape` → PKG-5 evidence (verify.md "VHS smoke"). Native Windows: `unverified: host vhs defect (charmbracelet/vhs#631)`; the CI `demo` job renders it.
6. On Windows with WSL, also prove `install.sh` there: `wsl -l -v`, then `wsl -d <distro> -e sh -c ...` (the default distro may be `docker-desktop`, which has no normal userland).

## Publish commands (print, never run)

The published repo is `app/` alone. Export only its tracked files (Phase 4's `app/.gitignore` keeps binaries, `dist/`, `.env*` and test traces out), review the list, then publish. `<build>` and `<release>` are absolute paths, `<release>` outside `<build>`; `<visibility>` is `--public` or `--private` from category 7.

macOS/Linux:
```
git -C "<build>" add app && git -C "<build>" commit -m "ship: fill install/CI/demo templates"
mkdir -p "<release>" && git -C "<build>" archive HEAD:app | tar -x -C "<release>"
ls "<release>/install.sh" "<release>/install.ps1" "<release>/README.md" "<release>/demo.tape" "<release>"/.github/workflows/*.yml
cd "<release>" && git init -b main && git add -A && git status --short
git commit -m "<app> v0.1.0"
gh repo create <owner>/<repo> <visibility> --source . --push
git tag v0.1.0 && git push origin v0.1.0
```

Windows (PowerShell):
```
git -C "<build>" add app; git -C "<build>" commit -m "ship: fill install/CI/demo templates"
New-Item -ItemType Directory "<release>" | Out-Null
git -C "<build>" archive -o "<release>.tar" HEAD:app; tar -xf "<release>.tar" -C "<release>"; Remove-Item "<release>.tar"
Test-Path "<release>\install.sh","<release>\install.ps1","<release>\README.md","<release>\demo.tape","<release>\.github\workflows\*.yml"
Set-Location "<release>"; git init -b main; git add -A; git status --short
git commit -m "<app> v0.1.0"
gh repo create <owner>/<repo> <visibility> --source . --push
git tag v0.1.0; git push origin v0.1.0
```

Commit only if `git status --short` lists no binaries, archives, `.env*` or traces. CI then tests on Windows/macOS/Linux and publishes the release; the README one-liners work once it exists. After the first CI run, download the `demo` artifact, commit `demo.gif` (the README shows it) and push.
