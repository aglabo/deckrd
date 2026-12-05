---
title: rev Command
description: Reverse-engineer existing code into deckrd documentation artifacts
---

<!-- markdownlint-disable line-length -->

## rev Command

Reverse-engineer existing code into deckrd documents.
Targets: legacy codebases, post-PoC, existing projects.
The chain runs opposite to the standard flow: code → impl → spec → req.

## Usage

```bash
/deckrd rev [--to req|spec|impl] [--path <path>]...
```

## Options

| Option   | Values                | Default       | Description                                                    |
| -------- | --------------------- | ------------- | -------------------------------------------------------------- |
| `--to`   | `req`, `spec`, `impl` | `impl`        | Target document to generate                                    |
| `--path` | file or directory     | whole project | Limit investigation to this path. Repeatable. `--to impl` only |

The chain fixes each source:

| `--to` | Source                            | Needs before running           |
| ------ | --------------------------------- | ------------------------------ |
| `impl` | existing code (and tests, docs)   | nothing                        |
| `spec` | `implementation.md` of the module | `implementation.md` must exist |
| `req`  | `specifications.md` of the module | `specifications.md` must exist |

No `tasks` target and no `--from`. The target decides the source.

Output goes to the module from "Module Resolution".
Without `--path` that is the session's `active` module; switch with `/deckrd module` before `rev`.

`--path` rules:

- Each value is a file or directory relative to the project root. Repeat for several paths.
- `--to impl` only. With `--to spec` or `--to req`, stop with an error (they read a document, not code).
- Before Phase 0, check each path. If missing or outside the project root, stop with the path in the error. Never skip silently.
- Without `--path`, investigate the whole project.
- With `--to impl`, the module is inferred from the paths. `--path` also limits what is read.

## Preconditions

- Session exists
- `init` is completed
- A module is decided: `active`, or inferred from `--path` (see "Module Resolution")
- The source document in the table above exists (not for `--to impl`)

If the source document is missing, stop.
Name the `rev --to` step that creates it (`impl` for `spec`, `spec` for `req`).

## Module Resolution

Decide the candidate module (`<namespace>/<module>`) before Phase 0; create it only after approval.

- `--to spec`, `--to req`, or `--to impl` without `--path`: use the `active` module.
  If none, stop and ask the user to run `/deckrd module`.
- `--to impl` with `--path`: infer from the paths. `/deckrd module` is not needed first.

### Infer from `--path`

1. Module name (one per path):
   1. Drop scope directories starting with `@`, and these generic directories:
      - `packages` / `apps` / `libs` / `lib` / `src` / `source`
      - `dist` / `skills` / `scripts` / `modules` / `__tests__`
   2. Take the last remaining segment. Use a file's name (without extension) only when no directory is left.
   3. Normalize: lowercase, `a-z` `-` `_` only, starting `a-z` (other characters become `-`).
2. If all paths give one name, use it. If they differ (e.g. `packages/@aglabo/core/src` and `shared/types`), ask which, one question only.
   If nothing remains (e.g. `src`), ask for the name.
3. Namespace, per `module` ("AI Pre-resolution" in [module.md](module.md)).
   Try these in order:
   - an existing namespace already holding a module of this name
   - `project` in `.local/deckrd/.project.json`
   - the git root name
4. Confirm in the Phase 1 summary (`Module: <namespace>/<module> (inferred from --path)`).
   The user approves or gives another `<namespace>/<module>`. Phase 0 runs with the inferred name (it only reads code).
   Do not create the module before approval.

Examples (project `hacker-names`):

| `--path`                                     | Module                  |
| -------------------------------------------- | ----------------------- |
| `packages/@aglabo/core/src`                  | `hacker-names/core`     |
| `packages/@aglabo/dict`                      | `hacker-names/dict`     |
| `packages/@aglabo/cli/src/run.ts`            | `hacker-names/cli`      |
| `packages/@aglabo/core/src` + `shared/types` | ask (`core` or `types`) |

### Create or select

At the end of Phase 1, after approval of module and summary, make the module active, before Phase 2:

| State of the module                             | Action                                                                                                   |
| ----------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| Directory and `session.json` entry both missing | Run `module.sh <namespace>/<module>` (same as `/deckrd module`)                                          |
| Directory exists, no `session.json` entry       | Run `module.sh <namespace>/<module> --force`. Existing files are kept                                    |
| Directory and `session.json` entry both exist   | Only set `active` in `session.json`. Do not run `module.sh`: it would reset `completed` and `documents`  |
| Directory missing, `session.json` entry exists  | Check `DECKRD_DOCS`. Run `module.sh <namespace>/<module> --force` only after the user approves the reset |

All later steps (output path, session update) use this module.
If the user gave another module in Phase 1, use it; Phase 0 need not be redone.

## Existing Target Document

