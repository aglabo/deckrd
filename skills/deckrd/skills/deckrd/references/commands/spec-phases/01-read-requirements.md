---
title: "spec Phase 1: Requirements Reading & Codebase Investigation"
description: Read the requirements document and survey the codebase before drafting a design
---

<!-- textlint-disable
    ja-technical-writing/no-exclamation-question-mark,
    ja-technical-writing/sentence-length,
    ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## Phase 1: Requirements Reading & Codebase Investigation

## Standalone Invocation

```bash
/deckrd spec --phase read-requirements
```

## Preconditions

| Required input                 | Produced by | If missing      |
| ------------------------------ | ----------- | --------------- |
| `requirements/requirements.md` | `req`       | Run `req` first |

## Steps

### Step 1-1: Read Requirements

Read `requirements/requirements.md` in full and extract:

- Feature overview and goals
- All Functional Requirements (FR-xx) and their intent
- Non-Functional Requirements and constraints
- Stakeholders and usage scenarios
- Open Questions inherited from the req phase
- Frontmatter `version` (three-part; required)

Store extracted summary as **REQ SUMMARY** and the version as **REQ VERSION**.

### Step 1-2: Investigate Codebase (delegated to explore-agent)

Spawn **explore-agent** (non-blocking) with:

- `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
- `scope`: `codebase-survey`
- `directory`: project root
- `module`: active module (`active` in `<local_dir>/session.json`)
- `focus`: feature keywords from REQ SUMMARY
- Role: [`roles/explorer.md`](../../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)

The agent writes findings to `<temp_dir>/deckrd-work/codebase-context.md`.
Proceed to Phase 2 immediately in parallel — do NOT wait for this agent.

Store the agent Summary as **CODEBASE CONTEXT** when it completes:

```text
CODEBASE CONTEXT:
- Relevant modules: ...
- Existing patterns: ...
- Integration points: ...
- Partially implemented: ...
```

## Output

Create the ledger directory before the first write — Phase 1 is the first writer, and
this two-level module path does not exist on a fresh module:

```bash
mkdir -p "<temp_dir>/deckrd-work/<namespace>/<module>"
```

Append **REQ SUMMARY**, **REQ VERSION**, and **CODEBASE CONTEXT** to the Context Ledger.

## Next Phase

[Phase 2: PoC / Reference PR Check](02-prior-art.md)
