#!/usr/bin/env bash
set -euo pipefail

REPO="${DONOTSLEEP_REPO:-everettjf/donotsleep}"
BASE_URL="${DONOTSLEEP_BASE_URL:-https://github.com/$REPO/releases/latest/download}"
INSTALL_DIR="${DONOTSLEEP_INSTALL_DIR:-$HOME/.local/bin}"

os="$(uname -s)"
arch="$(uname -m)"

case "$os" in
  Darwin) platform="macos" ;;
  Linux) platform="linux" ;;
  MINGW*|MSYS*|CYGWIN*|Windows_NT) platform="windows" ;;
  *) echo "Unsupported OS: $os"; exit 1 ;;
esac

case "$arch" in
  x86_64|amd64) arch="x86_64" ;;
  arm64|aarch64) arch="arm64" ;;
  *) echo "Unsupported arch: $arch"; exit 1 ;;
esac

mkdir -p "$INSTALL_DIR"

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

if [[ "$platform" == "windows" ]]; then
  archive="donotsleep-${platform}-${arch}.zip"
  url="$BASE_URL/$archive"
  echo "Downloading $url"
  curl -fsSL "$url" -o "$tmpdir/$archive"
  unzip -q "$tmpdir/$archive" -d "$tmpdir"
  install "$tmpdir/donotsleep.exe" "$INSTALL_DIR/donotsleep.exe"
  echo "Installed to $INSTALL_DIR/donotsleep.exe"
else
  archive="donotsleep-${platform}-${arch}.tar.gz"
  url="$BASE_URL/$archive"
  echo "Downloading $url"
  curl -fsSL "$url" -o "$tmpdir/$archive"
  tar -xzf "$tmpdir/$archive" -C "$tmpdir"
  install "$tmpdir/donotsleep" "$INSTALL_DIR/donotsleep"
  echo "Installed to $INSTALL_DIR/donotsleep"
fi

echo "Make sure $INSTALL_DIR is in your PATH."
