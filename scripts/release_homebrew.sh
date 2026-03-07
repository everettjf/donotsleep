#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

REPO="${DONOTSLEEP_REPO:-everettjf/donotsleep}"
TAP_REPO="${HOMEBREW_TAP_REPO:-everettjf/homebrew-tap}"
FORMULA_PATH="${HOMEBREW_FORMULA_PATH:-Formula/donotsleep.rb}"
TAP_DIR_DEFAULT="$ROOT_DIR/tmp/homebrew-tap"
TAP_DIR="${TAP_DIR:-$TAP_DIR_DEFAULT}"
MAX_WAIT_SECONDS="${RELEASE_WAIT_SECONDS:-900}"
SLEEP_SECONDS="${RELEASE_POLL_INTERVAL_SECONDS:-10}"
DRY_RUN="${HOMEBREW_DRY_RUN:-0}"

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

require_cmd gh
require_cmd git
require_cmd shasum

if ! gh auth status >/dev/null 2>&1; then
  echo "GitHub CLI not authenticated. Run: gh auth login" >&2
  exit 1
fi

VERSION="$(sed -n 's/^version = "\([^"]*\)"/\1/p' Cargo.toml | head -n 1)"
if [[ -z "$VERSION" ]]; then
  echo "Failed to read version from Cargo.toml" >&2
  exit 1
fi

TAG="${1:-v$VERSION}"
if [[ "$TAG" != v* ]]; then
  echo "Tag must start with v, got: $TAG" >&2
  exit 1
fi

VERSION_FROM_TAG="${TAG#v}"

assets=(
  "donotsleep-macos-arm64.tar.gz"
  "donotsleep-macos-x86_64.tar.gz"
  "donotsleep-linux-x86_64.tar.gz"
  "donotsleep-linux-arm64.tar.gz"
)

release_url="https://github.com/$REPO/releases/download/$TAG"

echo "Preparing Homebrew release:"
echo "  source repo : $REPO"
echo "  release tag : $TAG"
echo "  tap repo    : $TAP_REPO"
echo "  formula path: $FORMULA_PATH"
echo "  dry run     : $DRY_RUN"

echo "Waiting for release assets on $REPO $TAG ..."
start_ts="$(date +%s)"
while true; do
  names="$(gh release view "$TAG" --repo "$REPO" --json assets --jq '.assets[].name' 2>/dev/null || true)"

  ready=1
  for asset in "${assets[@]}"; do
    if ! grep -Fxq "$asset" <<<"$names"; then
      ready=0
      break
    fi
  done

  if [[ "$ready" -eq 1 ]]; then
    echo "All release assets are available."
    break
  fi

  now_ts="$(date +%s)"
  elapsed="$((now_ts - start_ts))"
  if (( elapsed >= MAX_WAIT_SECONDS )); then
    echo "Timed out waiting for release assets after ${MAX_WAIT_SECONDS}s" >&2
    if [[ -n "$names" ]]; then
      echo "Currently visible release assets:" >&2
      while IFS= read -r name; do
        [[ -n "$name" ]] && echo "  - $name" >&2
      done <<<"$names"
    else
      echo "No release assets were visible yet." >&2
    fi
    exit 1
  fi

  sleep "$SLEEP_SECONDS"
done

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

for asset in "${assets[@]}"; do
  gh release download "$TAG" --repo "$REPO" --dir "$tmpdir" --pattern "$asset" --clobber
  if [[ ! -f "$tmpdir/$asset" ]]; then
    echo "Downloaded asset not found: $asset" >&2
    exit 1
  fi
done

sha_macos_arm64="$(shasum -a 256 "$tmpdir/donotsleep-macos-arm64.tar.gz" | awk '{print $1}')"
sha_macos_x86_64="$(shasum -a 256 "$tmpdir/donotsleep-macos-x86_64.tar.gz" | awk '{print $1}')"
sha_linux_x86_64="$(shasum -a 256 "$tmpdir/donotsleep-linux-x86_64.tar.gz" | awk '{print $1}')"
sha_linux_arm64="$(shasum -a 256 "$tmpdir/donotsleep-linux-arm64.tar.gz" | awk '{print $1}')"

rm -rf "$TAP_DIR"
mkdir -p "$(dirname "$TAP_DIR")"
gh repo clone "$TAP_REPO" "$TAP_DIR"

mkdir -p "$TAP_DIR/$(dirname "$FORMULA_PATH")"
cat > "$TAP_DIR/$FORMULA_PATH" <<FORMULA
class Donotsleep < Formula
  desc "Cross-platform CLI to keep your system awake"
  homepage "https://github.com/$REPO"
  version "$VERSION_FROM_TAG"
  license "MIT"

  on_macos do
    if Hardware::CPU.arm?
      url "$release_url/donotsleep-macos-arm64.tar.gz"
      sha256 "$sha_macos_arm64"
    else
      url "$release_url/donotsleep-macos-x86_64.tar.gz"
      sha256 "$sha_macos_x86_64"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "$release_url/donotsleep-linux-arm64.tar.gz"
      sha256 "$sha_linux_arm64"
    else
      url "$release_url/donotsleep-linux-x86_64.tar.gz"
      sha256 "$sha_linux_x86_64"
    end
  end

  def install
    bin.install "donotsleep"
  end

  test do
    assert_match "donotsleep - prevent system sleep", shell_output("#{bin}/donotsleep --help")
  end
end
FORMULA

cd "$TAP_DIR"

if [[ -z "$(git status --porcelain -- "$FORMULA_PATH")" ]]; then
  echo "No Homebrew formula change detected."
  exit 0
fi

if [[ "$DRY_RUN" == "1" ]]; then
  echo "Dry-run mode enabled. Showing formula diff only:"
  git --no-pager diff -- "$FORMULA_PATH"
  if [[ -n "$(git ls-files --others --exclude-standard -- "$FORMULA_PATH")" ]]; then
    echo "Formula is a new file. Preview:"
    sed -n '1,220p' "$FORMULA_PATH"
  fi
  echo "Skip commit/push because HOMEBREW_DRY_RUN=1"
  exit 0
fi

if [[ -z "$(git config user.name || true)" ]]; then
  git config user.name "github-actions[bot]"
fi
if [[ -z "$(git config user.email || true)" ]]; then
  git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
fi

git add "$FORMULA_PATH"
git commit -m "donotsleep $VERSION_FROM_TAG"
git push

echo "Homebrew formula updated in $TAP_REPO:$FORMULA_PATH"
echo "Users can install with: brew install ${TAP_REPO%%/*}/tap/donotsleep"
