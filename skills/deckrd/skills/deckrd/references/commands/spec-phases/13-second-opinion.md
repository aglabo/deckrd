---
title: "spec Phase 13: Second Opinion via Codex"
description: Get an independent review of the specifications before transitioning to impl
---

<!-- markdownlint-disable line-length -->

## Phase 13: Second Opinion via Codex

## Standalone Invocation

```bash
/deckrd spec --phase second-opinion
```

## Preconditions

| Input                         | Source   | If missing         |
| ----------------------------- | -------- | ------------------ |
| Version-bumped specifications | Phase 12 | Run Phase 12 first |

## Steps

After Phase 12, invoke `/deckrd:deckrd-review spec` before `impl`.

**REQUIRED** when the specifications:

- Reference external systems or third-party APIs heavily
- Define data persistence or schema contracts
- Introduce new module boundaries or public interfaces

Otherwise **RECOMMENDED** before every `spec → impl` transition.

**Execution:**

```bash
/deckrd:deckrd-review spec
```

Focus: balanced (correctness, completeness, consistency of behavioral contracts).

**Handling findings:**

- Accept: note which findings to act on before running `impl`
- Reject: always give a rationale; silent rejection is not allowed
- Revisions required: return to Phase 10, regenerate, then re-run Phases 11-13

See `docs/.deckrd/rules/deckrd-rule-second-opinion.md` for the full rule.

## Output

Accepted findings recorded, and the decision to proceed to `impl`.

## Next Phase

Final phase. Return to Session Update in `spec.md`.

[spec Command](../spec.md)
