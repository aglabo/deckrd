---
title: impl Command
description: Derive an implementation plan from specifications via wall-hitting workflow
---

## impl Command

<!-- markdownlint-disable line-length -->

Derive an implementation plan (phase and commit decomposition) from specifications.
Use an interactive wall-hitting workflow.

## Usage

```bash
/deckrd impl [<spec-path>]
```

`<spec-path>` is optional; default `@specifications/specifications*.md`.

## Preconditions

- Session exists with an active module
- `spec` is completed for the active module
- At least one `specifications/specifications*.md` exists

## Execution Flow

```text
Phase A: Spec Reading & Codebase Investigation
Phase B: PoC / Reference PR Check
Phase C: Implementation Direction Drafting
Phase D: User Review & Feedback Loop        ← interactive (unlimited loop)
Phase E: Phase Decomposition Loop           ← interactive (phase decomposition)
Phase F: Commit Decomposition Loop          ← interactive (commit decomposition)
Phase G: Document Generation
```

---

### Phase A: Spec Reading & Codebase Investigation

#### Step A-1: Read Specifications

Read the specifications (all split files if multiple) and extract:

- Feature overview and goals
- All Functional Requirements and behavioral constraints
- Non-Functional Requirements and design constraints
- Open Questions inherited from spec
- Frontmatter `version` (three-part; required)

Store the summary as **SPEC SUMMARY**, the version as **SPEC VERSION**.

#### Step A-2: Investigate Codebase (delegate to explore-agent)

Spawn **explore-agent** (non-blocking) with:

- `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
- `scope`: `codebase-survey`
- `directory`: project root
- `module`: active module (`active` in `<local_dir>/session.json`)
- `focus`: feature keywords from SPEC SUMMARY
- Role: [`roles/explorer.md`](../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)

It writes findings to `<temp_dir>/deckrd-work/codebase-context.md`.
Start Phase B immediately in parallel; do NOT wait.

On completion, store its Summary as **CODEBASE CONTEXT**:

```text
CODEBASE CONTEXT:
- Relevant modules: ...
- Existing patterns: ...
- Integration points: ...
- Partially implemented: ...
```

---

### Phase B: PoC / Reference PR Check (delegate to explore-agent)

Spawn **explore-agent** (non-blocking, parallel with A-2) with:

- `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
- `scope`: `prior-art`
- `directory`: project root
- `focus`: feature keywords from SPEC SUMMARY
- Role: [`roles/explorer.md`](../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)

It writes findings to `<temp_dir>/deckrd-work/prior-art.md`.

On completion, store its Summary as **PRIOR ART**:

```text
PRIOR ART:
- PoC found: <path or "none">
- Related branches: <list or "none">
- Key decisions from prior work: ...
```

If nothing is found, record `PRIOR ART: none` and continue.

> **Note**: Proceed to Phase C only after **both** A-2 and B agents complete.

---

### Phase C: Implementation Direction Drafting

From SPEC SUMMARY + CODEBASE CONTEXT + PRIOR ART, draft:

1. Implementation units: distinct units of the feature
2. Architecture fit: mapping onto the existing codebase
3. Technical approach: patterns and techniques
4. Dependency order: which units come first
5. Risk / ambiguity list: points needing user input

Store as **IMPLEMENTATION DRAFT**:

```text
IMPLEMENTATION DRAFT:
- Implementation units: [unit-1, unit-2, ...]
- Architecture fit: ...
- Technical approach: ...
- Dependency order: ...
- Risks / ambiguities: [list]
```

---

### Phase D: User Review & Feedback Loop

#### Step D-1: Present Summary

```text
[Implementation Review]

Implementation units:
  1. <unit-1>: <one-line description>
  2. <unit-2>: <one-line description>

Architecture fit:
  <brief description>

Technical approach:
  <brief description>

Risks / open questions:
  - <risk-1>
  - <risk-2>

Does this direction look correct? (Y / feedback)
```

#### Step D-2: Collect Feedback

On feedback:

- Identify the part of IMPLEMENTATION DRAFT to revise
- Ask targeted clarifying questions (max 3 per round)
- Apply confirmed changes
- Return to Step D-1

**Termination conditions** (no round limit):

1. User declares "十分" (enough) / "以上です" (that is all) / "OK" / "承認" (approve) / "done" or equivalent.
2. Stagnation: 2 consecutive rounds with no change to IMPLEMENTATION DRAFT.
   Then YOU MUST ask the following.

   > "No new changes detected for 2 rounds. Do you approve the current draft? (Y/feedback)"

Continue until explicit approval or stagnation.

Store the confirmed state as **CONFIRMED IMPLEMENTATION**.

---

### Phase E: Phase Decomposition Loop

#### Step E-1: Propose Phases

Split CONFIRMED IMPLEMENTATION into phases:

- Group units that integrate and test together
- Consider a separate PR for a standalone phase
- Build lower-layer foundations in earlier phases

```text
[Phase Decomposition]

Phase 1: <title>
  <one-line description of what this phase delivers>

Phase 2: <title>
  <one-line description>

Does this phase breakdown look correct? (Y / feedback)
```

#### Step E-2: Collect Feedback

On feedback, revise and return to Step E-1.

**Termination condition**:

- User approves with "Y" / "OK" / "承認" (approve) / "done" or equivalent

Store as **PHASE PLAN**.

---

### Phase F: Commit Decomposition Loop

#### Step F-1: Propose Commits

Split each phase into commits:

