#!/bin/sh
# Install: curl -fsSL https://raw.githubusercontent.com/{{OWNER}}/{{REPO}}/main/install.sh | sh
set -eu

APP="{{APP}}"
REPO="{{OWNER}}/{{REPO}}"
# Release naming: the only lines to change for a non-GoReleaser tool. $1 = linux|darwin, $2 = amd64|arm64.
asset_name() { echo "${APP}_$1_$2.tar.gz"; }
sums_name() { echo "checksums.txt"; }

fetch() {
  case "$1" in
    file://*) cp "${1#file://}" "$2" ;;
    *) curl --proto '=https' --tlsv1.2 -fsSL "$1" -o "$2" ;;
  esac
}

main() {
  prefix=$(printf '%s' "$APP" | tr 'a-z-' 'A-Z_')
  base=$(printenv "${prefix}_INSTALL_BASE" || true)
  base=${base:-https://github.com/$REPO/releases/latest/download}
  bin_dir=$(printenv "${prefix}_INSTALL_DIR" || true)
  bin_dir=${bin_dir:-$HOME/.local/bin}

  os=$(uname -s | tr '[:upper:]' '[:lower:]')
  case "$os" in linux|darwin) ;; *) echo "unsupported OS: $os" >&2; exit 1 ;; esac
  # keep in sync with release targets
  arch=$(uname -m)
  case "$arch" in
    x86_64|amd64) arch=amd64 ;;
    arm64|aarch64) arch=arm64 ;;
    *) echo "unsupported architecture: $arch" >&2; exit 1 ;;
  esac

  asset=$(asset_name "$os" "$arch")
  sums=$(sums_name "$asset")
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT

  fetch "$base/$asset" "$tmp/$asset"
  fetch "$base/$sums" "$tmp/sums"
  expected=$(awk -v a="$asset" '{ f = $2; sub(/^\*/, "", f); if (f == a) print $1 }' "$tmp/sums")
  [ -n "$expected" ] || { echo "no checksum listed for $asset" >&2; exit 1; }
  if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$tmp/$asset" | cut -d' ' -f1)
  else
    actual=$(shasum -a 256 "$tmp/$asset" | cut -d' ' -f1)
  fi
  [ "$expected" = "$actual" ] || { echo "checksum mismatch for $asset, aborting" >&2; exit 1; }

  mkdir "$tmp/x"
  tar -xf "$tmp/$asset" -C "$tmp/x"
  bin=$(find "$tmp/x" -type f -name "$APP" | head -n 1)
  [ -n "$bin" ] || { echo "$APP not found in $asset" >&2; exit 1; }
  mkdir -p "$bin_dir"
  cp "$bin" "$bin_dir/$APP"
  chmod 0755 "$bin_dir/$APP"
  echo "Installed $APP to $bin_dir/$APP"
  case ":$PATH:" in
    *":$bin_dir:"*) ;;
    *) echo "Add it to your PATH: export PATH=\"$bin_dir:\$PATH\"" ;;
  esac
}

main "$@"
