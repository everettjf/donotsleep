# DoNotSleep

[![Release](https://img.shields.io/github/v/release/everettjf/donotsleep?display_name=tag)](https://github.com/everettjf/donotsleep/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

Cross-platform CLI to keep your system awake.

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
brew update && brew install everettjf/tap/donotsleep
```

### crates.io (all platforms)
```bash
cargo install donotsleep
```

### winget (Windows)
```powershell
winget install everettjf.donotsleep
```

Note: winget availability depends on merge latency in `microsoft/winget-pkgs`.

## Usage

```bash
donotsleep
donotsleep 30 minutes
donotsleep 2h
donotsleep 1.5h
donotsleep 10s
```

`donotsleep [duration]`

- No args: keep awake until `Ctrl+C`
- Help: `donotsleep -h` / `donotsleep --help`
- Duration formats:
  - split: `<number> <unit>` (example: `donotsleep 2 hours`)
  - compact: `<number><unit>` (example: `donotsleep 90m`, `donotsleep 1.5h`)

Supported units:
- Seconds: `second`, `seconds`, `sec`, `s`
- Minutes: `minute`, `minutes`, `min`, `m`, `miniutes` (accepted typo)
- Hours: `hour`, `hours`, `hr`, `h`
- Days: `day`, `days`, `d`

Sample logs:

```text
[2026-03-06 16:17:39 -0800] donotsleep started. Keep awake for 1s.
[2026-03-06 16:17:41 -0800] donotsleep finished. Time reached (1s).
```

## Build

```bash
cargo build --release
```

Binary path:
- `target/release/donotsleep` (Unix)
- `target/release/donotsleep.exe` (Windows)

## Release

- GitHub + crates + Homebrew + winget:
  ```bash
  ./scripts/deploy.sh
  ```
- Single channel example:
  ```bash
  ./scripts/deploy.sh --only crates
  ```

## License

MIT. See [LICENSE](./LICENSE).
