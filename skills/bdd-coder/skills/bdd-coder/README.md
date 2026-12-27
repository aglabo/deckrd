# bdd-coder

A BDD coding skill integrated with the deckrd workflow.
It reads a task from `tasks.md` and implements it with strict Red-Green-Refactor.

## Features

- deckrd integration: follows the `req → spec → impl → tasks` workflow
- Strict BDD: Red-Green-Refactor, one assertion at a time
- Any language, such as TypeScript/Vitest or Shell/ShellSpec (also Go, Rust)
- Quality gates: type check and lint. Also test, coverage, and CRAP score
- Independent review: codex CLI reviews the code separately from the implementer

## Usage

```bash
# Implement a Task ID
/bdd-coder:bdd-coder T01-02

# Range (the end is a Scenario number only): one item at a time, stops at the first failure
/bdd-coder:bdd-coder T01-01..03

# All Scenarios of a Target (quote it to prevent glob expansion)
/bdd-coder:bdd-coder 'T01-*'

# Resume from the stopped item
/bdd-coder:bdd-coder --resume

# Natural language: changes no code, shows a task list with N- IDs, and stops
/bdd-coder:bdd-coder "implement config file parser"

# Implement a shown ID (range N-007-01..03, all 'N-007-*', or Target N-007)
/bdd-coder:bdd-coder N-007-02

# Use an existing checklist
/bdd-coder:bdd-coder T01-02 --checklist .local/deckrd/temp/checklist/deckrd/libs/T-01-02.checklist.md
```

## Commands That May Stall

Agents run them through `scripts/run-watched.sh`, which stops a command at a time limit:

```bash
bash run-watched.sh [--timeout SEC] [--stdin-file FILE] -- <command> [args...]
```

The default limit is 600 seconds.
The check scripts print `[progress] <step> <n>/<m>` lines on stderr during a long scan.
See [run-watched.md](references/run-watched.md).

On Windows, shell tests and the check scripts require WSL.

## Execution Phases

- Natural-language input shows the task list in Phase 1 and ends without running Phases 2-5.
- If an `N-` ID has an unfinished dependency not run earlier in the same run, nothing runs. The IDs to run first are shown.
- The task list lives in the temp directory. If it is deleted, decompose the request again.

| Phase | Content                                                                                                                                                                                  | Agent                                             |
| ----- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| 0     | Detect the environment (language, test framework, tool commands)                                                                                                                         | explore-agent                                     |
| 1     | Resolve the Task ID (assign an `N-` ID for natural language) → build the task list (natural language or Target ID, 1 item = 1 checklist) → build the checklist for the one selected item | id-manager + tasklist-builder + checklist-builder |
| 2     | Analyze task dependencies (serial/parallel groups)                                                                                                                                       | bdd-coder                                         |
| 3     | BDD implementation (Red → Green → Refactor, one assertion at a time)                                                                                                                     | bdd-coder                                         |
| 4     | Global quality gate (lint, type check, test, CRAP, code review)                                                                                                                          | bdd-coder + code-reviewer                         |
| 5     | Completion check                                                                                                                                                                         | bdd-coder                                         |
| 6     | Session end (the user commits manually)                                                                                                                                                  | bdd-coder                                         |

## Limits of `N-` ID Search

`find-n-tasklist.sh` searches under `<temp_dir>/tasklist/`, following symlinks.
Normal operation creates no symlinks. Manually placed ones have these limits.

| Case                                           | Result                                                                     |
| ---------------------------------------------- | -------------------------------------------------------------------------- |
| `tasklist/` holds a symlink pointing inside it | The same list counts twice: exit code 3 (multiple matches)                 |
| `tasklist` itself is a broken symlink          | Exit code 2 (not found), not 4 (search failed), and asks to decompose anew |

In both cases, delete or repair the symlink, then specify the same ID again.

## Layout

```text
skills/bdd-coder/skills/bdd-coder/
├── SKILL.md                          # Skill definition
├── README.md                         # This file
├── assets/
│   ├── dic/                          # Dictionary (hackers.dic)
│   ├── languages/                    # Language rules (TypeScript/Go/Rust/Shell)
│   ├── templates/
│   │   ├── implementation-checklist.tpl.md
│   │   ├── tasklist.tpl.md
│   │   └── shell-header.tpl.sh
│   ├── test-quality.md               # Test quality principles (Host Safety/Idempotency/CRAP)
│   ├── testing-anti-patterns.md      # Anti-patterns that break BDD
│   └── pressure-scenarios.md        # Pressure scenarios for BDD discipline
├── scripts/
│   ├── reserve-n-id.sh               # Reserve an `N-` ID for a natural-language task
│   ├── find-n-tasklist.sh            # Find the task list holding an `N-` ID
│   ├── run-watched.sh                # Run a command under a time limit
│   ├── check-test-ids.sh             # Test ID check (prints progress lines)
│   ├── check-test-abbrs.sh           # Abbreviation check (prints progress lines)
│   └── libs/                         # Shared shell libraries
└── references/
    ├── workflow.md                   # Phase transitions and Phases 0 / 2 / 6
    ├── phases/                       # Procedures per Phase
    │   ├── tasklist-checklist.md     # Phase 1
    │   ├── multi-task-run.md         # Sequential run of a range / all
    │   ├── dispatch.md               # Phase 3
    │   ├── quality-gate.md           # Phase 4
    │   └── write-back.md             # Phase 5
    ├── session-resume.md             # Writing session.json and resuming
    ├── run-watched.md                # Time limit, background runs, progress output
    ├── test-id-check.md              # Test ID check (run and errors)
    ├── test-id-check-syntax.md       # Same: syntax and limits (reference)
    ├── test-id-check-extending.md    # Same: adding a language (read when needed)
    ├── test-abbr-check.md            # Test target abbreviation check
    ├── guidelines/
    │   └── code-comments.md          # Code comment guideline (C-1 to C-10)
    └── roles/                        # Procedure (Role) of each agent
```

Related skills (under `skills/bdd-coder/skills/`):

- `bdd-coder-review/SKILL.md`: `/bdd-coder:bdd-coder-review`. Runs code-reviewer at any time.
- `comment-review/SKILL.md`: `/bdd-coder:comment-review`. comment-refiner rewrites comments after approval.

Related agents. Procedures are in `references/roles/`. Wrappers are in `skills/bdd-coder/agents/`.

- `implementer.md`: Red-Green-Refactor implementation
- `id-manager.md`: resolves Task IDs, assigns `N-` IDs, adds gaps to `tasks.md` (for Task ID input)
- `tasklist-builder.md`: decomposes a natural-language request into Scenarios and builds the task list
- `checklist-builder.md`: builds the BDD checklist
- `explorer.md`: detects the environment
- `code-reviewer.md`: CC/CRAP scores and codex CLI code review
- `comment-refiner.md`: rewrites comments only (procedure: `references/roles/comment-refiner.md`)

## License

MIT License - Copyright (c) 2025 atsushifx
