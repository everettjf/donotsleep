use std::env;
use std::process::{self, Command, ExitStatus};
#[cfg(windows)]
use std::sync::Arc;
#[cfg(windows)]
use std::sync::atomic::{AtomicBool, Ordering};
#[cfg(windows)]
use std::thread;
use std::time::Duration;
#[cfg(windows)]
use std::time::Instant;

use chrono::Local;
#[cfg(windows)]
use windows_sys::Win32::System::Power::{
    ES_CONTINUOUS, ES_DISPLAY_REQUIRED, ES_SYSTEM_REQUIRED, SetThreadExecutionState,
};

const VERSION: &str = env!("CARGO_PKG_VERSION");

fn main() {
    if let Err(message) = run() {
        eprintln!("Error: {message}");
        process::exit(1);
    }
}

fn run() -> Result<(), String> {
    let args: Vec<String> = env::args().skip(1).collect();
    if matches!(args.first().map(String::as_str), Some("-h" | "--help")) {
        print_help();
        return Ok(());
    }

    let duration = parse_duration(&args)?;
    log_start(duration);
    let exit_reason = run_platform(duration)?;

    log_end(duration, exit_reason);
    Ok(())
}

#[cfg(target_os = "macos")]
fn run_platform(duration: Option<Duration>) -> Result<ExitReason, String> {
    run_macos(duration)
}

#[cfg(target_os = "linux")]
fn run_platform(duration: Option<Duration>) -> Result<ExitReason, String> {
    run_linux(duration)
}

#[cfg(windows)]
fn run_platform(duration: Option<Duration>) -> Result<ExitReason, String> {
    run_windows(duration)
}

#[cfg(not(any(target_os = "macos", target_os = "linux", windows)))]
fn run_platform(duration: Option<Duration>) -> Result<ExitReason, String> {
    let _ = duration;
    Err("Unsupported platform. Supported: macOS, Linux, Windows.".to_string())
}

fn parse_duration(args: &[String]) -> Result<Option<Duration>, String> {
    if args.is_empty() {
        return Ok(None);
    }

    if args.len() == 1 {
        if let Some(duration) = parse_compact_duration(&args[0])? {
            return Ok(Some(duration));
        }
        return Err(format!("Invalid duration '{}'. Example: donotsleep 3 hours", args[0]));
    }

    if args.len() != 2 {
        return Err(
            "Invalid arguments. Example: donotsleep 3 hours | donotsleep 30 minutes | donotsleep 2h"
                .to_string(),
        );
    }

    let value = args[0]
        .parse::<f64>()
        .map_err(|_| format!("Invalid duration value '{}'.", args[0]))?;
    let unit_seconds = parse_unit_to_seconds(&args[1])?;
    duration_from_parts(value, unit_seconds)
        .map(Some)
        .map_err(|e| format!("Invalid duration: {e}"))
}

fn parse_compact_duration(input: &str) -> Result<Option<Duration>, String> {
    let trimmed = input.trim().to_lowercase();
    if trimmed.is_empty() {
        return Ok(None);
    }

    let split = trimmed
        .find(|c: char| !(c.is_ascii_digit() || c == '.'))
        .ok_or_else(|| "Missing unit. Use values like 30m, 2h, 1.5h.".to_string())?;

    if split == 0 {
        return Ok(None);
    }

    let (value_str, unit_str) = trimmed.split_at(split);
    let value = value_str
        .parse::<f64>()
        .map_err(|_| format!("Invalid duration value '{value_str}'."))?;
    let unit_seconds = parse_unit_to_seconds(unit_str)?;
    duration_from_parts(value, unit_seconds)
        .map(Some)
        .map_err(|e| format!("Invalid duration: {e}"))
}

fn duration_from_parts(value: f64, unit_seconds: u64) -> Result<Duration, String> {
    if !value.is_finite() || value <= 0.0 {
        return Err("value must be a positive number".to_string());
    }

    let seconds = value * unit_seconds as f64;
    if seconds <= 0.0 {
        return Err("duration must be greater than 0".to_string());
    }

    Ok(Duration::from_secs_f64(seconds))
}

fn parse_unit_to_seconds(raw_unit: &str) -> Result<u64, String> {
    let unit = raw_unit.trim().to_lowercase();
    let normalized = if unit == "s" {
        "s"
    } else {
        unit.trim_end_matches('s')
    };

    match normalized {
        "s" | "sec" | "second" => Ok(1),
        "m" | "min" | "minute" | "miniute" | "miniutes" => Ok(60),
        "h" | "hr" | "hour" => Ok(60 * 60),
        "d" | "day" => Ok(60 * 60 * 24),
        _ => Err(format!("unsupported unit '{raw_unit}'")),
    }
}

#[cfg(target_os = "macos")]
fn run_macos(duration: Option<Duration>) -> Result<ExitReason, String> {
    let mut cmd = Command::new("caffeinate");
    cmd.arg("-dimsu");
    if let Some(duration) = duration {
        cmd.arg("-t").arg(duration.as_secs().max(1).to_string());
    }
    run_command(cmd)
}

#[cfg(target_os = "linux")]
fn run_linux(duration: Option<Duration>) -> Result<ExitReason, String> {
    let mut cmd = Command::new("systemd-inhibit");
    cmd.arg("--what=idle:sleep:handle-lid-switch")
        .arg("--why=donotsleep: prevent system sleep");

    match duration {
        Some(duration) => {
            cmd.arg("sleep").arg(duration.as_secs().max(1).to_string());
        }
        None => {
            cmd.arg("sleep").arg("infinity");
        }
    }

    run_command(cmd)
}

