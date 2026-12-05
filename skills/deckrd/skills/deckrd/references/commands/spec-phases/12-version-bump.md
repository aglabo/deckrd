---
title: "spec Phase 12: Version Bump"
description: Restore each file's baseline history and bump its version after user approval
---

<!-- markdownlint-disable line-length -->

## Phase 12: Version Bump

## Standalone Invocation

```bash
/deckrd spec --phase version-bump
```

## Preconditions

| Input                                  | Source   | If missing                                 |
| -------------------------------------- | -------- | ------------------------------------------ |
| Phase 11 user approval                 | Phase 11 | Run Phase 11 first                         |
| BASELINE VERSION / BASELINE HISTORY    | Phase 8  | Read from Context Ledger; else run Phase 8 |
| REQ VERSION                            | Phase 1  | Read from Context Ledger; else run Phase 1 |
| DICTIONARY TERMS / DICTIONARY BASELINE | Phase 9  | Read from Context Ledger; else run Phase 9 |

## Steps

Do not bump during the Phase 11 review loop. Restore and bump after approval.

Bump the dictionary first, then the specs: specs cite its final version.

### Step 12-1: Universal Dictionary

When Phase 9 created or updated `universal-dictionary.md`:

- No **DICTIONARY BASELINE** (first creation): keep `1.0.0` and the initial row
- Otherwise write the baseline Change History back.
  Then bump from the baseline version per the table below, and add exactly one row

| Change                                           | Bump  |
| ------------------------------------------------ | ----- |
| Meaning of a definition changed, term deprecated | MAJOR |
| Term added, structural change (item added, etc.) | MINOR |
| Clarification, relation / evidence added, typo   | PATCH |

The dictionary's Change History row MUST name the impact-checked documents.
Take them from DICTIONARY TERMS. The row MUST also state the result. If Phase 9 was skipped, leave the dictionary untouched.

### Step 12-2: Specification Files

On approval, run this for **every file** written in Phase 10.
That is each split file and `specifications-index.md`, not only `specifications.md`. Each is versioned independently.

**No baseline** (first generation): keep `1.0.0` and the initial row.

**Baseline captured in Step 8-4**:

1. Write that file's **BASELINE HISTORY** back over its generated Change History table
2. Classify this run's change to that file with the table below
3. Bump from that file's **BASELINE VERSION**, never from the reset `1.0.0`
4. Write the result to frontmatter `version` and add exactly one Change History row

| Change                           | Bump  |
| -------------------------------- | ----- |
| Behavior removed or redefined    | MAJOR |
| Spec rule / DD / edge case added | MINOR |
| Clarification, rationale, typo   | PATCH |

If `based-on` cites an older version than **REQ VERSION**, update it.
Treat the refresh as at least PATCH.

Check whether `dictionary` cites an older version than the Step 12-1 final version.
This is always so when Step 12-1 bumped. If so, update it.
Set `universal-dictionary.md v<final version>`.
Treat the refresh as at least PATCH. Files without a `dictionary` line need no change.

Skipping any file is a defect: downstream documents cannot identify its revision.

See docs/.deckrd/rules/deckrd-rule-document-versioning.md.

## Output

Every spec file has a bumped `version` and one new Change History row.
Every `dictionary` reference cites the final dictionary version.

## Next Phase

[Phase 13: Second Opinion via Codex](13-second-opinion.md)

If skipping Phase 13, return to Session Update in `spec.md`.
