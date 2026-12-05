---
title: "spec Phase 2: PoC / Reference PR Check"
description: Survey prior art — proof-of-concept code, related branches, and earlier decisions
---

<!-- markdownlint-disable line-length -->

## Phase 2: PoC / Reference PR Check (delegate to explore-agent)

## Standalone Invocation

```bash
/deckrd spec --phase prior-art
```

## Preconditions

| Input       | Source  | If missing                                 |
| ----------- | ------- | ------------------------------------------ |
| REQ SUMMARY | Phase 1 | Read from Context Ledger; else run Phase 1 |

## Steps

Spawn **explore-agent** (non-blocking, parallel with Step 1-2) with:

- `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
- `scope`: `prior-art`
- `directory`: project root
- `focus`: feature keywords from REQ SUMMARY
- Role: [`roles/explorer.md`](../../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)

It writes findings to `<temp_dir>/deckrd-work/prior-art.md`.

On completion, store its Summary as **PRIOR ART**:

```text
PRIOR ART:
- PoC found: <path or "none">
- Related branches: <list or "none">
- Key decisions from prior work: ...
```

If nothing is found, record `PRIOR ART: none` and continue.

> **Note**: Proceed to Phase 3 only after **both** the Step 1-2 agent and this agent complete.

## Output

Append **PRIOR ART** to the Context Ledger.

## Next Phase

[Phase 3: Design Direction Drafting](03-design-draft.md)