#[cfg(any(target_os = "linux", target_os = "macos"))]
fn run_command(mut cmd: Command) -> Result<ExitReason, String> {
    let program = cmd.get_program().to_string_lossy().to_string();
    let status = cmd
        .status()
        .map_err(|e| format!("failed to start '{program}': {e}"))?;
    interpret_status(status)
}

#[cfg(any(target_os = "linux", target_os = "macos"))]
fn interpret_status(status: ExitStatus) -> Result<ExitReason, String> {
    if status.success() {
        Ok(ExitReason::Completed)
    } else if status.code() == Some(130) {
        Ok(ExitReason::Interrupted)
    } else {
        Err(format!("underlying command exited with status {status}"))
    }
}

#[cfg(windows)]
fn run_windows(duration: Option<Duration>) -> Result<ExitReason, String> {
    let flags = ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED;
    set_execution_state(flags)?;

    let interrupted = wait_with_ctrl_c(duration)?;

    // Reset to system defaults when exiting.
    set_execution_state(ES_CONTINUOUS)?;

    if interrupted {
        Ok(ExitReason::Interrupted)
    } else {
        Ok(ExitReason::Completed)
    }
}

#[cfg(windows)]
fn set_execution_state(flags: u32) -> Result<(), String> {
    let ret = unsafe { SetThreadExecutionState(flags) };
    if ret == 0 {
        Err("SetThreadExecutionState failed".to_string())
    } else {
        Ok(())
    }
}

#[cfg(windows)]
fn wait_with_ctrl_c(duration: Option<Duration>) -> Result<bool, String> {
    let running = Arc::new(AtomicBool::new(true));
    let handler_flag = Arc::clone(&running);
    ctrlc::set_handler(move || {
        handler_flag.store(false, Ordering::SeqCst);
    })
    .map_err(|e| format!("failed to set Ctrl+C handler: {e}"))?;

    match duration {
        Some(total) => {
            let deadline = Instant::now() + total;
            while running.load(Ordering::SeqCst) && Instant::now() < deadline {
                thread::sleep(Duration::from_secs(1));
            }
        }
        None => {
            while running.load(Ordering::SeqCst) {
                thread::sleep(Duration::from_secs(1));
            }
        }
    }
    Ok(!running.load(Ordering::SeqCst))
}

fn print_help() {
    println!(
        "DoNotSleep v{VERSION} - prevent system sleep on macOS, Linux, and Windows

Usage:
  donotsleep
  donotsleep 3 hours
  donotsleep 1 hour
  donotsleep 30 miniutes
  donotsleep 2h
  donotsleep 45m

Behavior:
  - No args: keep system awake until Ctrl+C
  - With duration: keep awake for that period

GitHub:
  https://github.com/everettjf/donotsleep

Author:
  everettjf"
    );
}

fn now_string() -> String {
    Local::now().format("%Y-%m-%d %H:%M:%S %z").to_string()
}

fn format_duration_human(duration: Duration) -> String {
    let mut seconds = duration.as_secs();
    let days = seconds / 86_400;
    seconds %= 86_400;
    let hours = seconds / 3_600;
    seconds %= 3_600;
    let minutes = seconds / 60;
    let secs = seconds % 60;

    let mut parts: Vec<String> = Vec::new();
    if days > 0 {
        parts.push(format!("{days}d"));
    }
    if hours > 0 {
        parts.push(format!("{hours}h"));
    }
    if minutes > 0 {
        parts.push(format!("{minutes}m"));
    }
    if secs > 0 || parts.is_empty() {
        parts.push(format!("{secs}s"));
    }
    parts.join(" ")
}

fn log_start(duration: Option<Duration>) {
    let now = now_string();
    match duration {
        Some(duration) => {
            println!(
                "[{now}] donotsleep started. Keep awake for {}.",
                format_duration_human(duration)
            );
        }
        None => {
            println!("[{now}] donotsleep started. Keep awake until Ctrl+C.");
        }
    }
}

fn log_end(duration: Option<Duration>, reason: ExitReason) {
    let now = now_string();
    match (duration, reason) {
        (Some(duration), ExitReason::Completed) => {
            println!(
                "[{now}] donotsleep finished. Time reached ({}).",
                format_duration_human(duration)
            );
        }
        (Some(duration), ExitReason::Interrupted) => {
            println!(
                "[{now}] donotsleep stopped early by user (planned {}).",
                format_duration_human(duration)
            );
        }
        (None, ExitReason::Interrupted) => {
            println!("[{now}] donotsleep stopped by user.");
        }
        (None, ExitReason::Completed) => {
            println!("[{now}] donotsleep finished.");
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parse_default_none() {
        assert!(parse_duration(&[]).unwrap().is_none());
    }

    #[test]
    fn parse_word_style_duration() {
        let args = vec!["3".to_string(), "hours".to_string()];
        let got = parse_duration(&args).unwrap().unwrap();
        assert_eq!(got.as_secs(), 10_800);
    }

    #[test]
    fn parse_typo_minutes_duration() {
        let args = vec!["30".to_string(), "miniutes".to_string()];
        let got = parse_duration(&args).unwrap().unwrap();
        assert_eq!(got.as_secs(), 1_800);
    }

    #[test]
    fn parse_compact_duration() {
        let args = vec!["1.5h".to_string()];
        let got = parse_duration(&args).unwrap().unwrap();
        assert_eq!(got.as_secs(), 5_400);
    }

    #[test]
    fn parse_seconds_duration() {
        let args = vec!["1s".to_string()];
        let got = parse_duration(&args).unwrap().unwrap();
        assert_eq!(got.as_secs(), 1);
    }

    #[test]
    fn format_duration_human_short() {
        assert_eq!(format_duration_human(Duration::from_secs(3661)), "1h 1m 1s");
    }
}
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum ExitReason {
    Completed,
    Interrupted,
}
