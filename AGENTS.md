# Repository Guidelines

## Project Structure & Module Organization
This repository is a Rust CLI project.

- `src/main.rs`: application entrypoint and all current runtime logic (argument parsing, platform-specific sleep prevention, logging).
- `scripts/`: release and distribution automation (`deploy.sh`, `publish_crates.sh`, `release_homebrew.sh`, `release_winget.sh`, `install.sh`).
- `.github/workflows/release.yml`: tagged-release build matrix and GitHub Release publishing.
- `README.md`: user-facing install and usage docs.

When adding new logic, prefer extracting helpers into modules under `src/` instead of growing `main.rs` further.

## Build, Test, and Development Commands
- `cargo build --release`: build optimized binary at `target/release/donotsleep`.
- `cargo run -- 45m`: run locally with arguments.
- `cargo test`: run unit/integration tests (used as a deploy gate in `scripts/deploy.sh`).
- `cargo fmt --all`: format Rust code.
- `cargo clippy --all-targets --all-features -D warnings`: lint strictly before PRs.

Release helpers:
- `./scripts/deploy.sh --channels github,crates`: run multi-channel release flow.
- `./scripts/publish_crates.sh`: publish to crates.io.

## Coding Style & Naming Conventions
- Follow `rustfmt` defaults (4-space indentation, trailing commas where rustfmt applies).
- Use `snake_case` for functions/variables, `SCREAMING_SNAKE_CASE` for constants, and clear verb-based function names (`parse_duration`, `run_linux`).
- Keep platform-specific code behind `#[cfg(...)]` blocks and return explicit `Result<_, String>` errors for CLI output.

## Testing Guidelines
- Use Rust’s built-in test framework (`#[test]`) with `cargo test`.
- Place focused unit tests near parsing/formatting helpers; use `tests/` for integration CLI behavior.
- Name tests by behavior, e.g. `parse_compact_duration_accepts_decimal_hours`.
- Add tests for new duration formats, error paths, and platform-gated logic boundaries.

## Commit & Pull Request Guidelines
- Follow Conventional Commit style seen in history: `feat: ...`, `fix: ...`, `chore: ...`, `docs: ...`.
- Keep commits scoped and descriptive (one change topic per commit).
- PRs should include:
  - concise summary and motivation,
  - test evidence (`cargo test`, `cargo clippy` output),
  - linked issue (if applicable),
  - updated `README.md` when CLI behavior changes.
