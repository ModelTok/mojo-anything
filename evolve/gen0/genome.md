# Generation 0 genome

| Gene | Value |
| --- | --- |
| context | pointers only: the agent reads the Rust source and json helpers itself |
| verification | agent compiles and checks by hand |
| output channel | agent writes the file with Write |
| model | inherited (Opus) |
| batch | 1 unit |
| style | "code only, no comments" |
| tool budget | none |

Brief: the "Port mcp_prompts.rs to Mojo" prompt of 2026-11-26 (WSL helper, target signatures,
byte-identical literals, json.mojo/json_text.mojo or Python interop, compile check, "done N lines").
