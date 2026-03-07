#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

REPO="${DONOTSLEEP_REPO:-everettjf/donotsleep}"
UPDATE_HOMEBREW="${UPDATE_HOMEBREW:-1}"

if ! command -v git >/dev/null 2>&1; then
  echo "git is required"
  exit 1
fi

if ! command -v cargo >/dev/null 2>&1; then
  echo "cargo is required"
  exit 1
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "gh CLI is required (https://cli.github.com/)"
  exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
  echo "Please run: gh auth login"
  exit 1
fi

VERSION="$(sed -n 's/^version = "\([^"]*\)"/\1/p' Cargo.toml | head -n 1)"
if [[ -z "$VERSION" ]]; then
  echo "Failed to read version from Cargo.toml"
  exit 1
fi

TAG="${1:-v$VERSION}"
if [[ ! "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.-]+)?$ ]]; then
  echo "Invalid tag format: $TAG"
  echo "Expected: vX.Y.Z (for example: v0.1.0)"
  exit 1
fi

if [[ "$TAG" != "v$VERSION" ]]; then
  echo "Tag ($TAG) does not match Cargo.toml version (v$VERSION)"
  echo "Update Cargo.toml version or pass the matching tag"
  exit 1
fi

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Git worktree is dirty. Commit or stash changes before deploy."
  exit 1
fi

if git rev-parse "$TAG" >/dev/null 2>&1; then
  echo "Tag already exists locally: $TAG"
  exit 1
fi

if git ls-remote --exit-code --tags origin "refs/tags/$TAG" >/dev/null 2>&1; then
  echo "Tag already exists on origin: $TAG"
  exit 1
fi

echo "Running tests..."
cargo test

echo "Creating tag $TAG"
git tag -a "$TAG" -m "Release $TAG"

echo "Pushing tag to origin"
git push origin "$TAG"

echo "Release workflow triggered."
echo "Release URL: https://github.com/$REPO/releases/tag/$TAG"

if [[ "$UPDATE_HOMEBREW" == "1" ]]; then
  echo "Updating Homebrew formula..."
  "$ROOT_DIR/scripts/release_homebrew.sh" "$TAG"
else
  echo "Skipping Homebrew update (set UPDATE_HOMEBREW=1 to enable)."
fi

echo "Deploy finished for $TAG"
