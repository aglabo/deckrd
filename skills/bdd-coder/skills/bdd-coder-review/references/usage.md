---
title: bdd-coder-review Usage
description: Invocation examples, when to use each form, and related documents
---

<!-- textlint-disable
  ja-technical-writing/sentence-length -->

## bdd-coder-review Usage

## Examples

```bash
# Review uncommitted changes (most common — right after /bdd-coder:bdd-coder)
/bdd-coder:bdd-coder-review

# Review the whole branch before opening a PR (base resolved automatically)
/bdd-coder:bdd-coder-review --branch

# Review the whole branch against an explicit base
/bdd-coder:bdd-coder-review --branch develop

# Review specific files
/bdd-coder:bdd-coder-review src/parser.ts src/parser.spec.ts

# Review with an explicit task ID and coverage command
/bdd-coder:bdd-coder-review T-01-02-01 --coverage-cmd "pnpm run test:coverage"

# Review with the task ID of a natural-language task (N- form)
/bdd-coder:bdd-coder-review N-03-01-02
```

## When to Use

| Trigger                                        | Recommended form |
| ---------------------------------------------- | ---------------- |
| `/bdd-coder:bdd-coder` finished, before commit | (no arguments)   |
| Before opening a PR                            | `--branch`       |
| A specific file feels over-complex             | explicit paths   |

Inside `/bdd-coder:bdd-coder`, Phase 4 already runs this review; invoking it manually is unnecessary there.

## `task_id` Resolution

The `task_id` in the report header is resolved as follows:

Argument → `<ID>` from the file name `<ID>.checklist.md` of `bdd_coder.checklist` in `<local_dir>/session.json`
→ `N/A`, in that order.

`<local_dir>` is the value of `DECKRD_LOCAL_DATA` (`.local/deckrd` by default), as an absolute path.

`<ID>` is a `T-XX-YY[-ZZ]` or `N-XX-YY[-ZZ]` ID (`-ZZ` is optional).
Without the argument, use `N/A` if `session.json` or its `bdd_coder` key is missing, `checklist` is `null`,
or the file name does not have this form.
The entry stays after its task is done, so the checklist ID applies only when every reviewed file
is listed in the `### Changed Files` section of that checklist, compared as paths relative to the repository root.
Leave `tasks.md` files out of this comparison: bdd-coder edits them but never lists them.
If the checklist or the section is missing, use `N/A`.

`N/A` is normal, not an error: an aggregate review spanning several tasks has no single task ID.

## Reference

- Task ID forms and checklist paths: [bdd-coder/references/checklist-paths.md](../../bdd-coder/references/checklist-paths.md)
- Role: [roles/code-reviewer.md](../../bdd-coder/references/roles/code-reviewer.md)
- CRAP formula and thresholds: [bdd-coder/assets/test-quality.md](../../bdd-coder/assets/test-quality.md)
- Phase 4 in the BDD flow: [bdd-coder/references/phases/quality-gate.md](../../bdd-coder/references/phases/quality-gate.md)
