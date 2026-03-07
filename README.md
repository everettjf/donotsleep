# donotsleep

[![Release](https://img.shields.io/github/v/release/everettjf/donotsleep?display_name=tag)](https://github.com/everettjf/donotsleep/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

A cross-platform CLI to keep your system awake.

- macOS: wraps `caffeinate -dimsu`
- Linux: wraps `systemd-inhibit`
- Windows: uses Win32 `SetThreadExecutionState`

## Features

- Default mode: keep awake forever until `Ctrl+C`
- Flexible duration parsing:
  - `donotsleep 3 hours`
  - `donotsleep 1 hour`
  - `donotsleep 30 miniutes`
  - `donotsleep 2h`
  - `donotsleep 45m`
  - `donotsleep 1s`

Supported units:
- `second`, `seconds`, `sec`, `s`
- `minute`, `minutes`, `min`, `m`
- `hour`, `hours`, `hr`, `h`
- `day`, `days`, `d`

Also accepts the typo `miniutes`.

## Install

### Homebrew

```bash
brew tap everettjf/tap
brew install donotsleep
```

Or:

```bash
brew install everettjf/tap/donotsleep
```

### Quick install (GitHub Releases)

```bash
curl -fsSL https://raw.githubusercontent.com/everettjf/donotsleep/main/scripts/install.sh | bash
```

Environment overrides:
- `DONOTSLEEP_REPO` (default: `everettjf/donotsleep`)
- `DONOTSLEEP_BASE_URL` (override full release download base URL)
- `DONOTSLEEP_INSTALL_DIR` (default: `$HOME/.local/bin`)

### Local install

```bash
cargo install --path .
```

## Usage

```bash
donotsleep
donotsleep 3 hours
donotsleep 1 hour
donotsleep 30 miniutes
donotsleep 2h
donotsleep 45m
donotsleep 1s
```

## Build

```bash
cargo build --release
```

Binary path:
- `target/release/donotsleep` (Unix)
- `target/release/donotsleep.exe` (Windows)

## Release

This repo includes an automated release pipeline:
- [`scripts/deploy.sh`](scripts/deploy.sh): verify + test + tag + push
- [`.github/workflows/release.yml`](.github/workflows/release.yml): build all targets and publish release assets
- [`scripts/release_homebrew.sh`](scripts/release_homebrew.sh): wait for release assets and update Homebrew formula in tap repo

Release process:

```bash
# 1) update version in Cargo.toml
# 2) run deploy
./scripts/deploy.sh
```

By default, `deploy.sh` will:
- create and push release tag
- wait for GitHub Release assets
- update Homebrew formula in `everettjf/homebrew-tap`

Optional:
- skip Homebrew update: `UPDATE_HOMEBREW=0 ./scripts/deploy.sh`
- custom tap repo: `HOMEBREW_TAP_REPO=<owner/repo> ./scripts/deploy.sh`

Published assets:
- `donotsleep-macos-arm64.tar.gz`
- `donotsleep-macos-x86_64.tar.gz`
- `donotsleep-linux-x86_64.tar.gz`
- `donotsleep-linux-arm64.tar.gz`
- `donotsleep-windows-x86_64.zip`

## License

MIT. See [LICENSE](./LICENSE).

## Star History

[![Star History Chart](https://api.star-history.com/svg?repos=everettjf/donotsleep&type=Date)](https://star-history.com/#everettjf/donotsleep&Date)
