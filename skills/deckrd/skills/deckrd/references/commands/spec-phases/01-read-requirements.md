---
title: "spec Phase 1: Requirements Reading & Codebase Investigation"
description: Read the requirements document and survey the codebase before drafting a design
---

<!-- markdownlint-disable line-length -->

## Phase 1: Requirements Reading & Codebase Investigation

## Standalone Invocation

```bash
/deckrd spec --phase read-requirements
```

## Preconditions

| Input                          | Source | If missing      |
| ------------------------------ | ------ | --------------- |
| `requirements/requirements.md` | `req`  | Run `req` first |

## Steps

### Step 1-1: Read Requirements

Read all of `requirements/requirements.md` and extract:

- Feature overview and goals
- All Functional Requirements (FR-xx) and their intent
- Non-Functional Requirements and constraints
- Stakeholders and usage scenarios
- Open Questions inherited from the req phase
- Frontmatter `version` (three-part; required)

Store the summary as **REQ SUMMARY**, the version as **REQ VERSION**.

### Step 1-2: Investigate Codebase (delegate to explore-agent)

Spawn **explore-agent** (non-blocking) with:

- `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
- `scope`: `codebase-survey`
- `directory`: project root
- `module`: active module (`active` in `<local_dir>/session.json`)
- `focus`: feature keywords from REQ SUMMARY
- Role: [`roles/explorer.md`](../../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)

It writes findings to `<temp_dir>/deckrd-work/codebase-context.md`.
Start Phase 2 immediately in parallel; do NOT wait.

On completion, store its Summary as **CODEBASE CONTEXT**:

```text
CODEBASE CONTEXT:
- Relevant modules: ...
- Existing patterns: ...
- Integration points: ...
- Partially implemented: ...
```

## Output

Before the first write, create the ledger directory.
Phase 1 writes first; the directory is absent on a fresh module.

```bash
mkdir -p "<temp_dir>/deckrd-work/<namespace>/<module>"
```

Append **REQ SUMMARY**, **REQ VERSION**, and **CODEBASE CONTEXT** to the Context Ledger.

## Next Phase

[Phase 2: PoC / Reference PR Check](02-prior-art.md)
