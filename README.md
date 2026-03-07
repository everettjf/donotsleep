# DoNotSleep

[![Release](https://img.shields.io/github/v/release/everettjf/donotsleep?display_name=tag)](https://github.com/everettjf/donotsleep/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

**A cross-platform CLI to keep your system awake.**

- macOS: wraps `caffeinate -dimsu`
- Linux: wraps `systemd-inhibit`
- Windows: uses Win32 `SetThreadExecutionState`

## Install

### Quick install (macOS / Linux)

```bash
curl -fsSL https://raw.githubusercontent.com/everettjf/donotsleep/main/scripts/install.sh | bash
```

### Homebrew (macOS)

```bash
brew update && brew tap everettjf/tap && brew install donotsleep

or 

brew update && brew install everettjf/tap/donotsleep
```

### crates.io (All platforms)

```bash
cargo install donotsleep
```

### winget (Windows)

```powershell
winget install everettjf.donotsleep
```

Note: winget availability depends on PR merge latency in `microsoft/winget-pkgs`.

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

### CLI Parameters

`donotsleep [duration]`

- No args:
  - keep system awake until `Ctrl+C`
- Help:
  - `donotsleep -h`
  - `donotsleep --help`
- Duration formats:
  - split style: `<number> <unit>` (example: `donotsleep 2 hours`)
  - compact style: `<number><unit>` (example: `donotsleep 90m`, `donotsleep 1.5h`)

### Duration Units

- Seconds: `second`, `seconds`, `sec`, `s`
- Minutes: `minute`, `minutes`, `min`, `m`, `miniutes`
- Hours: `hour`, `hours`, `hr`, `h`
- Days: `day`, `days`, `d`

### More Examples

```bash
# keep awake forever (until Ctrl+C)
donotsleep

# word-style duration
donotsleep 30 minutes
donotsleep 1 hour
donotsleep 2 days

# compact duration
donotsleep 45m
donotsleep 2h
donotsleep 1.5h
donotsleep 10s

# typo-tolerant input
donotsleep 30 miniutes
```

### Sample Logs

```text
[2026-03-06 16:17:39 -0800] donotsleep started. Keep awake for 1s.
[2026-03-06 16:17:41 -0800] donotsleep finished. Time reached (1s).
```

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

- Startup and exit logs with local timestamp:
  - prints when the task starts
  - prints planned duration
  - prints completion log when time is reached
- Cross-platform behavior:
  - macOS: `caffeinate -dimsu`
  - Linux: `systemd-inhibit`
  - Windows: Win32 `SetThreadExecutionState`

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
- [`scripts/publish_crates.sh`](scripts/publish_crates.sh): publish package to crates.io
- [`scripts/release_winget.sh`](scripts/release_winget.sh): create/update manifest PR to `microsoft/winget-pkgs`

Release process:

```bash
# 1) run deploy (default auto patch bump: X.Y.Z -> X.Y.(Z+1))
./scripts/deploy.sh
```

By default, `deploy.sh` will:
- auto patch bump `Cargo.toml` version and commit (`chore: bump version to X.Y.Z`) when no explicit `tag` is provided
- create and push release tag
- publish crates.io
- wait for GitHub Release assets and update Homebrew formula in `everettjf/homebrew-tap`
- create winget PR

### deploy.sh Parameters

```bash
./scripts/deploy.sh [tag] [--only <channel>] [--channels <a,b,c>] [--no-auto-patch]
```

- `tag`:
  - optional; when provided, auto patch is skipped and the tag is used directly
  - example: `./scripts/deploy.sh v0.2.0`
- `--no-auto-patch`:
  - disable default auto patch bump before deploy
  - useful when you already updated version manually
- `--only <channel>`:
  - run one channel only
  - channels: `github`, `crates`, `homebrew`, `winget`
- `--channels <a,b,c>`:
  - run selected channels
  - example: `./scripts/deploy.sh --channels github,homebrew`
- default channels:
  - `all` (publish everything)

### deploy.sh Examples

```bash
# default: auto patch + all channels
./scripts/deploy.sh

# only crates.io
./scripts/deploy.sh --only crates

# keep current version (no auto patch)
./scripts/deploy.sh --no-auto-patch

# only GitHub Release + Homebrew
./scripts/deploy.sh --channels github,homebrew

# specify version tag and channels
./scripts/deploy.sh v0.2.0 --channels github,winget
```

Environment overrides:
- `DEPLOY_CHANNELS=homebrew ./scripts/deploy.sh`
- `DEPLOY_AUTO_PATCH=0 ./scripts/deploy.sh`
- `DONOTSLEEP_REPO=<owner/repo> ./scripts/deploy.sh`
- `HOMEBREW_TAP_REPO=<owner/repo> ./scripts/deploy.sh`
- `WINGET_PACKAGE_IDENTIFIER=<publisher.package> ./scripts/deploy.sh --only winget`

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
