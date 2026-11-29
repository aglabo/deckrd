---
title: impl Command
description: Derive an implementation plan from specifications via wall-hitting workflow
---

## impl Command

<!-- textlint-disable ja-technical-writing/sentence-length,
  ja-technical-writing/no-exclamation-question-mark,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

Derive an implementation plan (phase decomposition and commit decomposition)
from specifications through an interactive wall-hitting workflow.

## Usage

```bash
/deckrd impl [<spec-path>]
```

`<spec-path>` is optional. When omitted, defaults to
`@specifications/specifications.md`.

## Preconditions

- Session must exist with active module
- `spec` must be completed for active module
- At least one `specifications/specifications*.md` must exist

## Execution Flow

```text
Phase A: Spec Reading & Codebase Investigation
Phase B: PoC / Reference PR Check
Phase C: Implementation Direction Drafting
Phase D: User Review & Feedback Loop        ← interactive（無制限ループ）
Phase E: Phase Decomposition Loop           ← interactive（フェーズ分解壁打ち）
Phase F: Commit Decomposition Loop          ← interactive（commit分解壁打ち）
Phase G: Document Generation
```

---

### Phase A: Spec Reading & Codebase Investigation

#### Step A-1: Read Specifications

Read the full specifications document (or all split files if multiple exist)
and extract:

- Feature overview and goals
- All Functional Requirements and their behavioral constraints
- Non-Functional Requirements and design constraints
- Open Questions inherited from the spec phase
- Frontmatter `version` (three-part; required)

Store extracted summary as **SPEC SUMMARY** and the version as **SPEC VERSION**.

#### Step A-2: Investigate Codebase (explore-agent 委譲)

Spawn **explore-agent** (non-blocking) with:

- `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md

- `scope`: `codebase-survey`
- `directory`: project root
- `module`: active module (`active` in `<local_dir>/session.json`)
- `focus`: feature keywords from SPEC SUMMARY
- Role: [`roles/explorer.md`](../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)

The agent writes findings to `<temp_dir>/deckrd-work/codebase-context.md`.
Proceed to Phase B immediately in parallel — do NOT wait for this agent.

Store the agent Summary as **CODEBASE CONTEXT** when it completes:

```text
CODEBASE CONTEXT:
- Relevant modules: ...
- Existing patterns: ...
- Integration points: ...
- Partially implemented: ...
```

---

### Phase B: PoC / Reference PR Check (explore-agent 委譲)

Spawn **explore-agent** (non-blocking, parallel with A-2) with:

- `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md

- `scope`: `prior-art`
- `directory`: project root
- `focus`: feature keywords from SPEC SUMMARY
- Role: [`roles/explorer.md`](../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)

The agent writes findings to `<temp_dir>/deckrd-work/prior-art.md`.

Store the agent Summary as **PRIOR ART** when it completes:

```text
PRIOR ART:
- PoC found: <path or "none">
- Related branches: <list or "none">
- Key decisions from prior work: ...
```

If nothing is found, record `PRIOR ART: none` and continue.

> **Note**: Proceed to Phase C only after **both** A-2 and B agents have completed.

---

### Phase C: Implementation Direction Drafting

Using SPEC SUMMARY + CODEBASE CONTEXT + PRIOR ART, draft an implementation
direction:

1. Implementation unit decomposition — break the feature into distinct
   implementation units
2. Architecture fit — how the units map onto the existing codebase
3. Technical approach — what patterns and techniques to apply
4. Dependency order — which units must be built before others
5. Risk / ambiguity list — unclear points that need user input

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

Present the IMPLEMENTATION DRAFT to the user and collect feedback.

#### Step D-1: Present Summary

Show a structured summary:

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

If the user provides feedback:

- Identify which part of IMPLEMENTATION DRAFT needs revision
- Ask targeted clarifying questions (max 3 per round)
- Update IMPLEMENTATION DRAFT with confirmed changes
- Return to Step D-1

**Termination conditions** (no round limit):

1. User declares "十分", "以上です", "OK", "承認", "done", or equivalent.
2. Stagnation detection: If 2 consecutive rounds produce no changes to IMPLEMENTATION DRAFT,
   YOU MUST ask: "No new changes detected for 2 rounds. Do you approve the current draft? (Y/feedback)"
   This forced confirmation prevents infinite loops.

Unlike spec Phase D (max 3 rounds), this loop continues **without limit**
until the user explicitly approves or stagnation is detected.

Store final user-confirmed state as **CONFIRMED IMPLEMENTATION**.

---

### Phase E: Phase Decomposition Loop

Present a phase decomposition proposal and confirm with the user.

#### Step E-1: Propose Phases

Break CONFIRMED IMPLEMENTATION into implementation phases using these criteria:

- Group units that can be integrated and tested together into one phase
- Consider separating a phase into its own PR if it stands alone
- Build lower-layer components (foundations) in earlier phases

Present as:

```text
[Phase Decomposition]

Phase 1: <title>
  <one-line description of what this phase delivers>

Phase 2: <title>
  <one-line description>

Does this phase breakdown look correct? (Y / feedback)
```

#### Step E-2: Collect Feedback

If the user provides feedback:

- Revise the phase breakdown
- Return to Step E-1

**Termination condition**: User approves with "Y", "OK", "承認", "done",
or equivalent。

Store confirmed phases as **PHASE PLAN**.

---

### Phase F: Commit Decomposition Loop

