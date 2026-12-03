# Upstream port list: rust-anything since the fork point

What rust-anything changed after the snapshot mojo-anything was forked from, sorted into what applies to mojo-anything, what is Rust-only, and what is a new feature. Written 2026-12-03 from rust-anything `main` at `ed5795a` (2026-12-04).

**Fork point.** The repository has no record of it. Comparing file contents, `d9bdf12` ("add agents plugin marketplace and Codex plugin", 2026-11-21, version 2.1.0) shares the most files with mojo-anything's root commit (2,643 of 3,173), so it is the best candidate; `4d56a8a` is one file behind. This list covers the 720 commits after `d9bdf12`. If the real fork point is a commit or two earlier, a few items here are already in the fork.

**Counts.**
- applies to mojo-anything: **375** commits
- Rust-only: **36** commits (6 of them carry a behaviour the Mojo bridges need too)
- new features the fork does not have: **67** commits
- not code (docs, website, releases, sponsors, translations, dependency bumps): **242** commits, not listed

**How it was sorted, and what was not checked.** Each commit was sorted by its subject and the files it touches, compared with the fork's file set (`src/` modules the fork lacks, `src/` modules the fork rewrote for Mojo). That is a first pass: it was not checked commit by commit against the fork's code. Only the rows marked **Checked** were looked at in the fork. For every other row, read the upstream diff (`git show <sha>` in rust-anything) and confirm the fork still has the problem before porting. Files the fork rewrote for Mojo (`gate`, `bridge`, `harness*`, `codegen*`, `shadow`, `front_door`, `lift`, `package`, `doctor`, `setup`, `mcp`) are marked *adapt*: the fix is the idea, not the patch.

Commit ids are rust-anything's. The upstream clone used here is shallow (depth 1,000).

## Start with these

Correctness, safety and false-pass fixes, the ones I would do first. The first six were checked in the fork's code and the bug is still there.

- `e02dec8` fix(record): refuse to leave a secret in cases.jsonl (adapt: fork rewrote this area. Checked: fork has no secret check in `record`. Still applies.)
- `e09e59d` fix(fuzz): refuse to append kept cases holding environment secrets (adapt: fork rewrote this area. Checked: same for `fuzz`. Still applies.)
- `3e00795` fix(http): only two hex digits after % are an escape (Checked: `percent_decode` in `src/http.rs` uses `from_str_radix` on two chars, which accepts `+f`. Still applies.)
- `860d5e0` fix: ignore a timeout too large for a Duration instead of panicking (adapt: fork rewrote this area. Checked: `Duration::from_secs_f64` on user input in `src/process.rs:37`, `main.rs:816`, `harness.rs:1439`. Still applies.)
- `f6fad41` fix(fuzz): reject a --time too large for a Duration (adapt: fork rewrote this area. Checked: `--time` goes straight into `from_secs_f64` (`main.rs`, `mcp.rs:774`). Still applies.)
- `a0e43da` fix(record): never round 999 of 1000 lines up to 100% (Checked: `src/recording.rs:118` divides and rounds. Still applies.)
- `a72263a` fix: harden sandbox isolation, codegen FFI safety, path checks, and gate scanning (adapt: large mixed commit; read its diff and take what the fork has an equivalent of)
- `d948d7f` Close the false-pass paths found by an end-to-end verification audit (adapt: large mixed commit; read its diff and take what the fork has an equivalent of)
- `e38671a` Fix what a whole-repo state machine audit found (adapt: large mixed commit; read its diff and take what the fork has an equivalent of)
- `9a4abbe` fix(app): isolate PendingSnapshot staging per run and lock repo recording (two `app record` runs on one repo; fork has `app.rs` and the same snapshot swap)
- `7889d8f` fix(record): skip a byte order mark at the start of an inputs or known-diffs file (adapt: fork rewrote this area)
- `a5ae350` process: wake blocked drain readers
- `7a5a6d8` fix(walk): leave the port folder out of the original's source
- `8880268` fix(analyze): do not count the lines inside a block comment as code
- `0af195c` fix(codegen): escape marker-shaped plain objects in CJS codec ($object marker escaping also lives in the generated `index.cjs`; check mojo-node)
- `15ad3fc` fix(http): fail when fixed port is already in use or build exits before listening
- `fde377c` fix(http): stop the whole server when a wrapper started it
- `7195d9b` fix(gate): skip string and char literals when scanning for unsafe (adapt: fork rewrote this area)

## 1. Applies to mojo-anything

Priority: **high** is a correctness, data-loss, safety or false-pass fix (by subject; not all verified), medium is a behaviour fix or enhancement, low is wording, tests and refactors.

### 1.1 Analyze, risk flags and language plugins (106)

**High**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `10e623a` | 11-23 | keep every script block on its own lines |  |
| `26e8bed` | 11-23 | refuse a folder that does not exist |  |
| `cfd2ff3` | 11-23 | refuse a --lang the folder does not hold |  |
| `c93e9f9` | 11-29 | disable, enable on unsupported crates, --module, PowerShell help, windows-1252 mail, rules, Gemfile brace groups, distinct-case counts | adapt: fork rewrote this area |
| `8682757` | 11-29 | strip leading UTF-8 BOM when reading package.json |  |
| `23e5f19` | 11-28 | skip a byte order mark in the other manifest readers | adapt: fork rewrote this area |
| `8880268` | 11-28 | do not count the lines inside a block comment as code |  |
| `ddcaf55` | 11-28 | count the exports of a blocked or kept unit |  |
| `8e87559` | 11-29 | exclude =begin/=end block comments from LOC count |  |
| `66a9df0` | 11-29 | keep a method that reads the clock or the default locale |  |
| `d948d7f` | 11-29 | Close the false-pass paths found by an end-to-end verification audit | adapt: large mixed commit; read its diff and take what the fork has an equivalent of |
| `a72263a` | 11-29 | harden sandbox isolation, codegen FFI safety, path checks, and gate scanning | adapt: large mixed commit; read its diff and take what the fork has an equivalent of |
| `e38671a` | 12-01 | Fix what a whole-repo state machine audit found | adapt: large mixed commit; read its diff and take what the fork has an equivalent of |
| `b5b46a8` | 12-03 | C#: count DateTimeOffset.Now and UtcNow as reading the clock |  |
| `6038050` | 12-03 | Go: report range as unordered only over a map |  |
| `d434495` | 12-03 | Ruby: count Time.new as a clock read only with no arguments |  |
| `7e4793a` | 12-03 | Java: count Set.of, Map.of and the unordered collectors as a hash iteration order risk |  |
| `2da3deb` | 12-04 | PowerShell: count only [datetime]::Now, UtcNow and Today as clock reads |  |
| `c26399a` | 12-04 | TS/JS: count process.hrtime and crypto.randomInt as clock and randomness |  |
| `435948c` | 12-04 | C#: find clock and environment calls written with System in full |  |

