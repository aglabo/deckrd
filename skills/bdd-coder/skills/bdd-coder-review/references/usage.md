---
title: bdd-coder-review Usage
description: Invocation examples, when to use each form, and related documents
---

## bdd-coder-review Usage

## Examples

```bash
# Review uncommitted changes (most common)
/bdd-coder:bdd-coder-review

# Review the whole branch before opening a PR (base resolved automatically)
/bdd-coder:bdd-coder-review --branch

# Review the whole branch against an explicit base
/bdd-coder:bdd-coder-review --branch develop

# Review specific files
/bdd-coder:bdd-coder-review src/parser.ts src/parser.spec.ts

# Review with an explicit task ID and coverage command
/bdd-coder:bdd-coder-review T-01-02-01 --coverage-cmd "pnpm run test:coverage"
```

## When to Use

| Trigger                                        | Recommended form |
| ---------------------------------------------- | ---------------- |
| `/bdd-coder:bdd-coder` finished, before commit | (no arguments)   |
| Before opening a PR                            | `--branch`       |
| A specific file feels over-complex             | explicit paths   |

Phase 4 of `/bdd-coder:bdd-coder` already runs this review. Manual invocation is unnecessary there.

## Reference

- Role: [roles/code-reviewer.md](../../bdd-coder/references/roles/code-reviewer.md)
- Metric definitions and thresholds: [bdd-coder/assets/code-metrics.md](../../bdd-coder/assets/code-metrics.md)
- Measurement Role: [roles/metrics-analyzer.md](../../bdd-coder/references/roles/metrics-analyzer.md)
- Phase 4 in the BDD flow: [bdd-coder/references/phases/quality-gate.md](../../bdd-coder/references/phases/quality-gate.md)
