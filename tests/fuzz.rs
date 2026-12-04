//! `fuzz` finds what the recording missed, and `record --pin-clock` makes clock and random
//! numbers recordable. Both build a real Mojo port behind the Node-API addon, so they need
//! `node`, a C compiler and Mojo.

mod common;

use std::path::{Path, PathBuf};
use std::process::Command;

use mojo_anything::bridge::{self, Kind};
use mojo_anything::harness::{self, DiffOptions, RecordOptions};

const CLI: &str = env!("CARGO_BIN_EXE_mojo-anything");

/// A TS repository with one file, bridged to a Mojo port in `<repo>/mojo/unit`.
fn bridged(name: &str, file: &str, source: &str, port: &str) -> (PathBuf, PathBuf) {
    let repo = std::env::temp_dir().join(format!("mojo-anything-{name}-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&repo);
    std::fs::create_dir_all(repo.join("src")).unwrap();
    std::fs::write(
        repo.join("package.json"),
        format!(r#"{{ "name": "{name}", "private": true, "type": "module" }}"#),
    )
    .unwrap();
    std::fs::write(repo.join("src").join(file), source).unwrap();
    let dir = repo.join("mojo/unit");
    bridge::bridge(&bridge::Options {
        root: &repo,
        unit: &format!("src/{file}"),
        kind: Some(Kind::MojoNode),
        out: Some(dir.clone()),
        name: None,
        force: false,
        keep: Vec::new(),
        lang: None,
        batch: Vec::new(),
        as_json: Vec::new(),
    })
    .unwrap();
    std::fs::write(dir.join("port.mojo"), port).unwrap();
    bridge::refresh(&dir).unwrap();
    (repo, dir)
}

fn record(dir: &Path, count: usize) -> harness::RecordOutcome {
    harness::record(&RecordOptions {
        crate_dir: dir,
        count,
        inputs: None,
        module: None,
        resolve_from: None,
        node_args: &[],
    })
    .unwrap()
}

fn diff(dir: &Path) -> harness::DiffOutcome {
    harness::diff(&DiffOptions {
        crate_dir: dir,
        module: None,
        ignore_key_order: false,
        float_tolerance: None,
        node_args: &[],
    })
    .unwrap()
}

fn behavior(dir: &Path) -> bool {
    let gate = mojo_anything::gate::gate(dir, &[]).unwrap();
    gate.checks
        .iter()
        .find(|c| c.name == "behavior")
        .unwrap_or_else(|| panic!("no behavior check: {:?}", gate.checks))
        .passed
}

#[test]
fn a_fuzz_time_too_large_for_a_duration_is_an_error_not_a_panic() {
    // `--time` is read before anything runs, so this needs no toolchain.
    let out = Command::new(CLI)
        .args(["fuzz", "--time", "1e300", "no-such-unit"])
        .output()
        .unwrap();
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert_eq!(out.status.code(), Some(2), "{stderr}");
    assert!(stderr.contains("`--time` is too large"), "{stderr}");
    assert!(!stderr.contains("panicked"), "{stderr}");
}

#[test]
fn fuzz_finds_a_mismatch_the_recording_missed_and_keep_makes_gate_fail() {
    if !(common::have("node") && common::have("cc") && common::have_mojo()) {
        return;
    }
    let (repo, dir) = bridged(
        "fuzz",
        "calc.ts",
        "export function sum3(a: number, b: number, c: number): number {\n  return a + b + c\n}\n",
        r#"def sum3(a: Float64, b: Float64, c: Float64) raises -> Float64:
    if a > 1.0 and b > 1.0 and c > 1.0:
        return a + b
    return a + b + c
"#,
    );
    record(&dir, 2);
    harness::build(&dir).unwrap();
    let recorded = diff(&dir);
    assert_eq!(recorded.failed, 0, "{:?}", recorded.mismatches);
    assert!(behavior(&dir), "the recorded cases all match");
    let before = std::fs::read_to_string(dir.join(harness::CASES)).unwrap();

    let fuzz = |extra: &[&str]| {
        let out = Command::new(CLI)
            .args(["fuzz", "--seed", "7", "--cases", "100", "--json"])
            .args(extra)
            .arg(&dir)
            .output()
            .unwrap();
        let report: serde_json::Value = serde_json::from_slice(&out.stdout)
            .unwrap_or_else(|_| panic!("{}", String::from_utf8_lossy(&out.stderr)));
        (out.status.code(), report)
    };
    let (code, found) = fuzz(&[]);
    assert_eq!(code, Some(1), "{found}");
    assert_eq!(found["seed"], 7);
    let failed = found["failed"].as_u64().unwrap();
    assert!(failed > 0, "{found}");
    assert!(
        found["mismatches"]
            .as_array()
            .unwrap()
            .iter()
            .all(|m| m["fn"] == "sum3"),
        "{found}"
    );
    assert_eq!(found["kept"], 0);
    assert_eq!(
        std::fs::read_to_string(dir.join(harness::CASES)).unwrap(),
        before,
        "fuzz without --keep leaves the recording as it was"
    );

    let (_, again) = fuzz(&[]);
    assert_eq!(again["failed"], found["failed"], "a seed replays");

    let (code, kept) = fuzz(&["--keep"]);
    assert_eq!(code, Some(1));
    assert_eq!(kept["kept"].as_u64().unwrap(), failed, "{kept}");
    let after = std::fs::read_to_string(dir.join(harness::CASES)).unwrap();
    assert!(after.starts_with(&before));
    assert_eq!(
        after.lines().count(),
        before.lines().count() + usize::try_from(failed).unwrap()
    );
    assert!(!behavior(&dir), "gate checks the kept cases");
    std::fs::remove_dir_all(&repo).unwrap();
}

#[test]
fn pinned_clock_and_random_numbers_are_recorded_and_matched_by_a_mojo_port() {
    if !(common::have("node") && common::have("cc") && common::have_mojo()) {
        return;
    }
    let (repo, dir) = bridged(
        "pinned",
        "stamp.ts",
        "export function stamp(utc: boolean): string {\n  \
         const id = Math.floor(Math.random() * 1000000)\n  \
         return `${utc}@${Date.now()}/${new Date().getTime()}#${id}`\n}\n\n\
         export function roll(sides: number): number {\n  \
         return Math.floor(Math.random() * sides) + Math.floor(Math.random() * sides)\n}\n",
        r##"from std.math import floor

from pinned import now_ms, random


def _js(x: Float64) -> String:
    return String(Int(x)) if x == Float64(Int(x)) else String(x)


def stamp(utc: Bool) raises -> String:
    var id = floor(random() * 1000000.0)
    var u = "true" if utc else "false"
    return u + "@" + _js(now_ms()) + "/" + _js(now_ms()) + "#" + _js(id)


def roll(sides: Float64) raises -> Float64:
    var first = floor(random() * sides)
    return first + floor(random() * sides)
"##,
    );
    let helper = mojo_anything::pin::set(&dir, true).unwrap();
    assert_eq!(helper, Some(dir.join(mojo_anything::pin::HELPER_MOJO)));
    let first = record(&dir, 20);
    assert_eq!(first.pinned, Some(mojo_anything::pin::Pin::default()));
    let cases = std::fs::read_to_string(dir.join(harness::CASES)).unwrap();
    assert!(cases.contains("@1700000000000/1700000000000#"), "{cases}");
    record(&dir, 20);
    assert_eq!(
        std::fs::read_to_string(dir.join(harness::CASES)).unwrap(),
        cases,
        "a pinned recording is the same every time"
    );

    harness::build(&dir).unwrap();
    let matched = diff(&dir);
    assert_eq!(matched.failed, 0, "{:?}", matched.mismatches);
    assert!(matched.total > 20);
    let gate = mojo_anything::gate::gate(&dir, &[]).unwrap();
    assert!(gate.passed, "{:?}", gate.checks);

    // In production (no pinned variables) the port draws without touching the environment.
    let out = Command::new("node")
        .args([
            "-e",
            "const { roll } = require(process.argv[1]); const a = [];\n\
             for (let i = 0; i < 50; i++) a.push(roll(6));\n\
             console.log(JSON.stringify([process.env.MOJO_ANYTHING_PIN_STATE ?? null, \
             a.every(x => x >= 0 && x <= 10), new Set(a).size > 1]))",
        ])
        .arg(dir.join("index.cjs"))
        .env_remove(mojo_anything::pin::NOW_MS)
        .env_remove(mojo_anything::pin::SEED)
        .env_remove(mojo_anything::pin::CASE)
        .output()
        .unwrap();
    assert_eq!(
        String::from_utf8_lossy(&out.stdout).trim(),
        "[null,true,true]",
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );

    mojo_anything::pin::set(&dir, false).unwrap();
    assert!(!dir.join(mojo_anything::pin::FILE).exists());
    std::fs::remove_dir_all(&repo).unwrap();
}
