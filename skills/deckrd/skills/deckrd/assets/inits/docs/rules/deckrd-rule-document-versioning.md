---
title: "Deckrd Rule: Document Versioning"
description: "SemVer rules for Deckrd documents and synchronization with Change History"
version: 1.1.1
---

## Deckrd Rule: Document Versioning

Version Deckrd documents that have a Change History with SemVer.

Targets:

- `requirements.md`
- `specifications.md`
- `implementation.md`
- `decision-records.md`
- `universal-dictionary.md`

## Format

The version MUST have three parts: `MAJOR.MINOR.PATCH`. The first version is `1.0.0`.
`version: 1.0` is invalid.

```yaml
---
version: 1.0.0
---
```

## Increment rules

The only criterion is "**does what gets built change?**". Size and count of edits do not matter.

| Part  | Example       | Changes                                                                            |
| ----- | ------------- | ---------------------------------------------------------------------------------- |
| MAJOR | 1.4.2 → 2.0.0 | Removing requirements, discarding an adopted policy, redefining scope              |
| MINOR | 1.4.2 → 1.5.0 | Adding requirements, acceptance criteria, or DRs; decisions settling what to build |
| PATCH | 1.4.2 → 1.4.3 | Clarification, added rationale, Open Question, typo; no change in substance        |

A review that only records findings is PATCH. Turning a finding into a decision is MINOR.

## Synchronization

Frontmatter `version` MUST match the latest Change History row.
Add one row for each version bump.

Do not bump on regeneration inside a command's review loop.
The document stays `1.0.0` until the user approves. Bump from changes made after approval.

```markdown
| Date       | Version | Description       |
| ---------- | ------- | ----------------- |
| 2026-08-12 | 1.0.0   | Initial release   |
| 2026-08-12 | 1.0.1   | Clarify REQ-F-003 |
| 2026-08-12 | 1.1.0   | Add REQ-F-004     |
```

### One version per commit

Bump only once per commit. If an uncommitted bump exists, do not add a row.

1. Base on the committed version (frontmatter of `git show HEAD:<file>`).
2. Bump once from the base by the largest increment among uncommitted and upcoming changes.
3. Merge rows after the last committed row into one. Write both changes in Description.

```markdown
<!-- committed: 2.2.0. refine ran twice before committing -->

| 2026-11-09 | 2.2.1 | Refine DR-01..DR-16: clarify wording | ← OK (1 row)

| 2026-11-09 | 2.2.1 | Refine DR-03..DR-16: clarify wording | ← NG (2 rows)
| 2026-11-09 | 2.2.2 | Refine DR-01..DR-16: clarify wording |
```

If the file is not committed yet, keep `1.0.0` and add the changes to the initial row.
This section does not apply to files not managed by git.

## References between documents

A downstream document references the upstream version in frontmatter.

```yaml
based-on: requirements.md v1.2.0
```

The referenced version MUST have three parts and exist in the upstream Change History.

## Common Rationalizations

| Excuse                                     | Rebuttal                                                                                |
| ------------------------------------------ | --------------------------------------------------------------------------------------- |
| It is a small edit, so PATCH is fine       | Size is not the criterion. Adding one requirement is MINOR even if it is one line       |
| There are many edits, so I will bump MINOR | A hundred clarifications that add no requirement are still PATCH                        |
| A version is just a label                  | Downstream documents pin to it. A wrong one breaks traceability                         |
| I will reconcile the history table later   | An unrecorded version bump makes it impossible to tell which revision a reference means |
