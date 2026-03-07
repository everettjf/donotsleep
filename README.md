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

## License

MIT. See [LICENSE](./LICENSE).

## Star History

[![Star History Chart](https://api.star-history.com/svg?repos=everettjf/donotsleep&type=Date)](https://star-history.com/#everettjf/donotsleep&Date)
