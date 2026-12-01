---
title: "spec Phase 2: PoC / Reference PR Check"
description: Survey prior art — proof-of-concept code, related branches, and earlier decisions
---

<!-- textlint-disable
    ja-technical-writing/no-exclamation-question-mark,
    ja-technical-writing/sentence-length,
    ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## Phase 2: PoC / Reference PR Check (delegated to explore-agent)

## Standalone Invocation

```bash
/deckrd spec --phase prior-art
```

## Preconditions

| Required input | Produced by | If missing                                            |
| -------------- | ----------- | ----------------------------------------------------- |
| REQ SUMMARY    | Phase 1     | Read from the Context Ledger. If missing, run Phase 1 |

## Steps

Spawn **explore-agent** (non-blocking, parallel with Step 1-2) with:

- `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
- `scope`: `prior-art`
- `directory`: project root
- `focus`: feature keywords from REQ SUMMARY
- Role: [`roles/explorer.md`](../../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)

The agent writes findings to `<temp_dir>/deckrd-work/prior-art.md`.

Store the agent Summary as **PRIOR ART** when it completes:

```text
PRIOR ART:
- PoC found: <path or "none">
- Related branches: <list or "none">
- Key decisions from prior work: ...
```

If nothing is found, record `PRIOR ART: none` and continue.

> **Note**: Proceed to Phase 3 only after **both** the Step 1-2 agent and this agent have completed.

## Output

Append **PRIOR ART** to the Context Ledger.

## Next Phase

[Phase 3: Design Direction Drafting](03-design-draft.md)
