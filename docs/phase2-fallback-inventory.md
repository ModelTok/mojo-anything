# Phase 2: every route to the Rust binary

Taken 2026-11-26 on `m9-self-port-commands` at `dac7e9b`. Phase 2 is done only when none of
these is left: a little CPython interop is acceptable, a Rust fallback is not.

The Mojo binary reaches Rust through `fallback(argv)` (`tool/src/mojo_anything/fallback.mojo`),
which `execv`s `tool/fallback/mojo-anything`, built from tag `v0.1.0` by
`scripts/build-fallback.sh`. There are 103 call sites in 13 files, plus the routes in section 4
that never call `fallback()`.

The replay's 9.9% (52/524) understates the gap. The recording reaches `build`, `diff`,
`gate`, `bench` and `fuzz` mostly through help and error paths, so porting a real TS, Go, Java
or C unit end to end still runs mostly in Rust.

## 1. Whole commands not owned

| Command | Where it falls back | Rust to replace (today's `src/`, lines) |
| --- | --- | --- |
| `gate` | `unit_commands.mojo:65`, every time a manifest loads | `gate.rs` 1317 |
| `bench` | `unit_commands.mojo:65`, every time a manifest loads | `harness.rs` 2217 (shared with build and diff) |
| `fuzz` | `unit_commands.mojo:65`, every time a manifest loads; `--time` at :47 | `fuzz.rs` 292 |
| `mcp` | `main.mojo:106` (not in `owned()`) | `mcp.rs` 1261, `mcp_prompts.rs` 80 |
| `package` | `main.mojo:106` | `package.rs` 452, `package_mojo_ffi.rs` 988, `package_mojo_py.rs` 496 |
| `shadow` | `main.mojo:106` | `shadow.rs` 579, plus generators in `codegen_go.rs` and `codegen_ruby.rs` |
| `profile` | `main.mojo:106` | `profile.rs` 1474 |
| `app front-door`, `app wire` | `main.mojo:106` | `front_door.rs` 1066, `front_door_http.rs` 729, `front_door_mojo.rs` 1098 |
| `app lift` | `main.mojo:106` | `lift.rs` 1084 |

## 2. Languages and kinds not ported inside owned commands

| Command | Not ported | Where |
| --- | --- | --- |
| `build` | everything except Python `mojo-py` | `unit_commands.mojo:62` |
| `diff` | everything except Python `mojo-py`; `--module` | `unit_commands.mojo:107`, `unit_python.mojo:587` |
| `record` | TS/JS, C, C++, Java, Kotlin, PHP, Python `ffi` | `refresh.mojo:473` |
| `record` | `--module`, `--resolve-from`, `--node-arg`, `--float-tolerance` | `refresh.mojo:444` |
| `record` | Go/Ruby `--from-tests`; `pinned.json`; C-pointer parameters; manifests with classes; `--pin-clock`/`--no-pin-clock` | `refresh.mojo:461`, `harness_ffi.mojo:423-433`, `harness_py.mojo:990-996` |
| `refresh` | kind/language pairs outside mojo-jvm, ffi go/ruby, c-abi c/cpp, mojo-node or mojo-wasm with TS, mojo-py | `refresh.mojo:222, 305` |
| `bridge` | `--kind node` for a unit that isn't TS | `bridge.mojo:911` |
| `map` | a repository with existing ports; `--crates`; `mojo/app/glue` | `map.mojo:208, 224, 227` (`port_map.rs` 344) |
| `analyze` | `--whole-app` for TS and C# | `analyze.mojo:2102` (`whole_app.rs` 978) |

The Rust behind `build`, `diff` and `bench` for the other languages: `harness.rs` 2217,
`harness_c` 1292, `harness_mojo_wasm` 742, `harness_mojo_jvm` 384, `harness_go` 301,
`harness_java` 275, `harness_kotlin` 204, `harness_ruby` 200, `harness_mojo_c` 94,
`harness_mojo_node` 80, `harness_cargo` 66; for `record`, `recording.rs` 518, `pin.rs` 360
and `from_tests.rs` 337.

## 3. Edge-case declines

About 70 of the call sites hand a case to Rust because the Mojo reading might differ from the
Rust one. Examples are a path or name outside ASCII, a tree-sitter parse error, JSON or TOML
that serde or toml_edit may read differently from Python, an over-long number, two manifests in
one folder, and many CLI parse forms (`cli_parse.mojo:306-541`). They exist only to keep the
output byte-identical to Phase 1 while Rust is there to defer to.

Once Rust is gone there is nothing to defer to, so each decline has to become one of two
things:

- **handled**, the usual case: non-ASCII names, symlinked roots, `--x=value`, short flags and
  did-you-mean tips are ordinary inputs; or
- **a stated error** that exits non-zero with a message: for example, a source file that doesn't
  parse.

Either way the recording is the judge, not the Rust binary. `rg -n '\bfallback\(' tool/src`
lists every site. The counts on 2026-11-26:
`analyze.mojo` 9 sites (plus `lang_plan`, which `bridge`
and `map` share), `bridge.mojo` 29, `refresh.mojo` 15, `harness_ffi.mojo` 9,
`harness_py.mojo` 9, `unit_python.mojo` 10, `map.mojo` 9, `unit_commands.mojo` 6,
`app/commands.mojo` 3 (with the `DECLINE`s raised in `app/cases`, `canon`, `diff`, `library`,
`record`, `replay` and `server`), `setup.mojo` 1, `doctor.mojo` 1, and the dispatch in
`main.mojo:106`.

## 4. Routes to Rust that don't call `fallback()`

- `doctor`'s MCP self-test (`doctor.mojo:692-718`) spawns `<own exe> mcp`, which falls back
  because `mcp` isn't owned.
- `setup` registers `<mojo exe> mcp` with every agent, so every agent's MCP server is the Rust
  one today; `doctor.mojo:749-771, 900-907` treats an entry that runs the Phase 1 binary as
  current.
- About 30 Mojo test files use `tool/fallback/mojo-anything` as the reference they compare
  against, and `test_fallback.mojo` tests the fallback itself.
- `scripts/build-fallback.sh`, `hk.pkl:7-14`, `.github/workflows/ci.yml` and
  `release.yml` build and test the Rust crate.

## 5. Order of work

This maps onto the M9 plan (`docs/superpowers/plans/2026-11-21-m9-self-port-commands.md`),
with one change: real-work cases come first, so the fallback rate measures what matters.

1. **Record real-work cases.** For each language, add `app` cases that run `bridge`, `record`,
   `build`, `diff`, `gate`, `bench` and `fuzz` on a real unit, recorded from `v0.1.0` with the
   reason in `NORMALISERS.md`. The rate will rise; that is the true figure.
2. **The core loop for every language**: `build`, `diff`, `gate`, `bench`, `fuzz` (M9 Tasks 3
   and 4), then `record` and `refresh` for the remaining languages and options (Task 2).
3. **`mcp`** (Task 8). This also fixes the `doctor` and `setup` routes.
4. **`package`, `shadow`, `profile`** (Tasks 4 and 5).
5. **`app front-door`, `app wire`, `app lift`** (Task 6); `map` with ports; `--whole-app` for TS
   and C#.
6. **Edge-case declines** (section 3): handle each one or turn it into a stated error.
7. **Tests**: every Rust test gets a Mojo counterpart (Task 7), and the Mojo tests stop
   comparing against `tool/fallback/`, using the recording instead.
8. **Delete the Rust** (Task 9): `src/`, `tests/*.rs`, Cargo files, `tool/fallback/`,
   `fallback.mojo`, the cargo steps in hooks and CI. `test_no_rust.mojo` proves it.

The spec's done criterion stays: `app replay --build tool/build/mojo-anything` passes every case
with 0% fallback, the Mojo tests pass on Linux and macOS, and there are no `.rs` or `Cargo.toml`
files left.
