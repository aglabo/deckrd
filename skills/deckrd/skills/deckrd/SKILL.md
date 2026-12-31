---
name: deckrd
description: >
  Document-driven planning: goals → requirements → specs → implementation plan → tasks.
  - Use for: "write requirements", "create spec", "plan implementation", "derive tasks",
    "document this module", reverse engineering (/deckrd rev)
  - Not for writing code (use /bdd-coder:bdd-coder)
license: MIT
metadata:
  author: aglabo
  version: 0.12.0
---

<!-- markdownlint-disable line-length -->

# Deckrd

Goals → Requirements → Specifications → Implementation → Tasks

When to use:

- The user says any of:
  - "write requirements"
  - "create spec"
  - "plan implementation"
  - "derive tasks"
  - "structure this feature"
  - "break down into tasks"
  - "document this module"
- Reverse engineering existing code into docs (`/deckrd rev`)

When NOT to use:

- Direct code writing. Use `/bdd-coder:bdd-coder` after tasks are generated.
- The user only wants to run or fix existing code without planning.

`<DECKRD_SKILL_DIR>` is a placeholder, not a shell variable or an agent-specific substitution.
It is the absolute path of the directory containing this `SKILL.md`, the path you loaded it from.

Reference files run scripts as `bash "<DECKRD_SKILL_DIR>/scripts/..."`.
Replace the placeholder with that path first.
No environment variable is needed: the scripts find their own location.

## Document Root (`<docs_dir>`)

`<docs_dir>` holds the Deckrd documents. This section is its only definition.
Run this from within the project:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/resolve-docs-dir.sh"
```

- Use the printed line as `<docs_dir>`. Write paths under it in the same form.
- A relative line starts at the project root, not the current directory.
- Inside a submodule or nested repository, that inner root is the project root.
- To use another location, set `PROJECT_ROOT` or `DECKRD_DOCS`.
- A Role runs the same script, with its `skill_dir` as the directory of `SKILL.md`.
- If the script cannot run or exits non-zero, STOP and report it. Never guess the directory.

## Roles and Subagents

"Spawn **explore-agent**" in reference files means this Role:
[`references/roles/explorer.md`](references/roles/explorer.md).
It sits inside this skill directory.
Standalone installs (`npx skills add`, `gh skill install`) therefore keep it.

**Path arguments.** On every "Spawn" (explore-agent, dr-writer, dr-refiner), also pass:

- `skill_dir`: the directory that holds this `SKILL.md`.
- `local_dir`: the value of `DECKRD_LOCAL_DATA`, an absolute path.
  Default: `.local/deckrd` under the project root.
- `temp_dir`: the value of the environment variable `DECKRD_LOCAL_TEMP`, as an absolute path.
  Unset: `<local_dir>/temp`. A relative value starts at the project root.

The Role resolves every path from these three.
Check the environment variable before you use `temp_dir`.
Every `<temp_dir>` in a reference file means this value.

- If you can start a subagent, hand it the three values and the Role file. Let it run.
- If you cannot, follow the Role file in the main session with the same values:

1. Read `<skill_dir>/references/roles/explorer.md`.
   Use the `scope`, `directory`, `module` and `focus` given in the reference file.
2. Survey the project with Read, Grep and Glob (read-only).
3. Write the findings to the output file the reference file names.
   Example: `<temp_dir>/deckrd-work/codebase-context.md`.
   Then use its Summary.
4. Where the reference file says "non-blocking", finish the survey first.
   There is no background agent.

**Agents of another plugin.** `/deckrd tasks` also launches two bdd-coder agents:

- `bdd-coder:id-manager`
- `bdd-coder:tasklist-builder`

The rules above do not apply to them: pass no `skill_dir`, and do not follow their Roles yourself.
[tasks.md](references/commands/tasks.md#detailed-task-lists) says what to pass and when to skip.

## Skill Announcement

Before each command, say which command and module you are starting:

> "I am executing /deckrd [COMMAND] for module [MODULE_NAME]."

## Before Every Command (REQUIRED)

1. Read `.local/deckrd/session.json` — confirm active module and current step
2. Validate command order — if out of order, STOP and report
3. Load the reference listed below — NEVER proceed without it
4. Resolve the document language (`DOC_LANG`)

`init` creates the session, so skip steps 1 and 2 for `init`.

**Document language (`DOC_LANG`):**

`--lang` is always the document language, never the programming language (`prog`).
Resolve it once per command; use the first value found:

1. `--lang <lang>` given on this command
2. `lang` in `.local/deckrd/session.json` (set by `/deckrd init --lang`)
3. `system`

Then:

- Pass it to every `generate-doc.sh` call as `--lang <DOC_LANG>`. Do not omit it
- Write every document you write yourself (DRs, spec phase notes, review notes) in `DOC_LANG`
- Pass it as `lang` to dr-writer and dr-refiner
- Do not use `prog` or `.project.json` to decide the document language

**Reference selection:**

| Current State    | Next Command | Reference                                           |
| ---------------- | ------------ | --------------------------------------------------- |
| (none)           | init         | [commands/init.md](references/commands/init.md)     |
| init completed   | module       | [commands/module.md](references/commands/module.md) |
| module completed | req          | [commands/req.md](references/commands/req.md)       |
| req completed    | spec         | [commands/spec.md](references/commands/spec.md)     |
| spec completed   | impl         | [commands/impl.md](references/commands/impl.md)     |
| impl completed   | tasks        | [commands/tasks.md](references/commands/tasks.md)   |
| any              | review       | [commands/review.md](references/commands/review.md) |
| req–tasks        | dr --add     | [commands/dr.md](references/commands/dr.md)         |
| any (DRs exist)  | dr --refine  | [commands/dr.md](references/commands/dr.md)         |
| init completed   | rev          | [commands/rev.md](references/commands/rev.md)       |
| any              | status       | [commands/status.md](references/commands/status.md) |

Gate Rule: each command requires the previous command's document. No skipping.

> `spec --phase <slug>` re-runs a single spec phase and is exempt from the order gate. See [commands/spec.md](references/commands/spec.md).
> `rev` runs the chain in reverse (code → tasks → impl → spec → req) and is exempt from the order gate. `--to` is required. `rev --to tasks --path <path>` needs no module yet (it is inferred); other targets need an active module and their source document. See [commands/rev.md](references/commands/rev.md).
> `project` is project-scoped and can run any time. See [commands/project.md](references/commands/project.md).
> `update` refreshes deployed assets and can run any time after `init`. See [commands/update.md](references/commands/update.md).
> Full command list: [commands/index.md](references/commands/index.md)
> Workflow overview: [workflow.md](references/workflow.md) — when choosing a path or wanting invocation examples
> Session management: [session.md](references/session.md)
> DR writing guideline: [guidelines/decision-record-authoring.md](references/guidelines/decision-record-authoring.md) — when writing or reviewing DRs
> Commands that may stall: [run-watched.md](references/run-watched.md) — before running tests, lint, or `codex exec`
> Troubleshooting: [troubleshooting.md](references/troubleshooting.md) — when a command failed or the order gate rejected it
