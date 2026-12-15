---
title: rev Command
description: Reverse-engineer existing code into deckrd documentation artifacts
---

<!-- markdownlint-disable line-length -->

## rev Command

Reverse-engineer existing code into deckrd documents.
Targets: legacy codebases, post-PoC, existing projects.
The chain runs opposite to the standard flow: code → tasks → impl → spec → req.

## Usage

```bash
/deckrd rev --to tasks --path <path> [--path <path>]...
/deckrd rev --to impl|spec|req
```

## Options

| Option   | Values                         | Default                | Description                                    |
| -------- | ------------------------------ | ---------------------- | ---------------------------------------------- |
| `--to`   | `tasks`, `impl`, `spec`, `req` | (required)             | Target document to generate                    |
| `--path` | file or directory              | (required for `tasks`) | Code to analyze. Repeatable. `--to tasks` only |

Without `--to`, show the usage and stop. Never guess the target.

The chain runs in reverse and fixes each source:

| `--to`  | Source                                           | Needs before running            |
| ------- | ------------------------------------------------ | ------------------------------- |
| `tasks` | existing code and tests (bdd-coder checklists *) | nothing                         |
| `impl`  | `tasks*.md` of the module, and the code          | `tasks*.md` must exist          |
| `spec`  | `implementation*.md` of the module, and the code | `implementation*.md` must exist |
| `req`   | `specifications*.md` of the module, and the code | `specifications*.md` must exist |