If the target document exists, `rev` MUST NOT overwrite it.
Write `<name>.rev.md` next to it (e.g. `requirements/requirements.rev.md`).
Then do not update `session.json`: the existing document stays current, and the user merges by hand.

Tell the user the written path before Phase 3.

## Commitment Declaration (REQUIRED)

Before Phase 0, YOU MUST output:

> "I am executing /deckrd rev for module [MODULE_NAME].
> Target document: [TARGET]. Source: [code | implementation.md | specifications.md].
> I will complete phases in order: 0 -> 1 -> 2 -> 3. I will NOT skip phases."

---

## Execution Flow

```text
Phase 0: Source Collection (impl: delegate to explore-agent / spec, req: read the source document)
Phase 1: Source Review & Gap Detection
Phase 2: Document Generation
Phase 3: Review Loop
```

---

### Phase 0: Source Collection

#### `--to impl`: Codebase Extraction (delegate to explore-agent)

Delegate to explore-agent:

1. Use the module from "Module Resolution"
2. Spawn **explore-agent** with:
   - `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
   - `scope`: `codebase-extraction`
   - `directory`: project root
   - `module`: the module from "Module Resolution"
   - `focus`: module name + `implementation`
   - `paths`: the `--path` values, comma-separated (omit when `--path` is not given)
   - Role: [`roles/explorer.md`](../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)
3. The agent writes findings to `<temp_dir>/deckrd-work/codebase-extraction.md`
4. Store the returned **Summary** as **EXTRACTION CONTEXT**

#### `--to spec` / `--to req`: Read the Source Document

1. Use the active module from `<local_dir>/session.json`
2. Read the source document directly (no explore-agent):
   `<docs_dir>/<namespace>/<module>/implementation/implementation.md` for `spec`,
   `<docs_dir>/<namespace>/<module>/specifications/specifications.md` for `req`.
   If split, read the index file recorded in `session.json` and every file it lists.
3. Store the full text as **SOURCE DOCUMENT**

---

### Phase 1: Source Review & Gap Detection

Identify gaps.

#### Step 1-1: Present Summary

For `--to impl`:

```text
[Reverse Engineering Scan]

Target: implementation
Module: <namespace>/<module> (inferred from --path | active)
Scope: <paths from --path, or "whole project">
Detected artifacts:
  - Source files: <count> files
  - Existing docs: <list or "none">
  - Detected patterns: <list>
  - Detectable phases: <count> inferred phases

Gaps that need user input:
  - <gap-1>: <what could not be inferred>
  - <gap-2>: <what could not be inferred>

Proceed to generate the implementation document in this module? (Y / add more context / another module)
```

For `--to spec` / `--to req`:

```text
[Reverse Engineering Scan]

Target: <specifications | requirements>
Source: <path of the source document>
Items in source: <count> <phases | behavioral rules>

Gaps that need user input:
  - <gap-1>: <what the source does not say>

Proceed to generate the [TARGET] document? (Y / add more context)
```

#### Step 1-2: Gap-Filling Loop (max 3 rounds)

If the user adds context:

- Ask EXACTLY 1 question per round. No exceptions.
- Accumulate answers as **GAP NOTES**

**Termination conditions** (stop as soon as either is met):

1. User responds with "十分" (enough) / "以上です" (that is all) / "OK" / "done" or equivalent
2. 3 rounds completed

---

### Phase 2: Document Generation

Combined prompt context:

```text
EXTRACTION CONTEXT: <Phase 0 findings>      # --to impl
SOURCE DOCUMENT:    <Phase 0 document text> # --to spec, --to req
GAP NOTES:          <Phase 1 accumulated answers>
TARGET:             <--to value>
```

`generate-doc.sh` reads the `TARGET:` line.
It adds the standard template to the AI input.
Templates: `implementation` / `specifications` / `requirements`.
The output gets standard headings and IDs, plus `version` and Change History.
An unknown `TARGET` (including `tasks`) stops with `Error: unknown rev target`.

If the target exists, output to `<name>.rev.md` (see "Existing Target Document"). Examples use the normal name.

**`--to impl`**:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @rev "<context>" \
  --lang <DOC_LANG> \
  --output "implementation/implementation.md"
```

**`--to spec`**:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @rev "<context>" \
  --lang <DOC_LANG> \
  --output "specifications/specifications.md"
```

**`--to req`**:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @rev "<context>" \
  --lang <DOC_LANG> \
  --output "requirements/requirements.md"
```

`<context>` is the context above. The target passes through its `TARGET` line;
`generate-doc.sh` has no `--mode` option.

---

### Phase 3: Review Loop (max 3 rounds)

#### Step 3-1: Self-Review

Evaluate the generated document:

| Check Item             | Pass Criteria                                                                                                                  |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| Reflects the source    | `impl`: each item has a `Source: path:line` that exists. `spec` / `req`: each item has a `Source: <doc>#<heading>` that exists |
| No fabricated content  | Nothing is stated that the source does not say or imply                                                                        |
| Gaps clearly marked    | Items without a `Source:` line are labeled `[INFERRED]`                                                                        |
| Open Questions present | Unverifiable items listed as open questions                                                                                    |
| Standard format        | Template headings, standard IDs (`REQ-F-001` etc.), `version` kept                                                             |
| Right level            | `spec` has no phase or file detail from impl. `req` has no behavioral rule detail from spec                                    |

#### Step 3-2: Present Review Findings

**Issues found**: list each and ask the user to confirm:

```toml
[Review Finding]
- REQ-F-003 marked [INFERRED] — no direct source found
  Accept as inferred, or remove? (keep / remove / custom)
```

**No issues**:

```toml
[Review Summary] No critical issues found.
Approve [TARGET] document? (Y / revise)
```

#### Step 3-3: Rewrite (if needed)

On a revision request:

1. Collect instructions as **REVIEW NOTES**
2. Re-run Phase 2 with `REVIEW NOTES` appended to context
3. Return to Step 3-1

**Termination conditions**:

1. User approves with "Y" / "承認" (approve) / "OK" / "done" or equivalent
2. 3 review rounds completed: present as-is for explicit approval

#### Step 3-4: Settle `[INFERRED]` Items

After approval, settle each `[INFERRED]` item by its Step 3-2 answer:

| Answer   | Result in the document                                                            |
| -------- | --------------------------------------------------------------------------------- |
| `keep`   | Keep the `[INFERRED]` label (accepted assumption)                                 |
| `remove` | Delete the item (and its Traceability row)                                        |
| `custom` | Rewrite with the user's evidence. Remove the label when a `Source:` line is added |

The document keeps `status: Draft` after `rev`.
Later commands (`spec` / `impl` / `tasks` / `review`) read remaining `[INFERRED]` items.
They treat them as assumptions to confirm, not facts.
Do not remove the label without evidence.

---

## Input

| `--to` | Input                                                                |
| ------ | -------------------------------------------------------------------- |
| `impl` | Existing source code, tests, and documentation (limited by `--path`) |
| `spec` | `implementation.md` of the active module                             |
| `req`  | `specifications.md` of the active module                             |

## Output

| `--to` | Output Path                                                        |
| ------ | ------------------------------------------------------------------ |
| `impl` | `<docs_dir>/<namespace>/<module>/implementation/implementation.md` |
| `spec` | `<docs_dir>/<namespace>/<module>/specifications/specifications.md` |
| `req`  | `<docs_dir>/<namespace>/<module>/requirements/requirements.md`     |

## Prompt & Documents

```bash
deckrd/assets/
       ├── prompts/rev.prompt.md          # evidence rules (all modes)
       └── templates/
              ├── implementation.template.md   # --to impl
              ├── specifications.template.md   # --to spec
              └── requirements.template.md     # --to req
```

`rev` has no template of its own; it uses the standard template for `--to`.

## Session Update

After Phase 3 approval, update `<local_dir>/session.json`:

- Mark only the step `rev` created: add it to `completed` (keep existing).
  Record the document and set `current_step` to it.
- Do not update the session when the result is `<name>.rev.md`.
- Use the entry of the module from "Module Resolution" (`modules.<namespace>/<module>` and `active`).

**`--to impl`**:

```json
{
  "current_step": "impl",
  "completed": ["module", "impl"],
  "documents": {
    "implementation": "implementation.md",
    "implementation_files": ["implementation.md"]
  }
}
```

**`--to spec`** (`implementation.md` already exists):

```json
{
  "current_step": "spec",
  "completed": ["module", "impl", "spec"],
  "documents": {
    "implementation": "implementation.md",
    "implementation_files": ["implementation.md"],
    "specifications": "specifications.md"
  }
}
```

**`--to req`** (`specifications.md` already exists):

```json
{
  "current_step": "req",
  "completed": ["module", "impl", "spec", "req"],
  "documents": {
    "implementation": "implementation.md",
    "implementation_files": ["implementation.md"],
    "specifications": "specifications.md",
    "requirements": "requirements.md"
  }
}
```

## Relationship to Standard Flow

`rev` bootstraps the standard document types from code, in reverse order.

```text
[existing code]
     |
     v
[/deckrd rev --to impl]  → implementation.md
     |
     v
[/deckrd rev --to spec]  → specifications.md
     |
     v
[/deckrd rev --to req]   → requirements.md
```

Once `impl` exists, `tasks` can run. Its gate needs only `impl`.
After the whole chain, these work as usual: `review` / `dr` / `spec --phase` / `tasks`.

## Next Step

After `--to impl`: Run `rev --to spec`, or `tasks`.
After `--to spec`: Run `rev --to req`.
After `--to req`: Run `review`, or `tasks` and `/bdd-coder:bdd-coder` to implement.