**Medium**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `c5a4448` | 11-21 | whole-app: read declared deps from each plugin's discover(); one entry per library across spellings |  |
| `ce48b6f` | 11-21 | read `__all__` after a docstring or an import, and only when it is literal |  |
| `d070721` | 11-22 | a workspace import is not a leaf |  |
| `f60094c` | 11-21 | map names the missing path; a dotted Python import the crate table knows keeps its dotted name |  |
| `783390f` | 11-22 | judge bridgeable exports with the rules `bridge` applies | adapt: fork rewrote this area |
| `d1f3255` | 11-23 | keep an overload set in the original as one name, not two | adapt: fork rewrote this area |
| `098a8e5` | 11-23 | a /* inside a // comment is text |  |
| `e590835` | 11-24 | read the integer specifiers in any order |  |
| `a58373d` | 11-24 | name a wildcard as a wildcard, and keep refusing it |  |
| `be30541` | 11-24 | read a phpdoc type that contains a space |  |
| `d60e132` | 11-24 | read a YARD @param in either order |  |
| `da50ff7` | 11-24 | keep a C-style array parameter's dimensions |  |
| `d5588ec` | 11-23 | list distinct lines as a risk's samples |  |
| `758b6b1` | 11-24 | say why a primitive array cannot cross the Java wire |  |
| `5ba8abd` | 11-25 | resolve Node's file:///C:/ URLs against the project root on Windows |  |
| `2db7764` | 11-25 | name the sibling a unit imports | enhancement |
| `f02b74c` | 11-25 | say why a unit stays in the original | enhancement |
| `10586db` | 11-24 | map exported sentinel errors in wrapper, driver, and shadow | enhancement |
| `4478c30` | 11-24 | count lines of code the way gate does | adapt: fork rewrote this area |
| `86ebf32` | 11-24 | support covariant wildcards and projections in parameters | enhancement |
| `c6dbf07` | 11-25 | bridge ordered sets as arrays and refuse unordered Set with a reason | enhancement |
| `5485f16` | 11-25 | resolve project-defined exceptions in Ruby, Java, C# and PHP replays | adapt: fork rewrote this area |
| `fcbfb1c` | 11-25 | resolve sibling files before directory indexes |  |
| `a5bd6dc` | 11-26 | omit language and package order on empty folder and warn | adapt: fork rewrote this area |
| `64c22df` | 11-26 | use language-neutral risk guidance |  |
| `ea60fb1` | 11-27 | flag Intl, date parsing and URL/encoding APIs in TS units | enhancement |
| `b731b7f` | 11-27 | do not flag new Date(-1) as Date parsing |  |
| `2bc5260` | 11-27 | flag toLocaleString and its Date forms as Intl |  |
| `6617916` | 11-27 | flag Number.parseInt and Number.parseFloat as Number semantics |  |
| `086e4f3` | 11-27 | flag Python bitwise &=, \|=, ^= and >>= as Number semantics |  |
| `d492149` | 11-28 | flag TS/JS unary ~ and bitwise assignment operators as Number semantics |  |
| `e6dfeec` | 11-28 | analyze: resolve Python imports of a script's own sibling modules |  |
| `58b412f` | 11-28 | python: bridge pathlib.Path as a path, not as JSON | adapt: fork rewrote this area |
| `36c426e` | 11-28 | bridge: keep a function that reaches a class object through calls | adapt: fork rewrote this area |
| `83e9f97` | 11-28 | analyze --whole-app reads group(:test) do as a Gemfile group |  |
| `1051284` | 11-28 | classify inline Gemfile group options as dev dependencies |  |
| `b628ef2` | 11-28 | read install_requires from setup.cfg |  |
| `ad5121c` | 11-28 | exclude build-only and PrivateAssets=all packages from runtime deps |  |
| `14707f6` | 11-28 | say "no folder" when bridge, profile or go get a missing root | adapt: fork rewrote this area |
| `aa33266` | 11-28 | read a composer.json bin written as a string |  |
| `1423608` | 11-28 | read a .csproj's OutputType without case and without comments |  |
| `4b67ace` | 11-29 | read install_requires string literals from setup.py |  |
| `7314757` | 11-28 | say that profile and go take a folder when they get a file |  |
| `ae5f4df` | 11-29 | word the dynamic regex and dynamic code risks for every language |  |
| `a8eda7e` | 11-29 | answer import resolution from lookups built once per run |  |
| `81a99bf` | 11-29 | parse each imported file once per run, not once per importer | adapt: fork rewrote this area |
| `42c34da` | 11-29 | keep a function that reads a singleton or a static field, and its callers | adapt: fork rewrote this area |
| `7eb3bf3` | 11-29 | export the methods of a module that uses extend self | enhancement |
| `ada5ce0` | 11-30 | say when the folder holds another language's sources |  |
| `e075eb2` | 11-30 | keep a function that touches a top-level or object var |  |
| `5ae92bd` | 11-30 | Record and diff the arguments after a call and its standard output (TS/JS, Python, Ruby, Go, Java, Kotlin, PHP, C#) | adapt: fork rewrote this area |
| `2a1d9fe` | 11-30 | keep UInt and UInt64's range with a u64 port type | adapt: fork rewrote this area |
| `829cb53` | 11-30 | follow a call into another unit's helper for the state it reads | adapt: fork rewrote this area |
| `c4f2445` | 11-30 | bridge fixed-size array parameters and results like slices | enhancement |
| `05bc687` | 12-02 | flag Ruby /=, %=, **= and <<= operator assignments |  |
| `2ab6f48` | 12-01 | do not count Python % string formatting as modulo |  |
| `7a5a6d8` | 12-01 | leave the port folder out of the original's source |  |
| `8dc3bfe` | 12-01 | warn when a parameter is decoded inside the function | enhancement |
| `c024010` | 12-01 | ask nothing about Python dev tools no unit imports |  |
| `b381615` | 12-02 | carry value tuples as JSON arrays | enhancement |
| `1701089` | 12-02 | bridge public static methods of all-static classes (#1046) | enhancement |
| `8cf0ce2` | 12-01 | give accurate recording advice for permissive decoders | adapt: fork rewrote this area |
| `f69739a` | 12-02 | qualify clashing static method names across a unit | adapt: fork rewrote this area |
| `bd2bbc8` | 12-03 | match module_function symbols exactly |  |
| `fc86714` | 12-04 | one sentence and the fix when a folder lacks the language |  |
| `09a5435` | 12-03 | risk guide words division and number semantics for the unit's language |  |
| `c62935a` | 12-03 | no hash-order risk for a set tested where it is written |  |
| `ccba5fc` | 12-03 | Count shuffle and random picks from a collection as randomness |  |
| `da55039` | 12-03 | Kotlin: read hash-order risk from hash collection calls, match imports whole |  |
| `183f997` | 12-03 | Count PHP shuffle and random picks as randomness |  |
| `8ff51b9` | 12-03 | C#: count Directory.GetCurrentDirectory and Path.GetTempPath as reading the environment |  |
| `cc61c19` | 12-03 | Swift: count NSHomeDirectory, NSTemporaryDirectory, getenv and the home directory as reading the environment |  |
| `c33632e` | 12-03 | Java and Kotlin: count ThreadLocalRandom, SecureRandom and java.util.Random as randomness |  |
| `5ac3ce3` | 12-04 | C#: keep a method in C# when a default is not a literal |  |
| `0da1660` | 12-04 | C: count random, arc4random and the rand48 family as randomness |  |

**Low** (wording, tests, refactors): `a2b66fa` Plans say "1 file", "1 test file" and "1 package" instead of "1 files"; `d6f18b1` bridge bytes parameters and results as Vec<u8>; `2e23e6d` use singular wording for one excluded or compiled file; `8a3f7e3` pick singular or plural in unit parse-error, dependency and import notes; `b251c04` cover priority and unit_id; `b6928aa` cover unquote_go_string on errors.New literals; `025540c` cover plain_type, bare_array and literal_type; `0241083` cover strip_kw, jdk_set and package_name_in; `e0d1a86` cover is_java_identifier and file_jvm_name; `1036924` cover python.rs and mismatch.rs helpers, keep quoted keys in without_indices; `5c3ed0b` keep a method that touches a static mutable field, read or written through the class name

### 1.2 Whole apps: `app`, HTTP, front door, lift, effects, shadow (69)

**High**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `3e00795` | 11-24 | only two hex digits after % are an escape | Checked: `percent_decode` in `src/http.rs` uses `from_str_radix` on two chars, which accepts `+f`. Still applies. |
| `15ad3fc` | 11-24 | fail when fixed port is already in use or build exits before listening |  |
| `652f322` | 11-25 | reject zero timeout in app record and replay | adapt: fork rewrote this area |
| `4a43b09` | 11-25 | avoid IPv6 port collisions in free_port and retry ephemeral port races |  |
| `87d21a3` | 11-26 | refuse a --ready value that is not METHOD /path before starting |  |
| `9d726d9` | 11-26 | name --ready when --no-http refuses a server setting |  |
| `7889d8f` | 11-29 | skip a byte order mark at the start of an inputs or known-diffs file | adapt: fork rewrote this area |
| `9a4abbe` | 12-01 | isolate PendingSnapshot staging per run and lock repo recording | two `app record` runs on one repo; fork has `app.rs` and the same snapshot swap |
| `d355db7` | 12-01 | redact the case folder where a program escapes its backslashes |  |
| `456a93d` | 12-01 | keep the recording lock out of git status | adapt: fork rewrote this area |
| `a5ae350` | 12-02 | process: wake blocked drain readers |  |
| `abd00a8` | 12-02 | refuse a --normalize pattern that matches the empty string |  |
| `776c42f` | 12-03 | refuse an HTTP case whose two recording runs share nothing of the body |  |

**Medium**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `528920e` | 11-21 | go, enable/disable, report and one shared build cache | adapt: fork rewrote this area |
| `3f99b7d` | 11-22 | record a float subclass as its float value | adapt: fork rewrote this area |
| `7a5e113` | 11-23 | hint to run bridge first when disable, report or shadow get a missing folder | adapt: fork rewrote this area |
| `6c6cd00` | 11-23 | join example commands wrapped with a trailing backslash |  |
| `dd42fff` | 11-24 | run --db-reset and --db-dump in the case's folder | adapt: fork rewrote this area |
| `f5806b1` | 11-24 | find a server that listens only on ::1 |  |
| `fde377c` | 11-24 | stop the whole server when a wrapper started it |  |
| `732fbd9` | 11-24 | remove the cases a re-recording no longer writes |  |
| `25ac5d8` | 11-25 | keep the saved effects a run does not name |  |
| `6583a9b` | 11-25 | support canned HTTP sink responses via --effect-response | enhancement |
| `a1908af` | 11-25 | support binary request bodies and curl -F multipart uploads | enhancement |
| `7a2ba09` | 11-25 | spread traps round-robin across base cases | enhancement |
| `c41993c` | 11-25 | let a server wait be set, not fixed at 60s | enhancement |
| `0d2968f` | 11-25 | allow dropping saved server mode and clearing args/fresh | adapt: fork rewrote this area |
| `3c90177` | 11-26 | wait for a readiness request, not just an open port | enhancement |
| `d511c58` | 11-26 | keep an HTTP input that repeats an earlier request |  |
| `0f466e1` | 11-27 | do not keep a separator two random values share |  |
| `3bf4db6` | 11-27 | write removed paths with forward slashes on Windows |  |
| `ea32913` | 11-27 | record --db-dump output with \n line endings |  |
| `b359ff2` | 11-28 | http: pick the retry port when the test asks for it |  |
| `d212673` | 11-28 | pair written files by their normalized names | adapt: fork rewrote this area |
| `cd73a07` | 11-28 | let two Python units link into one binary | adapt: fork rewrote this area |
| `38253aa` | 11-29 | app record no-args summary, app replay --port on CLIs, setup --remove wording, inputs remove field | adapt: fork rewrote this area |
| `e79bb73` | 11-28 | do not call a read of a host path an asset | adapt: fork rewrote this area |
| `e970e21` | 11-28 | ignore the cases test when the recording needs a reset | adapt: fork rewrote this area |
| `5588cf2` | 11-28 | keep helper modules when units/mod.rs is rewritten | adapt: fork rewrote this area |
| `6cdc1df` | 11-29 | include repository folder in rules and map hints |  |
| `906aac1` | 11-29 | put the keyword arguments in the Python shadow's mismatch reports | adapt: fork rewrote this area |
| `a12368b` | 11-29 | find the Ruby extension from a shadow written with --out | adapt: fork rewrote this area |
| `b9a9df5` | 12-01 | a free-text first argument is not a subcommand | adapt: fork rewrote this area |
| `4c0d20b` | 12-01 | leave cases a normalizer rewrote across lines to replay | adapt: fork rewrote this area |
| `efdd933` | 12-01 | warn when every recorded case failed the same way |  |
| `5c9fc74` | 12-01 | name the --inputs lines that repeat an earlier case |  |
| `52c3e6b` | 12-01 | refresh a lifted app's trycmd skips on record | adapt: fork rewrote this area |
| `26909a6` | 12-01 | quote paths in suggested commands | adapt: fork rewrote this area |
| `e0d116c` | 12-01 | preserve edited trycmd tests when re-recording | adapt: fork rewrote this area |
| `a7cc450` | 12-02 | allow --command override and report dropped words | adapt: fork rewrote this area |
| `24c9cfe` | 12-02 | explain when front-door finds no library exports | adapt: fork rewrote this area |
| `92e9e6c` | 12-03 | point to manual wrappers when shadow is unavailable | adapt: fork rewrote this area |
| `209dd6d` | 12-03 | a port probe never listens |  |
| `5d97aaf` | 12-03 | name kept functions in the PHP, Swift and C cut-over advice (#1198) | adapt: fork rewrote this area |
| `bc150d6` | 12-03 | Say no folder for a missing folder in app, spec, map and obligations | adapt: fork rewrote this area |
| `c1cf84f` | 12-04 | Say no folder, or no rust-anything.json, for a missing crate in every crate command | adapt: say "mojo-anything.json" for rust-anything.json |

**Low** (wording, tests, refactors): `599189a` cover shell_quote; `6b588c3` cover encode_base64 and decode_base64; `7853b9b` cover percent_encode, infer_mime and escape_param; `2ecce12` cover strip_http_scheme, request_path and glob_match; `5445ee4` cover float_width and compare_floats; `e092946` cover split_form_segments and unquote_form_value; `899dba6` count a one-byte binary body in the singular; `ccaf4a6` assert descendants actually exit after cleanup (#1121); `adb792a` app record: one case is written, and earlier cases only when there were some; `ddd0893` one snapshot swap, and both paths when it cannot roll back; `c43bbe1` app record: say what it shows for one skipped curl example; `9de09df` cover infer_content_type and status_reason; `5e58fe2` the snapshot swap hands the previous folder back

### 1.3 Record, replay, diff, fuzz (52)

**High**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `860d5e0` | 11-23 | ignore a timeout too large for a Duration instead of panicking | adapt: fork rewrote this area. Checked: `Duration::from_secs_f64` on user input in `src/process.rs:37`, `main.rs:816`, `harness.rs:1439`. Still applies. |
| `a0e43da` | 11-23 | never round 999 of 1000 lines up to 100% | Checked: `src/recording.rs:118` divides and rounds. Still applies. |
| `58439b6` | 11-25 | refuse --count 0 when there are no other cases to record | adapt: fork rewrote this area |
| `85f57a1` | 11-28 | record --pin-clock: name the language and bridge in words |  |
| `e02dec8` | 11-28 | refuse to leave a secret in cases.jsonl | adapt: fork rewrote this area. Checked: fork has no secret check in `record`. Still applies. |
| `e09e59d` | 11-28 | refuse to append kept cases holding environment secrets | adapt: fork rewrote this area. Checked: same for `fuzz`. Still applies. |
| `e788461` | 11-29 | refuse a class input line without a ctor and calls of the right shape | adapt: fork rewrote this area |
| `0af195c` | 11-30 | escape marker-shaped plain objects in CJS codec | $object marker escaping also lives in the generated `index.cjs`; check mojo-node |
| `27b810c` | 12-01 | isolate raw call capture and per-run input files | adapt: fork rewrote this area |
| `f1596dd` | 12-02 | refuse a known-diffs file that is not UTF-8 by name |  |

**Medium**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `8781dbe` | 11-22 | key a case the same way whichever runtime ordered its object keys |  |
| `7b9f7e9` | 11-22 | keep `--from-tests` calls that pass arguments by keyword | adapt: fork rewrote this area |
| `8a675e1` | 11-22 | capture `--from-tests` arguments with the codec `record` uses |  |
| `d341cff` | 11-23 | raise the original's own exception classes | enhancement |
| `ab77412` | 11-24 | pass --experimental-strip-types to Node 22.6 to 22.17 | adapt: fork rewrote this area |
| `3bcd077` | 11-25 | save --ignore-key-order for gate, enable and report | enhancement |
| `8718e86` | 11-25 | leave functions that do not match out of the verdict | adapt: fork rewrote this area |
| `042b7d2` | 11-25 | report missing tools on PATH with doctor install guidance | adapt: fork rewrote this area |
| `3040cf3` | 11-25 | say to record first when --partial or --only finds no cases.jsonl | adapt: fork rewrote this area |
| `e7ff332` | 11-25 | check built library before running diff, bench and fuzz | adapt: fork rewrote this area |
| `02ae46f` | 11-26 | validate args and fn in record --inputs and list exports on unknown fn | adapt: fork rewrote this area |
| `e6bf4b6` | 11-27 | report TS/JS coverage on Windows |  |
| `5a57fc8` | 11-27 | use CLASSPATH for a Java unit's outside classes | adapt: fork rewrote this area |
| `e7c57bf` | 11-28 | record: pass None to a required Python parameter, never leave it out | adapt: fork rewrote this area |
| `1336c86` | 11-28 | record: reject kwargs on a TS/JS unit instead of dropping them | adapt: fork rewrote this area |
| `ee81dd4` | 11-28 | reject non-object kwargs in --inputs for Python and Ruby | adapt: fork rewrote this area |
| `3a76992` | 11-29 | say what a kept function or a class-only unit does have | adapt: fork rewrote this area |
| `4face54` | 11-30 | put cases.jsonl back after an interrupted fuzz round | fork already restores `cases.jsonl` through a `Restore` guard; check it on Ctrl-C |
| `b51b761` | 12-01 | say C units need fork instead of failing in the driver on Windows | adapt: fork rewrote this area |
| `6c83512` | 12-01 | let one known-diffs entry accept every copy of a case |  |
| `4d6113d` | 12-01 | measure how much of a Python original the cases run | enhancement |
| `a45b312` | 12-01 | take each round's inputs from a --generator command | enhancement |
| `25d2260` | 12-02 | sample the whole run instead of keeping the first calls |  |
| `74d4ecc` | 12-02 | --messages compares error messages, not only classes | enhancement |
| `8e83f5b` | 12-02 | deduplicate, reuse file handle, and cap capture size | adapt: fork rewrote this area |
| `10d380c` | 12-02 | accept every Python int beyond i64 with one entry | adapt: fork rewrote this area |
| `ca5ae04` | 12-02 | count a known-diffs entry the held-out draws use as used | adapt: fork rewrote this area |
| `51cf8a4` | 12-02 | fail an empty generator with command and seed (#1204) |  |
| `7369769` | 12-03 | compare by whole seconds when the library is dated on one, as on drvfs | adapt: fork rewrote this area |
| `4e00fcc` | 12-03 | pass javac its sources in an argument file, so Windows' command line limit isn't hit | adapt: fork rewrote this area |

**Low** (wording, tests, refactors): `75d18c0` cover spans() runs and gaps; `b6d4614` cover c_literal; `c87b142` cover local_module_version; `fa8f1ca` use singular wording in error cases check for one function; `f870af9` cover intify and split_keyword_only; `336f9f2` cover package and native_file; `fd0bc79` cover missing_classes and java_files; `33f0dc4` bench: say 'function' and 'this function' for a one-function unit; `ebc9ffa` count a one-line unit's line in the singular; `a02c25c` count one more file in the singular; `e4ab55e` singular bench advice for one slower or tying function; `5840b2a` add end-to-end fuzz and record --pin-clock tests for Python (#1060, #1061)

### 1.4 Gate, profile, report, map (31)

**High**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `10867ca` | 11-24 | refuse a file instead of printing an empty map |  |
| `75b4715` | 11-24 | profile a node command on a Node that refuses NODE_OPTIONS | adapt: fork rewrote this area |
| `7195d9b` | 11-26 | skip string and char literals when scanning for unsafe | adapt: fork rewrote this area |
| `22e2a3e` | 12-03 | gate: refuse --held-out-seed with --held-out-cases 0, say off once | adapt: fork rewrote this area |

**Medium**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `dbf98af` | 11-22 | name a status that exists, and explain an empty Start here |  |
| `b9b7158` | 11-22 | name a crate folder whose manifest does not parse, and keep covering its unit |  |
| `8dd932c` | 11-22 | keep the file's other classes in the original; let generated Python bindings take many arguments | adapt: fork rewrote this area |
| `7fc6a4b` | 11-23 | say no unit was found in an empty map |  |
| `ac39b45` | 11-23 | leave out the Risk guide when no unit has a risk |  |
| `0b00d67` | 11-24 | leave a file's top level out of What to port |  |
| `12ef17d` | 11-26 | use human-readable labels for Kind and Status in user-facing messages | adapt: fork rewrote this area |
| `11d5e3d` | 11-26 | count units, not crates, in the headline |  |
| `06f0d4e` | 11-26 | gate: leave recorded error text out of the literals check | adapt: fork rewrote this area |
| `e6c5f4d` | 11-27 | align check details to the longest check name | adapt: fork rewrote this area |
| `dd9cfb6` | 11-27 | line up a failed check's extra lines with its detail | adapt: fork rewrote this area |
| `02b7453` | 11-27 | keep JFR's startup banner off a Java workload's stdout |  |
| `de5111d` | 11-27 | name an unreadable crate folder with / on Windows |  |
| `5ff7b62` | 11-27 | profile: keep every JVM's recording on Java |  |
| `eb3ad73` | 11-28 | map --json names a C ABI port "c-abi", not "cabi" |  |
| `a8b4fab` | 11-28 | run only the checks that apply to a lifted unit | adapt: fork rewrote this area |
| `c47e6d4` | 11-28 | mark never-recorded ports as not recorded instead of unchanged |  |
| `6c174e1` | 11-29 | normalize empty repo_pct and total_ms to non-negative zero |  |
| `4ff6c55` | 11-29 | omit empty table and What to port heading when nothing is hot |  |
| `636b5a1` | 11-29 | give the size and fmt advice once, in the fix line | adapt: fork rewrote this area |
| `80f39c5` | 12-02 | judge a path dependency's includes and #[path] modules from its own crate | adapt: fork rewrote this area |

**Low** (wording, tests, refactors): `516ef8a` say one line, one unit; `fc53a0e` use singular count for 1 line and 1 hot function; `e9dc3ab` say "1 place" for one stub in the ported check; `056c904` port map: singular wording for one changed upstream unit; `6d46037` report zero and one unsafe use clearly; `5e35451` let a size decision with an ADR allow one unit a larger port

### 1.5 Bridge and generated bindings (30)

**High**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `2765ef5` | 11-26 | refuse an --as-json name that no export declares | adapt: fork rewrote this area |
| `b3c95a2` | 11-26 | give ports an exact UTF-16 slice for substrings JS hands back | adapt: fork rewrote this area |
| `efbed7a` | 11-29 | indent each prepend block of the Ruby shadow module consistently | adapt: fork rewrote this area |
| `d880b5b` | 11-29 | refuse two exports that become the same Rust name | adapt: fork rewrote this area |
| `c61d041` | 12-03 | write a lone surrogate as a $utf16 marker so record, diff and gate can read it | adapt: fork rewrote this area |

**Medium**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `90e8c16` | 11-24 | type integer defaults for Python float parameters | adapt: fork rewrote this area |
| `5021a4c` | 11-24 | scaffold uint64, uint and uintptr as unsigned port types | adapt: fork rewrote this area |
| `ab38e95` | 11-25 | java: share one exception lookup across JSON, typed, and wire paths | adapt: fork rewrote this area |
| `0e391cf` | 11-25 | share ensure_batch_support across bridge, add_batches, and refresh | adapt: fork rewrote this area |
| `2c26ac9` | 11-25 | avoid redundant closure for zero-arg fallible exports | adapt: fork rewrote this area |
| `fdf87d2` | 11-25 | list the functions and parameters a --batch spec can name | adapt: fork rewrote this area |
| `d25e829` | 11-25 | refuse a --keep name that is not an export of the unit |  |
| `78b97fd` | 11-25 | say what to do next when the crate folder already holds a port | adapt: fork rewrote this area |
| `9a62f69` | 11-26 | accept --as-json for a type parameter its constraint resolved | adapt: fork rewrote this area |
| `9c9e932` | 11-26 | count overload type parameters for --as-json | adapt: fork rewrote this area |
| `8807d9b` | 11-26 | answer None as the source's declared null or undefined | adapt: fork rewrote this area |
| `5913c16` | 11-27 | Bindings: an omitted optional argument reaches the port as None on the JSON path | adapt: fork rewrote this area |
| `186279e` | 11-28 | read a port's imported type names with their paths | adapt: fork rewrote this area |
| `7bfd214` | 11-28 | write a relative root for a crate inside its repository | adapt: fork rewrote this area |
| `a13cd01` | 11-28 | read a port's imported PathBuf with its path | adapt: fork rewrote this area |
| `e0eff51` | 11-29 | look types up by name when checking for function members | adapt: fork rewrote this area |
| `12deda9` | 11-29 | Fix main: tests broken by the last round of merges | adapt: fork rewrote this area |
| `f7fb5aa` | 11-29 | look aliases up by name instead of scanning them | adapt: fork rewrote this area |
| `499a22d` | 11-30 | make the $object marker escaper linear in nesting depth | same: linear-time marker escaper; check `index.cjs` on deep objects |
| `5373e62` | 12-03 | Java: import concrete collections and primitive optionals in the wrapper | adapt: fork rewrote this area |

**Low** (wording, tests, refactors): `2bf6fa9` add unit tests for c_decl, pointee, and inner in codegen_c; `aa0e320` add unit tests for java_native_class, arg_expr and out_expr; `939d541` cover camel_case, indent and dedent; `79e2252` cover balanced, split_top and rust_ident; `d317e58` count the walk steps instead of timing them

### 1.6 MCP server, CLI wording and checks, setup, doctor, processes (62)

**High**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `f6fad41` | 11-23 | reject a --time too large for a Duration | adapt: fork rewrote this area. Checked: `--time` goes straight into `from_secs_f64` (`main.rs`, `mcp.rs:774`). Still applies. |
| `b262946` | 11-23 | refuse --write together with --json |  |
| `2acd008` | 11-25 | accept a negative --float-tolerance so the range check can refuse it |  |
| `765ed7a` | 11-27 | refuse a string argument that is not a string | adapt: fork rewrote this area |
| `682438e` | 11-26 | refuse a bridge or app_wire unit, or a bridge name, that is not a string | adapt: fork rewrote this area |
| `4815383` | 11-26 | refuse an optional path that is not a string instead of dropping it | adapt: fork rewrote this area |
| `32ddbd2` | 11-26 | package refuses a name, version, fallback or original that is not a string | adapt: fork rewrote this area |
| `df89ab7` | 11-26 | app_replay and app_drift refuse a build or case that is not a string | adapt: fork rewrote this area |
| `a41fecf` | 11-27 | run on an 8 MB stack so the debug build works on Windows |  |
| `74892b0` | 11-29 | count all failed cases instead of truncated mismatches |  |
| `3f46e0f` | 11-28 | refuse a list argument that is not an array of strings | adapt: fork rewrote this area |
| `9372a27` | 11-28 | refuse a string argument that is not a string in go, record and diff | adapt: fork rewrote this area |
| `8009776` | 11-29 | classify a bad kind, profile, keep, lang or timeout as invalid_arguments | adapt: fork rewrote this area |
| `4df5aa4` | 12-03 | app record: say a later record keeps the saved --timeout | adapt: fork rewrote this area |

**Medium**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `b657b9d` | 11-23 | check that PHP has the FFI extension | adapt: fork rewrote this area |
| `f7cec28` | 11-24 | tell diff to run bridge first on a missing folder (#300) |  |
| `ff3c7d2` | 11-25 | strip front matter with CRLF line endings in prompts |  |
| `7f35f4d` | 11-25 | reject invalid kind, profile and keep values instead of defaulting | adapt: fork rewrote this area |
| `b56d596` | 11-25 | match Windows .exe lookup and resolve relative PATH entries against child cwd |  |
| `2346e95` | 11-25 | reject invalid or out-of-range numeric arguments instead of defaulting | adapt: fork rewrote this area |
| `f8c960f` | 11-25 | classify missing-tool errors in structured failure output | enhancement |
| `881a3d0` | 11-25 | reject non-boolean values for boolean tool arguments | adapt: fork rewrote this area |
| `4c32521` | 11-26 | accept negative --time values and name the valid range |  |
| `42ad335` | 11-26 | name the range and the value for a negative fuzz time | adapt: fork rewrote this area |
| `6d46797` | 11-26 | validate float tolerance before reading the crate |  |
| `f828ec6` | 11-26 | validate the device before saving settings |  |
| `a8e3587` | 11-26 | name a required path that is not a string instead of calling it missing | adapt: fork rewrote this area |
| `0112e76` | 11-27 | setup works through npx; gate GitHub Action | adapt: fork rewrote this area |
| `a63c244` | 11-28 | mcp: name every supported language in the initialize instructions | adapt: fork rewrote this area |
| `864927f` | 11-28 | name what package's file count counts |  |
| `6696bce` | 11-29 | clarify when to skip shadow | adapt: fork rewrote this area |
| `87ce681` | 11-29 | omit overall speed line when nothing can be compared |  |
| `dc4c36d` | 11-29 | check diff's float_tolerance before it builds or replays | adapt: fork rewrote this area |
| `485340d` | 11-29 | read record's device before the test capture | adapt: fork rewrote this area |
| `e4eb2ac` | 11-29 | set an agent up once when --agent names it twice | adapt: fork rewrote this area |
| `5163ed8` | 11-29 | say so when a run has no fresh cases instead of printing 0/0 |  |
| `22c28d1` | 11-29 | do not ask for a restart when setup changed nothing | adapt: fork rewrote this area |
| `3d147f9` | 11-29 | put brew-installed node, python3 and java on PATH in the macOS fix | adapt: fork rewrote this area |
| `596c2f8` | 12-02 | install new-app.md and serve it over MCP | adapt: fork rewrote this area |
| `7a48b30` | 12-02 | answer initialize with a supported protocolVersion | adapt: fork rewrote this area |
| `9d1e840` | 12-02 | mcp prompts: list every language file, report an unknown prompt name first |  |
| `682669e` | 12-02 | app record needs --allow-large-tolerance above 1e-6 | adapt: fork rewrote this area |
| `603d6f1` | 12-03 | doctor: an ok verdict in --json, and name the failed required checks | adapt: fork rewrote this area |
| `6d9d2e7` | 12-03 | explain the language scope of as-json | adapt: fork rewrote this area |
| `71a0e42` | 12-03 | say when a pub fn is not an export, and keep its Rust name in Python and Ruby | adapt: fork rewrote this area |
| `6a869e1` | 12-03 | package: accept -o for --out |  |
| `d751fe3` | 12-03 | fuzz: say how many mismatches it left out of the list |  |
| `052de43` | 12-03 | map: say --check also fails on a recording that cannot be trusted |  |
| `65deac5` | 12-03 | serve protocol revision 2026-07-28 without initialize | enhancement |
| `b5743ac` | 12-04 | print usage errors as JSON on stdout under --json |  |
| `97c58ce` | 12-04 | new: name the app's folder in the spec approve step |  |
| `01c48e9` | 12-04 | app front-door: name the root command when no command was recorded |  |
| `0056a05` | 12-04 | setup: say "would add", "would update" and "would remove" in a dry run | adapt: fork rewrote this area |

**Low** (wording, tests, refactors): `4fbcdb1` say one case, one export; `0dd1f90` print "1 case" instead of "1 cases" in app drift; `f2506f7` pick singular or plural in fuzz --keep message; `f1dad39` pick singular or plural in timed-out inputs message; `cc8c60f` pick singular or plural in record --from-tests message; `226bc38` count a single trap in the singular; `5e32814` compare the sandbox environment by variable, never print it; `05faf51` accept both selftest wordings for Go; `f65b120` build the test targets on Windows

### 1.7 Tests and other (25)

**High**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `76f029e` | 11-25 | refuse a --version that is not MAJOR.MINOR.PATCH | adapt: fork rewrote this area |
| `c7fd6fd` | 11-27 | refuse --bin, --original and misplaced --fallback on unit crates | adapt: fork rewrote this area |

**Medium**

| Commit | Date | Change | Note |
| --- | --- | --- | --- |
| `c969f74` | 11-22 | a scoped npm name is validated per segment | adapt: fork rewrote this area |
| `5b77ef9` | 11-26 | Give the never-ready server test 5s to start listening, so slow macOS runners pass |  |
| `b2cadda` | 11-26 | Give the never-ready server test 20s, since macOS runners take longer than 5s to start it |  |
| `c492e23` | 11-27 | Skip the host name lookup in the never-ready test server, which stalls on macOS runners |  |

**Low** (wording, tests, refactors): `0a48cd6` skip extension tests on Ruby 2 as the recording test does; `44c083b` pin the messages for a busy port and a build that exits; `4884d6a` add end-to-end report test on a built crate; `442cdbe` add end-to-end Python and Node workload tests; `fb019b0` check a forked server is gone after record; `658e070` check the second recording starts a fresh server; `3bb5732` cover --time -1, --time=-1 and --time NaN; `1432758` check the server is gone after app replay too; `9e1ff2f` mark the stand-in libraries as built; `692cc2f` mark stand-in crates as built for loop and recording tests; `5e52192` a --ready request that never answers 2xx fails and stops the server; `3681a66` cover pending and api_unit; `29f36e7` import the shadow module by a relative path; `e0c3d97` compare enable's paths without the \\?\ prefix; `8fb605d` tests: give fixed-port tests ports outside the ephemeral range; `a66c22b` fail when a run writes into the committed fixture; `df48b6a` take fixed ports from common::fixed_port() in three tests; `448e805` check cli-help.json against every command's --help, and regenerate it; `02858e8` stop the HTTP front door with SIGTERM so its original stops too (#1242)

## 2. Rust-only

Not applicable: the fork has no Rust ports, no napi-rs, PyO3, wasm-bindgen, magnus or JNI bridges, no Android, and no `crates.toml`. Listed so nothing is lost; nothing to port.

**Rust-only code with a behaviour the Mojo bridges may also need.** Check that the Mojo wrapper (`codegen_mojo_py`, `codegen_mojo_node`) does the same thing:

- `d21bfdc` fix(pyo3): bind an optional list parameter as Option<Bound>
- `61d2b86` fix(pyo3): take a dataclass argument as its class name and fields
- `dc74469` fix(pyo3): raise original classes whose constructor wants more than text
- `2693a7d` fix(pyo3): tell an explicit None from an omitted argument with a non-None default
- `cca7687` fix(pyo3): refuse a lone surrogate in a str parameter by name
- `cb4e72c` fix(pyo3): raise one subclass per original class and make its errors pickle

**Rust-only, no equivalent needed:**

- `688baa2` name an old Ruby and doctor's fix when rb-sys has no stable API
- `b7067e6` map the Python service stack in crates.toml
- `7f0a4c1` read the front door's RUN list the way rustfmt leaves it
- `cdb2272` keep NaN and the infinities when a float crosses untyped
- `134a561` pin the wire length buffer so Bun sees the arguments
- `1ec17d1` escape every reserved Rust keyword in generated names
- `6a81692` write the generated crate README for the unit's language
- `c51283f` check adb, which android recording needs
- `5fe6bfa` validate --name and ensure derived crate names are Cargo-valid
- `d1d3617` gate unix-only PID_SERVER with #[cfg(unix)] for Windows clippy
- `e95a308` refuse --kind napi/wasm for units that are not TS/JS
- `17096b8` add unit tests for needs_android_sdk in harness_kotlin
- `d1c860f` say "1 LOAD segment is" for one misaligned segment
- `45c2fcb` keep the raw identifier of a keyword-named parameter
- `0de72e7` doctor: check Android build-tools (d8 and android.jar)
- `8776dd4` name the profile in the non-JVM error
- `919cb4a` start the clippy detail at the error, not at the build summary
- `ea91683` add serde to a napi crate only when it gets src/js.rs
- `6f05c77` list ported classes in the README and drop empty headings
- `0e7c2d9` call the Ruby bridge magnus, not Fiddle
- `9fdcd3e` support lone surrogates via $utf16 in PyO3 bindings and driver
- `542ccea` keep a non-code-unit $utf16 list a plain dict
- `0e6bf08` qualify the generated registrations so a crate can share its export's name
- `0f7cc83` build Python shadow enc from DRIVER_PY
- `e12a41a` make the generated pyconv pass clippy 1.98
- `b071d87` restore the cdylib crate type on refresh
- `0c4aa08` explain a napi build that finds no libnode.dll
- `ffd6819` convert results while freeing them and drop hidden copies on arguments
- `0fc5bcf` skip from cargo test only the cases a line-spanning normalizer folded across lines
- `8794d33` import magnus Object and method only for batch crates

## 3. New features the fork does not have

### `go`, `enable`/`disable`, `report` cards, shared build cache (28 commits)

*For mojo-anything:* Large. The fork has no `go`, `enable`/`disable`, `card` or `cache` module. The idea (switch a port on only if it is not slower, keep a slower one off) fits Mojo; the code is tied to cargo and napi builds.

- `5748435` 11-22 go keeps a slower port off; real agent runs on Python and TS; translations and website pages
- `8f2cfa4` 11-23 switch a wasm port on through its wrapper
- `051f58e` 11-22 judge hot functions with the rules `bridge` applies, so `go` skips what it keeps in JS
- `0a6cbac` 11-23 print a value that rounds up in the next unit
- `c3b766f` 11-23 say when the time goes to child processes, not code
- `574995b` 11-23 print a size that rounds up in the next unit
- `e943543` 11-24 say how much slower, not "1.0x slower"
- `8cc8a95` 11-23 never print a non-zero fallback rate as 0.0% or a partial one as 100.0%
- `b772e94` 11-24 take --resolve-from like bench and fuzz
- `466a3cc` 11-24 add --only and --partial to switch on matching functions
- `e1ede2a` 11-24 call a slower port slower in the label and tables
- `e03965a` 11-25 list available exports when --only names unknown exports
- `1670db1` 11-25 reject --min-ms 0
- `50a82fe` 11-26 name missing resolve_from path on bench and report
- `342a3c5` 11-26 report missing folder and clarify dry-run and force output
- `8007dc7` 11-26 validate --rounds >= 1 and require --agent
- `83e1a7b` 11-26 format slower and faster speedups with speed_phrase
- `0f03eb8` 11-27 pick singular or plural in unknown export and requested function messages
- `7395c7a` 11-27 pick singular or plural in differences and case count
- `63acbc3` 11-27 pick singular or plural in progress messages
- `d3f7b6f` 11-28 cover report helper edge cases
- `f955ea8` 11-28 cover line_starts and find_block
- `708dacd` 11-29 count one recorded case in the singular
- `f3cdb82` 11-29 explain when a profile finds no hot functions
- `df73da0` 11-29 do not say "switched off" for a unit enable cannot switch
- `88fda9f` 11-29 drop the last owner's build when a crate takes over a package name
- `4dd1817` 11-30 count a single recorded case in the report table
- `440f853` 12-02 limit --lang in profile/go help and use caller name in errors

### PHP and C# bridging (5 commits)

*For mojo-anything:* The fork has the PHP and C# language plugins and refuses them at the Mojo bridge. Needs a Mojo FFI path first.

- `5688b24` 11-22 bridge PHP and C# units; go takes the root as its first argument
- `cffc643` 11-24 csharp: allow nested (+) exception type names in generated ports
- `ebe6bf8` 11-26 add unit tests for qualified() in PHP and C# wrappers
- `88ef891` 11-28 cover harness sources
- `03e5422` 11-28 cover project_types

### PowerShell units (5 commits)

*For mojo-anything:* No fork equivalent; needs a Mojo bridge for PowerShell first.

- `b033074` 11-23 bridge, record, diff, gate and enable PowerShell units
- `b53bbe0` 11-27 add unit tests for wrapper and targets in codegen_powershell
- `d640c4c` 11-28 cover local_path
- `9eb7685` 11-28 cover harness files
- `3a5475c` 12-04 PowerShell: keep [decimal] and [uint64] parameters in PowerShell

### Sandbox (`record --sandbox`, `fuzz --sandbox`), audit log, `selftest` (5 commits)

*For mojo-anything:* Useful: running the original in a sandbox and `selftest` (planting wrong ports to check `gate` refuses them) bear on the fork's false-pass pitfalls.

- `7ab3a5b` 11-28 record --sandbox, and an audit log of every switch, wire, lift and gate
- `7614515` 11-29 use singular unit in lift log summary
- `feb31df` 11-29 say a unit was already on when enable changes nothing
- `8135461` 11-29 Add `selftest`: plant wrong ports and tampered recordings, and check the verifier refuses each
- `f0bc564` 11-30 run the original in the sandbox with --sandbox

### `app drift`, `app shadow`, first-difference/grouped/redacted mismatches (4 commits)

*For mojo-anything:* Useful for Mojo: `diff` that says where a mismatch first differs and groups repeats does not depend on Rust.

- `c1f4a53` 11-25 Add first-difference, grouped and redacted mismatches, app shadow, app drift, gate cheat guard and port rules
- `cf7bed8` 11-27 cover the drift report
- `442e4d4` 12-03 app drift: list an edited, skipped or removed recording apart from upstream changes
- `743f3bb` 12-04 drift: keep the Arguments line one code span when an argument holds a backtick

### Effects: SMTP raw MIME, HTTP sink responses (3 commits)

- `8c63749` 11-24 record SMTP emails as parsed MIME parts with --effects smtp-raw
- `c6e679c` 11-30 count a one-byte attachment in the singular
- `e98cf5a` 11-30 decode the common email charsets, not only three

### Skill evals, language guides, `bridge --end-state` (3 commits)

- `da957a1` 11-25 Check the skill against the CLI and add an A/B skill eval
- `5cc9fbc` 11-26 Skill eval follow-up: absolute --bin, honest averages, check digits in command names
- `3c96b0d` 11-27 Lessons from other porting skills: end state, reviewer report, language guides, evals, skills over MCP

### Swift units (3 commits)

*For mojo-anything:* No fork equivalent; Swift can call C, so the C ABI path may be a start.

- `ffcdff7` 11-28 Swift: analyze, bridge, record, diff and gate for top-level functions
- `0e0ff4d` 12-02 time Swift units in bench
- `40a773a` 12-04 Swift: count Set<T>, Dictionary<K, V> and Set(...) calls as hash order

### Stable `--json` schemas and saved results (2 commits)

- `4c809cc` 11-29 steadier --json for tools (schema, time, port version, saved results, errors as JSON)
- `cebb996` 12-04 advertise all 16 JSON schemas

### Held-out check on fresh and perturbed inputs (`gate`) (2 commits)

*For mojo-anything:* Useful: a check on inputs the recording never saw is the fork's "recording is only as representative as its flags" problem.

- `2c836e8` 11-30 held-out check on fresh and perturbed inputs
- `3d71811` 12-01 run the held-out check on Python PyO3 ports

### Obligation registry that blocks `app lift` (2 commits)

*For mojo-anything:* Large (about 42,000 lines in `src/obligations/`). Decide if `lift` needs it before reading it.

- `e30b26d` 12-02 add a fail-closed obligation registry that blocks app lift
- `60fe934` 12-04 obligations: say "has" for one uncovered obligation and name no obligations as such

### `package` for a whole CLI front door as an npm command (1 commit)

- `bff6a00` 11-21 Installable ports: `package` makes a CLI front door an npm command; Prettier and ESLint as @rust-anything/prettier and @rust-anything/eslint

### Varying values inside JSON/base64 string arguments (1 commit)

- `3b8536e` 11-29 vary values inside JSON and base64 JSON string arguments

### `new`, `spec approve`, `spec check` (spec-first new apps; Rust-targeted today) (1 commit)

- `d7ce3b8` 11-29 new CLI apps in Rust, spec first (new, spec approve, spec check)

### Custom batch checks (1 commit)

- `43a0e13` 11-30 check custom batch Index::run and rank against recording

### Rules file (`rules`) (1 commit)

- `09d7ee4` 12-02 read a rule written by hand whole

## 4. Not code

242 commits: releases (3.0.0 to 5.1.1), translations and the book, website, README and sponsor changes, docs wording, dependency bumps and the MIT/Apache dual licence. Not listed. The dual licence change (`15d08af`) is worth a look if licensing matters to the fork, since mojo-anything is MIT today.