- Lower layers first within a phase
- One concept = one commit
- Tests and their implementation in the same commit

```text
[Commit Decomposition] Phase 1: <title>

Commit 1: <commit message>
  - <what this commit does>
  - <what this commit does>

Commit 2: <commit message>
  - <what this commit does>

Does this commit breakdown look correct? (Y / feedback)
```

Repeat per phase, sequentially.

#### Step F-2: Collect Feedback

On feedback, revise that phase's commits and re-present it.

**Termination condition per phase**:

- User approves with "Y" / "OK" / "承認" (approve) / "done" or equivalent

Store all confirmed commits as **COMMIT PLAN**.

---

### Phase G: Document Generation

#### Step G-1: Determine Output File

- Default: single `implementation.md` (no number suffix)
- `implementation-<n>.md` (`implementation-1.md`, `implementation-2.md`, ...).
  Only when the spec is large and the implementation must be split
- Use numbered files only on explicit identification by the user or Phase E.
  They must find multiple independent phases warranting separate documents.

Record as **OUTPUT FILES**.

`generate-doc.sh` overwrites each output file, with `version: 1.0.0` and an empty Change History.
Before generating, handle each existing file in OUTPUT FILES.
Copy its frontmatter `version` and entire `## Change History` table.
Store per file as **BASELINE VERSION** and **BASELINE HISTORY**.
Missing files are first generations without a baseline.

#### Step G-2: Generate Document

Combined prompt context:

```text
SPEC SUMMARY:              <Phase A>
SPEC VERSION:              <Phase A>
CODEBASE CONTEXT:          <Phase A>
PRIOR ART:                 <Phase B>
CONFIRMED IMPLEMENTATION:  <Phase D>
PHASE PLAN:                <Phase E>
COMMIT PLAN:               <Phase F>
SPECIFICATIONS:            @specifications/specifications*.md
```

In the generated file, `based-on` MUST read `specifications.md v<SPEC VERSION>`.
Replace the `{{SPEC_VERSION}}` placeholder; never leave it literal.

Execute:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @implementation \
  "@specifications/specifications*.md" \
  - \
  --lang <DOC_LANG> \
  --output "implementation/implementation.md" <<'DECKRD_CONTEXT'
<accumulated context: every other field of the block above>
DECKRD_CONTEXT
# When split: use implementation-1.md, implementation-2.md, ...
```

Pass all accumulated context, so the plan rests on the real codebase and confirmed decisions.
Pass the free-text context on stdin with `-` and a quoted heredoc (`<<'DECKRD_CONTEXT'`).
Never put it inside a double-quoted argument: the shell would run any backticks or `$(...)` in it.
Close the heredoc on a line holding only `DECKRD_CONTEXT`; write nothing else on that line.

---

### Phase H: Version Bump

Do not bump during the Phase D, E, F loops. Restore and bump after approval.

On approval, run this for **every file** in OUTPUT FILES.
In split mode that is each `implementation-<n>.md`.
It is not only `implementation.md`.
Each file is versioned independently.

**No baseline** (first generation): keep `1.0.0` and the initial row.

**Baseline captured in Step G-1**:

1. Write that file's **BASELINE HISTORY** back over its generated Change History table
2. Classify this run's change to that file with the table below
3. Bump from that file's **BASELINE VERSION**, never from the reset `1.0.0`
4. Write the result to frontmatter `version` and add exactly one Change History row

| Change                                    | Bump  |
| ----------------------------------------- | ----- |
| Decided approach discarded                | MAJOR |
| Phase / commit / decision criterion added | MINOR |
| Clarification, rationale, typo            | PATCH |

If `based-on` cites an older `specifications.md` than **SPEC VERSION**, update it.
Treat the refresh as at least PATCH.

See docs/.deckrd/rules/deckrd-rule-document-versioning.md.

---

## Input

Specifications of the session's active module:

```bash
<docs_dir>/<namespace>/<module>/specifications/specifications.md
```

`@` marks a file reference:

```bash
/deckrd impl @specifications/specifications.md
```

With split specifications, read all split files:

```bash
/deckrd impl @specifications/specifications-<area>.md
```

## Output

Create: `<docs_dir>/<namespace>/<module>/implementation/implementation.md`

When explicitly split: `implementation-1.md`, `implementation-2.md`, ...

## Prompt & Documents

Use this prompt and template.

> Note:
> The implementation plan defines **phase and commit decomposition**.
> It bridges specifications to tasks.

```bash
deckrd/assets/
       ├── prompts/implementation.prompt.md
       └── templates/implementation.template.md
```

## Script

Execute: [generate-doc.sh](../../scripts/subcommands/generate-doc.sh)

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @implementation "@specifications/specifications*.md" --lang <DOC_LANG> --output "implementation/implementation.md"
```

> **Note**: `@` resolves to the active module's document path:
> `<docs_dir>/<namespace>/<module>/specifications/specifications*.md`
> The glob covers both a single file and split files.

## Session Update

After completion, update `<local_dir>/session.json`:

```json
{
  "current_step": "impl",
  "completed": ["module", "req", "spec", "impl"],
  "documents": {
    "requirements": "requirements.md",
    "specifications": "specifications.md",
    "implementation": "implementation.md",
    "implementation_files": ["implementation.md"]
  }
}
```

When split, list all files in `implementation_files` and set `implementation` to the latest:

```json
{
  "implementation": "implementation-2.md",
  "implementation_files": ["implementation-1.md", "implementation-2.md"]
}
```

## Next Step

Run `tasks`.
