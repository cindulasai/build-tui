#!/bin/sh
# Install: curl -fsSL https://raw.githubusercontent.com/{{OWNER}}/{{REPO}}/main/install.sh | sh
set -eu
APP="{{APP}}"
REPO="{{OWNER}}/{{REPO}}"
BASE="${INSTALL_BASE:-https://github.com/$REPO/releases/latest/download}"
BIN_DIR="${INSTALL_DIR:-$HOME/.local/bin}"

os=$(uname -s | tr '[:upper:]' '[:lower:]')
case "$os" in linux|darwin) ;; *) echo "unsupported OS: $os" >&2; exit 1 ;; esac
arch=$(uname -m)
case "$arch" in
  x86_64|amd64) arch=amd64 ;;
  arm64|aarch64) arch=arm64 ;;
  *) echo "unsupported architecture: $arch" >&2; exit 1 ;;
esac

asset="${APP}_${os}_${arch}.tar.gz"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fetch() {
  case "$1" in
    file://*) cp "${1#file://}" "$2" ;;
    *) curl -fsSL "$1" -o "$2" ;;
  esac
}

fetch "$BASE/$asset" "$tmp/$asset"
fetch "$BASE/checksums.txt" "$tmp/checksums.txt"
expected=$(grep " $asset\$" "$tmp/checksums.txt" | cut -d' ' -f1)
[ -n "$expected" ] || { echo "no checksum listed for $asset" >&2; exit 1; }
if command -v sha256sum >/dev/null 2>&1; then
  actual=$(sha256sum "$tmp/$asset" | cut -d' ' -f1)
else
  actual=$(shasum -a 256 "$tmp/$asset" | cut -d' ' -f1)
fi
[ "$expected" = "$actual" ] || { echo "checksum mismatch for $asset, aborting" >&2; exit 1; }

tar -xzf "$tmp/$asset" -C "$tmp"
mkdir -p "$BIN_DIR"
cp "$tmp/$APP" "$BIN_DIR/$APP"
chmod 0755 "$BIN_DIR/$APP"
echo "Installed $APP to $BIN_DIR/$APP"
case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) echo "Add it to your PATH: export PATH=\"$BIN_DIR:\$PATH\"" ;;
esac
