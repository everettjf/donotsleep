#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

REPO="${DONOTSLEEP_REPO:-everettjf/donotsleep}"
CHANNELS="${DEPLOY_CHANNELS:-all}"

usage() {
  cat <<USAGE
Usage:
  ./scripts/deploy.sh [tag] [--only <channel>] [--channels <list>]

Channels:
  github, crates, homebrew, winget, all

Examples:
  ./scripts/deploy.sh
  ./scripts/deploy.sh v0.2.0
  ./scripts/deploy.sh --only crates
  ./scripts/deploy.sh --channels github,homebrew
USAGE
}

TAG_ARG=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --only)
      [[ $# -ge 2 ]] || { echo "Missing value for --only" >&2; exit 1; }
      CHANNELS="$2"
      shift 2
      ;;
    --channels)
      [[ $# -ge 2 ]] || { echo "Missing value for --channels" >&2; exit 1; }
      CHANNELS="$2"
      shift 2
      ;;
    -*)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
    *)
      if [[ -n "$TAG_ARG" ]]; then
        echo "Unexpected extra argument: $1" >&2
        usage
        exit 1
      fi
      TAG_ARG="$1"
      shift
      ;;
  esac
done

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

TAG="${TAG_ARG:-v$VERSION}"
if [[ ! "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.-]+)?$ ]]; then
  echo "Invalid tag format: $TAG"
  echo "Expected: vX.Y.Z (for example: v0.1.0)"
  exit 1
fi

DO_GITHUB=0
DO_CRATES=0
DO_HOMEBREW=0
DO_WINGET=0

if [[ "$CHANNELS" == "all" ]]; then
  DO_GITHUB=1
  DO_CRATES=1
  DO_HOMEBREW=1
  DO_WINGET=1
else
  IFS=',' read -r -a channel_items <<< "$CHANNELS"
  for raw in "${channel_items[@]}"; do
    channel="$(echo "$raw" | tr -d '[:space:]')"
    case "$channel" in
      github) DO_GITHUB=1 ;;
      crates) DO_CRATES=1 ;;
      homebrew) DO_HOMEBREW=1 ;;
      winget) DO_WINGET=1 ;;
      "") ;;
      *)
        echo "Unknown channel: $channel" >&2
        echo "Valid channels: github, crates, homebrew, winget, all" >&2
        exit 1
        ;;
    esac
  done
fi

if (( DO_GITHUB == 0 && DO_CRATES == 0 && DO_HOMEBREW == 0 && DO_WINGET == 0 )); then
  echo "No channel selected."
  exit 1
fi

if (( DO_GITHUB == 1 || DO_CRATES == 1 )); then
  if [[ "$TAG" != "v$VERSION" ]]; then
    echo "Tag ($TAG) does not match Cargo.toml version (v$VERSION)"
    echo "Update Cargo.toml version or pass the matching tag"
    exit 1
  fi
fi

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Git worktree is dirty. Commit or stash changes before deploy."
  exit 1
fi

echo "Running tests..."
cargo test

if (( DO_GITHUB == 1 )); then
  if git rev-parse "$TAG" >/dev/null 2>&1; then
    echo "Tag already exists locally: $TAG"
    exit 1
  fi

  if git ls-remote --exit-code --tags origin "refs/tags/$TAG" >/dev/null 2>&1; then
    echo "Tag already exists on origin: $TAG"
    exit 1
  fi

  echo "Creating tag $TAG"
  git tag -a "$TAG" -m "Release $TAG"

  echo "Pushing tag to origin"
  git push origin "$TAG"

  echo "Release workflow triggered."
  echo "Release URL: https://github.com/$REPO/releases/tag/$TAG"
else
  echo "Skipping GitHub release trigger."
fi

if (( DO_CRATES == 1 )); then
  echo "Publishing crates.io package..."
  "$ROOT_DIR/scripts/publish_crates.sh"
else
  echo "Skipping crates.io publish."
fi

if (( DO_HOMEBREW == 1 )); then
  echo "Updating Homebrew formula..."
  "$ROOT_DIR/scripts/release_homebrew.sh" "$TAG"
else
  echo "Skipping Homebrew update."
fi

if (( DO_WINGET == 1 )); then
  echo "Updating winget manifest (create PR)..."
  "$ROOT_DIR/scripts/release_winget.sh" "$TAG"
else
  echo "Skipping winget update."
fi

echo "Deploy finished for $TAG"