For each phase in PHASE PLAN, present a commit decomposition and confirm.

#### Step F-1: Propose Commits

Break each phase into commits using these criteria:

- Respect layer order (lower layers first within a phase)
- One concept = one commit
- Tests and their corresponding implementation go in the same commit

Present as:

```text
[Commit Decomposition] Phase 1: <title>

Commit 1: <commit message>
  - <what this commit does>
  - <what this commit does>

Commit 2: <commit message>
  - <what this commit does>

Does this commit breakdown look correct? (Y / feedback)
```

Repeat for each phase, sequentially.

#### Step F-2: Collect Feedback

If the user provides feedback on any phase's commits:

- Revise that phase's commit breakdown
- Re-present the revised phase

**Termination condition per phase**: User approves with "Y", "OK",
"承認", "done", or equivalent。

Store confirmed commits for all phases as **COMMIT PLAN**.

---

### Phase G: Document Generation

#### Step G-1: Determine Output File

Determine whether the implementation should be split into multiple files:

- Single file (default): Use `implementation.md` (no number suffix)
- Multiple files: Use `implementation-<n>.md` only when the specification
  is large and the implementation must be split across multiple files.
  In that case, number sequentially: `implementation-1.md`, `implementation-2.md`, ...

Use numbered files only when the user or Phase E explicitly identifies
multiple independent implementation phases that warrant separate documents.

Record the decision as **OUTPUT FILES**.

`generate-doc.sh` overwrites each output file. The generated document therefore
always carries the template value `version: 1.0.0` and an empty Change History.
For each file in OUTPUT FILES that already exists on disk, copy its frontmatter
`version` and its entire `## Change History` table before generating. Store them
per file as **BASELINE VERSION** and **BASELINE HISTORY**.
Files absent from disk are first generations and have no baseline.

#### Step G-2: Generate Document

Build the combined prompt context from all prior phases:

```text
SPEC SUMMARY:              <Phase A>
SPEC VERSION:              <Phase A>
CODEBASE CONTEXT:          <Phase A>
PRIOR ART:                 <Phase B>
CONFIRMED IMPLEMENTATION:  <Phase D>
PHASE PLAN:                <Phase E>
COMMIT PLAN:               <Phase F>
SPECIFICATIONS:            @specifications/specifications.md
```

In the generated file, `based-on` MUST read `specifications.md v<SPEC VERSION>` —
replace the `{{SPEC_VERSION}}` placeholder. Never leave it literal.

Execute:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @implementation \
  @specifications/specifications.md \
  --lang <DOC_LANG> \
  --output "implementation/implementation.md"
# When split: use implementation-1.md, implementation-2.md, ...
```

Pass all accumulated context so the AI can produce an implementation plan
grounded in the actual codebase and confirmed decisions.

---

### Phase H: Version Bump

Regeneration during the Phase D, E, and F feedback loops does not bump.
Restore and bump after the user approves.

On approval, run the steps below for **every file** in OUTPUT FILES — each of
`implementation-1.md`, `implementation-2.md`, and so on in split mode, not only
`implementation.md` without a number suffix. Each file is versioned independently.

**No baseline** (first generation) — keep `1.0.0` and the initial row.

**Baseline captured in Step G-1**:

1. Write that file's **BASELINE HISTORY** back over its generated Change History table
2. Classify this run's change to that file with the table below
3. Bump from that file's **BASELINE VERSION** — never from the reset `1.0.0`
4. Write the result to frontmatter `version` and add exactly one Change History row

| Change                                    | Bump  |
| ----------------------------------------- | ----- |
| Decided approach discarded                | MAJOR |
| Phase / commit / decision criterion added | MINOR |
| Clarification, rationale, typo            | PATCH |

If `based-on` cites an older `specifications.md` version than **SPEC VERSION**,
update it and treat the refresh as at least PATCH.

See docs/.deckrd/rules/deckrd-rule-document-versioning.md.

---

## Input

Read specifications document from session's active module:

```bash
docs/.deckrd/<namespace>/<module>/specifications/specifications.md
```

The `@` prefix indicates file reference:

```bash
/deckrd impl @specifications/specifications.md
```

When split specifications exist, read all split files:

```bash
/deckrd impl @specifications/specifications-<area>.md
```

## Output

Create: `docs/.deckrd/<namespace>/<module>/implementation/implementation.md`

When the implementation is explicitly split across multiple files,
use numbered files: `implementation-1.md`, `implementation-2.md`, ...

## Prompt & Documents

Use prompt and template for writing implementation plan.

> Note:
> Implementation plan defines **phase and commit decomposition**.
> It bridges specifications to executable tasks.

```bash
deckrd/assets/
       ├── prompts/implementation.prompt.md
       └── templates/implementation.template.md
```

## Script

Execute: [generate-doc.sh](../../scripts/subcommands/generate-doc.sh)

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @implementation @specifications/specifications.md --lang <DOC_LANG> --output "implementation/implementation.md"
```

> **Note**: The `@` prefix resolves to the active module's document path:
> `docs/.deckrd/<namespace>/<module>/specifications/specifications.md`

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

When the implementation is split into multiple files, list all files
in `implementation_files` and set `implementation` to the latest:

```json
{
  "implementation": "implementation-2.md",
  "implementation_files": ["implementation-1.md", "implementation-2.md"]
}
```

## Next Step

Run `tasks` to derive executable tasks from implementation plan.
