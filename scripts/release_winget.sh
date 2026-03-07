#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

REPO="${DONOTSLEEP_REPO:-everettjf/donotsleep}"
UPSTREAM_WINGET_REPO="${WINGET_UPSTREAM_REPO:-microsoft/winget-pkgs}"
PACKAGE_IDENTIFIER="${WINGET_PACKAGE_IDENTIFIER:-everettjf.donotsleep}"
MANIFEST_VERSION="${WINGET_MANIFEST_VERSION:-1.9.0}"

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
VERSION_FROM_TAG="${TAG#v}"
if [[ "$VERSION_FROM_TAG" != "$VERSION" ]]; then
  echo "Tag ($TAG) does not match Cargo.toml version (v$VERSION)" >&2
  exit 1
fi

asset_name="donotsleep-windows-x86_64.zip"
asset_url="https://github.com/$REPO/releases/download/$TAG/$asset_name"

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

echo "Downloading $asset_url"
gh release download "$TAG" --repo "$REPO" --dir "$tmpdir" --pattern "$asset_name" --clobber

if [[ ! -f "$tmpdir/$asset_name" ]]; then
  echo "Missing downloaded release asset: $asset_name" >&2
  exit 1
fi

sha_windows_x64="$(shasum -a 256 "$tmpdir/$asset_name" | awk '{print $1}')"

fork_owner="${WINGET_FORK_OWNER:-$(gh api user --jq .login)}"
fork_repo="$fork_owner/winget-pkgs"

if ! gh repo view "$fork_repo" >/dev/null 2>&1; then
  echo "Forking $UPSTREAM_WINGET_REPO to $fork_repo"
  gh repo fork "$UPSTREAM_WINGET_REPO" --clone=false --remote=false
fi

workdir="$tmpdir/winget-pkgs"
gh repo clone "$fork_repo" "$workdir" -- --depth=1
cd "$workdir"

git remote add upstream "https://github.com/$UPSTREAM_WINGET_REPO.git" 2>/dev/null || true

branch="donotsleep-$VERSION_FROM_TAG"
git checkout -b "$branch"

publisher="${PACKAGE_IDENTIFIER%%.*}"
package_name="${PACKAGE_IDENTIFIER#*.}"
first_letter="${publisher:0:1}"
first_letter_lower="$(echo "$first_letter" | tr '[:upper:]' '[:lower:]')"
manifest_dir="manifests/${first_letter_lower}/${publisher}/${package_name}/$VERSION_FROM_TAG"
mkdir -p "$manifest_dir"

release_date="$(date +%Y-%m-%d)"

cat > "$manifest_dir/$PACKAGE_IDENTIFIER.yaml" <<YAML
# yaml-language-server: \$schema=https://aka.ms/winget-manifest.version.$MANIFEST_VERSION.schema.json
PackageIdentifier: $PACKAGE_IDENTIFIER
PackageVersion: $VERSION_FROM_TAG
DefaultLocale: en-US
ManifestType: version
ManifestVersion: $MANIFEST_VERSION
YAML

cat > "$manifest_dir/$PACKAGE_IDENTIFIER.installer.yaml" <<YAML
# yaml-language-server: \$schema=https://aka.ms/winget-manifest.installer.$MANIFEST_VERSION.schema.json
PackageIdentifier: $PACKAGE_IDENTIFIER
PackageVersion: $VERSION_FROM_TAG
Installers:
- Architecture: x64
  InstallerType: zip
  NestedInstallerType: portable
  NestedInstallerFiles:
  - RelativeFilePath: donotsleep.exe
    PortableCommandAlias: donotsleep
  InstallerUrl: $asset_url
  InstallerSha256: $sha_windows_x64
ManifestType: installer
ManifestVersion: $MANIFEST_VERSION
YAML

cat > "$manifest_dir/$PACKAGE_IDENTIFIER.locale.en-US.yaml" <<YAML
# yaml-language-server: \$schema=https://aka.ms/winget-manifest.defaultLocale.$MANIFEST_VERSION.schema.json
PackageIdentifier: $PACKAGE_IDENTIFIER
PackageVersion: $VERSION_FROM_TAG
PackageLocale: en-US
Publisher: $publisher
PublisherUrl: https://github.com/$publisher
PublisherSupportUrl: https://github.com/$REPO/issues
Author: $publisher
PackageName: donotsleep
PackageUrl: https://github.com/$REPO
License: MIT
LicenseUrl: https://github.com/$REPO/blob/main/LICENSE
ShortDescription: Cross-platform CLI to keep your system awake.
Description: Keep your system awake on macOS, Linux, and Windows with flexible duration arguments.
Moniker: donotsleep
Tags:
- sleep
- caffeinate
- cli
- utility
ReleaseDate: $release_date
ManifestType: defaultLocale
ManifestVersion: $MANIFEST_VERSION
YAML

git add "$manifest_dir"
if git diff --cached --quiet; then
  echo "No winget manifest change detected."
  exit 0
fi

git commit -m "Add donotsleep $VERSION_FROM_TAG"
git push -u origin "$branch"

pr_title="Add: donotsleep version $VERSION_FROM_TAG"
pr_body="## Summary
- Add winget manifests for $PACKAGE_IDENTIFIER $VERSION_FROM_TAG
- Source release: https://github.com/$REPO/releases/tag/$TAG
"

gh pr create \
  --repo "$UPSTREAM_WINGET_REPO" \
  --head "$fork_owner:$branch" \
  --base master \
  --title "$pr_title" \
  --body "$pr_body"

echo "Winget PR created for $PACKAGE_IDENTIFIER $VERSION_FROM_TAG"