\* Used only when they exist. See [Phase 0](#phase-0-source-collection).

No `--from`. The target decides the source.

## The Code Is the Truth

The code is the authority at every step.
A source document or a checklist is a guide, not evidence.

- Check every statement of the generated document against the code.
- On a mismatch, write what the code does. Report the mismatch in Phase 3.
- Do not edit the source document by itself. Tell the user which one to fix.
- Never change the code.

Output goes to the module from "Module Resolution".
For `impl`, `spec` and `req` that is the session's `active` module; switch with `/deckrd module` before `rev`.

`--path` rules:

- Each value is a file or directory relative to the project root. Repeat for several paths.
- `--to tasks` only. With any other target, stop with an error.
  Those follow the `Source:` lines of the document before them.
- Before Phase 0, check each path. If missing or outside the project root, stop with the path in the error. Never skip silently.
- `--to tasks` requires at least one `--path`. Without it, show the usage and stop.
- Analyze the code under those paths only. Never widen to the whole project.
- With `--to tasks`, the module is inferred from the paths.

## Preconditions

- Session exists
- `init` is completed
- A module is decided: inferred from `--path` for `tasks`, else `active` (see "Module Resolution")
- The target document does not exist yet (see "Existing Target Document")
- The source document in the table above exists (not for `--to tasks`)

If the source document is missing, stop.
Name the `rev --to` step that creates it (`tasks` for `impl`, `impl` for `spec`, `spec` for `req`).

## Module Resolution

Decide the candidate module (`<namespace>/<module>`) before Phase 0; create it only after approval.

- `--to impl`, `spec`, `req`: use the `active` module.
  If none, stop and ask the user to run `/deckrd module`.
- `--to tasks`: infer from the paths. `/deckrd module` is not needed first.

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

## Existing Target Document (fail fast)

`rev` creates only a document that does not exist yet.
If the target document exists, stop with an error before Phase 0.

| `--to`  | Existing when any of these files exists |
| ------- | --------------------------------------- |
| `tasks` | `tasks/tasks*.md`                       |
| `impl`  | `implementation/implementation*.md`     |
| `spec`  | `specifications/specifications*.md`     |
| `req`   | `requirements/requirements*.md`         |

- Split files such as `specifications-<area>.md` count. Old `*.rev.md` drafts do not.
- Name the existing file in the error. Write nothing.
- Never overwrite it, and never write a second copy next to it. `--force` does not change this.
- To generate it again, the user moves or deletes the file first.
- This does not block revisions in Phase 3. They edit the document Phase 2 wrote (see Step 3-3).
- With `--to tasks`, check as soon as the module is decided.

`generate-doc.sh` checks the same before it runs the AI.

## Commitment Declaration (REQUIRED)

Before Phase 0, YOU MUST output:

> "I am executing /deckrd rev for module [MODULE_NAME].
> Target document: [TARGET]. Source: [code | tasks.md + code | implementation.md + code | specifications.md + code].
> I will complete phases in order: 0 -> 1 -> 2 -> 3. I will NOT skip phases."

---

## Execution Flow

```text
Phase 0: Source Collection (tasks: explore the code / others: read the source document and its code)
Phase 1: Source Review & Gap Detection
Phase 2: Document Generation
Phase 3: Review Loop
```

---

### Phase 0: Source Collection

#### `--to tasks`: Codebase Extraction (delegate to explore-agent)

Delegate to explore-agent:

1. Use the module from "Module Resolution"
2. Spawn **explore-agent** with:
   - `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
   - `scope`: `codebase-extraction`
   - `directory`: project root
   - `module`: the module from "Module Resolution"
   - `focus`: module name + `implementation,tests`
   - `paths`: the `--path` values, comma-separated
   - Role: [`roles/explorer.md`](../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)
3. The agent writes findings to `<temp_dir>/deckrd-work/codebase-extraction.md`
4. Store the returned **Summary** as **EXTRACTION CONTEXT**
5. Look for bdd-coder checklists (see "Checklist Location").
   Use only those about the code in scope. Store their text as **CHECKLIST**.

##### Checklist Location

`<namespace>/<module>` is the module from "Module Resolution", inferred from `--path`.
bdd-coder may have used another name.

| State                                                                      | Action                                      |
| -------------------------------------------------------------------------- | ------------------------------------------- |
| `<temp_dir>/checklist/<namespace>/<module>/` has checklists                | Use `*.checklist.md` there                  |
| It has none, but other directories under `<temp_dir>/checklist/` have some | List them and ask which one to use, or none |
| No checklist anywhere under `<temp_dir>/checklist/`                        | Do not ask. Continue from the code alone    |

Checklists are optional material. When the user chooses none, continue from the code alone.

#### `--to impl` / `spec` / `req`: Source Document and Code

1. Use the active module from `<local_dir>/session.json`
2. Read the source documents directly, every file matching:

   | `--to` | Files under `<docs_dir>/<namespace>/<module>/` |
   | ------ | ---------------------------------------------- |
   | `impl` | `tasks/tasks*.md`                              |
   | `spec` | `implementation/implementation*.md`            |
   | `req`  | `specifications/specifications*.md`            |

3. Store the full text as **SOURCE DOCUMENT**
4. Read the code and tests that its `Source:` lines point to, and the related code around them.
   Store the findings as **CODE EVIDENCE**, each with `path:line`.
   Delegate to explore-agent (as above, without `paths`) when there are many files.

---

### Phase 1: Source Review & Gap Detection

Identify gaps.

#### Step 1-1: Present Summary

For `--to tasks`:

```text
[Reverse Engineering Scan]

Target: tasks
Module: <namespace>/<module> (inferred from --path)
Scope: <paths from --path>
Detected artifacts:
  - Source files: <count> files
  - Existing docs: <list or "none">
  - Checklists used: <list or "none">
  - Detected patterns: <list>
  - Detectable targets: <count> test targets

Gaps that need user input:
  - <gap-1>: <what could not be inferred>
  - <gap-2>: <what could not be inferred>

Proceed to generate the tasks document in this module? (Y / add more context / another module)
```

For `--to impl` / `spec` / `req`:

```text
[Reverse Engineering Scan]

Target: <implementation | specifications | requirements>
Source: <path of the source document>
Items in source: <count> <tasks | phases | behavioral rules>

Mismatches between the source and the code (the code wins):
  - <source item> / <path:line>: <difference>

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
TARGET:             <--to value>
<<<<<<< HEAD
TARGET:             <--to value>
||||||| parent of 4d26293f (docs(commands): pass req input via stdin and move TARGET to top in rev)
=======
>>>>>>> 4d26293f (docs(commands): pass req input via stdin and move TARGET to top in rev)
EXTRACTION CONTEXT: <Phase 0 findings>      # --to tasks
CHECKLIST:          <bdd-coder checklists>  # --to tasks, when found
SOURCE DOCUMENT:    <Phase 0 document text> # --to impl, spec, req
CODE EVIDENCE:      <Phase 0 code findings> # --to impl, spec, req
GAP NOTES:          <Phase 1 accumulated answers>
```

<<<<<<< HEAD
`generate-doc.sh` reads the first `TARGET:` line, so keep it at the top.
The source documents below it may contain such a line.
||||||| parent of 4d26293f (docs(commands): pass req input via stdin and move TARGET to top in rev)
`generate-doc.sh` reads the `TARGET:` line.
=======
`generate-doc.sh` reads the first `TARGET:` line, so keep it at the top:
the source documents below it may contain such a line.
>>>>>>> 4d26293f (docs(commands): pass req input via stdin and move TARGET to top in rev)
It adds the standard template to the AI input.
Templates: `tasks` / `implementation` / `specifications` / `requirements`.
The output gets standard headings and IDs, plus `version` and Change History.
A missing `TARGET` stops the script, and so does an unknown one.

The script stops when the target exists (see "Existing Target Document").

**`--to tasks`**:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @rev - \
  --lang <DOC_LANG> \
  --output "tasks/tasks.md" <<'DECKRD_CONTEXT'
<context>
DECKRD_CONTEXT
```

**`--to impl`**:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @rev - \
  --lang <DOC_LANG> \
  --output "implementation/implementation.md" <<'DECKRD_CONTEXT'
<context>
DECKRD_CONTEXT
```

**`--to spec`**:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @rev - \
  --lang <DOC_LANG> \
  --output "specifications/specifications.md" <<'DECKRD_CONTEXT'
<context>
DECKRD_CONTEXT
```

**`--to req`**:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @rev - \
  --lang <DOC_LANG> \
  --output "requirements/requirements.md" <<'DECKRD_CONTEXT'
<context>
DECKRD_CONTEXT
```

`<context>` is the context above. The target passes through its `TARGET` line;
`generate-doc.sh` has no `--mode` option.
Pass the free-text context on stdin with `-` and a quoted heredoc (`<<'DECKRD_CONTEXT'`).
Never put it inside a double-quoted argument: the shell would run any backticks or `$(...)` in it.
Close the heredoc on a line holding only `DECKRD_CONTEXT`; write nothing else on that line.

---

### Phase 3: Review Loop (max 3 rounds)

#### Step 3-1: Self-Review

Evaluate the generated document:

| Check Item             | Pass Criteria                                                                               |
| ---------------------- | ------------------------------------------------------------------------------------------- |
| Matches the code       | Each item has a `Source: path:line` that exists, and the code there does what the item says |
| No fabricated content  | Nothing is stated that the source does not say or imply                                     |
| Gaps clearly marked    | Items without a `Source:` line are labeled `[INFERRED]`                                     |
| Open Questions present | Unverifiable items listed as open questions                                                 |
| Standard format        | Template headings, standard IDs (`REQ-F-001` etc.), `version` kept                          |
| Traces the chain       | `impl` / `spec` / `req`: each item also names `<doc>#<heading>` of the source document      |
| Mismatches reported    | Every difference between the source document and the code is listed                         |
| Right level            | `spec` has no phase or file detail from impl. `req` has no behavioral rule detail from spec |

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
2. Edit the document Phase 2 wrote in place, following `REVIEW NOTES`.
   Do not re-run `generate-doc.sh`: it stops because the target now exists
3. Keep the template headings, IDs, `version` and `Source:` lines
4. Return to Step 3-1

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

| `--to`  | Input                                                  |
| ------- | ------------------------------------------------------ |
| `tasks` | Code and tests under `--path`, bdd-coder checklist     |
| `impl`  | `tasks.md` of the active module, and the code          |
| `spec`  | `implementation.md` of the active module, and the code |
| `req`   | `specifications.md` of the active module, and the code |

## Output

| `--to`  | Output Path                                                        |
| ------- | ------------------------------------------------------------------ |
| `tasks` | `<docs_dir>/<namespace>/<module>/tasks/tasks.md`                   |
| `impl`  | `<docs_dir>/<namespace>/<module>/implementation/implementation.md` |
| `spec`  | `<docs_dir>/<namespace>/<module>/specifications/specifications.md` |
| `req`   | `<docs_dir>/<namespace>/<module>/requirements/requirements.md`     |

## Prompt & Documents

```bash
deckrd/assets/
       ├── prompts/rev.prompt.md          # evidence rules (all modes)
       └── templates/
              ├── tasks.template.md            # --to tasks
              ├── implementation.template.md   # --to impl
              ├── specifications.template.md   # --to spec
              └── requirements.template.md     # --to req
```

`rev` has no template of its own; it uses the standard template for `--to`.

## Session Update

After Phase 3 approval, update `<local_dir>/session.json`:

- Mark only the step `rev` created: add it to `completed` (keep existing).
  Record the document and set `current_step` to it.
- Use the entry of the module from "Module Resolution" (`modules.<namespace>/<module>` and `active`).

`completed` and `documents` grow in chain order:

| `--to`  | `current_step` | `completed`                                  | Added to `documents`                     |
| ------- | -------------- | -------------------------------------------- | ---------------------------------------- |
| `tasks` | `tasks`        | `["module", "tasks"]`                        | `tasks`                                  |
| `impl`  | `impl`         | `["module", "tasks", "impl"]`                | `implementation`, `implementation_files` |
| `spec`  | `spec`         | `["module", "tasks", "impl", "spec"]`        | `specifications`                         |
| `req`   | `req`          | `["module", "tasks", "impl", "spec", "req"]` | `requirements`                           |

## Relationship to Standard Flow

`rev` bootstraps the standard document types from code, in reverse order.

```text
[existing code]
     |
     v
[/deckrd rev --to tasks] → tasks.md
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

After the whole chain, these work as usual: `review` / `dr` / `spec --phase` / `tasks`.

## Next Step

After `--to tasks`: Run `rev --to impl`.
After `--to impl`: Run `rev --to spec`.
After `--to spec`: Run `rev --to req`.
After `--to req`: Run `review`.
