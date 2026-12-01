---
title: "Deckrd Rule: Document Versioning"
description: "SemVer numbering rules for Deckrd documents and synchronization with Change History"
version: 1.1.1
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  -->

## Deckrd Rule: Document Versioning

Manage versions of Deckrd documents that have a Change History with SemVer.

Targets:

- `requirements.md`
- `specifications.md`
- `implementation.md`
- `decision-records.md`

## Format

A version must have the 3-part form `MAJOR.MINOR.PATCH`.

```yaml
---
version: 1.0.0
---
```

`version: 1.0` is invalid. A 2-part version breaks the correspondence between the frontmatter and the
Change History table, so fix it to the 3-part form.

The first version is `1.0.0`.

## Increment Rules

The only criterion is one point: "**does what gets built change?**"

| Part  | Example       | Applicable changes                                                                                   |
| ----- | ------------- | ---------------------------------------------------------------------------------------------------- |
| MAJOR | 1.4.2 → 2.0.0 | Deleting a requirement, discarding an adopted policy, redefining the scope                           |
| MINOR | 1.4.2 → 1.5.0 | Adding requirements, acceptance criteria, or DRs; a decision that settles what to implement          |
| PATCH | 1.4.2 → 1.4.3 | Clarification, supplementing evidence, Open Question, typos. Anything that does not change substance |

A review that only records findings is PATCH. It becomes MINOR when the findings are turned into decisions.

## Synchronization

The frontmatter `version` must match the latest row of the Change History table.
Every time you raise the version, always add one row to Change History.

Do not raise it for regeneration during a command's review loop. The document stays at `1.0.0` until the
user approves it, and the version is raised from changes made after approval.

```markdown
| Date       | Version | Description       |
| ---------- | ------- | ----------------- |
| 2026-08-12 | 1.0.0   | Initial release   |
| 2026-08-12 | 1.0.1   | Clarify REQ-F-003 |
| 2026-08-12 | 1.1.0   | Add REQ-F-004     |
```

### One Version per Commit

Raise only one version per commit. If there is already an uncommitted version bump, do not add a new row.

1. Use the committed version (the frontmatter of `git show HEAD:<file>`) as the base
2. Raise it only once from the base, by the largest increment among the uncommitted changes and the changes you are
   about to make
3. Merge the rows after the last committed row into one row. Write both changes in Description

```markdown
<!-- Committed: 2.2.0. refine was run twice before committing -->

| 2026-11-09 | 2.2.1 | Refine DR-01..DR-16: clarify wording | ← OK (1 row)

| 2026-11-09 | 2.2.1 | Refine DR-03..DR-16: clarify wording | ← NG (2 rows)
| 2026-11-09 | 2.2.2 | Refine DR-01..DR-16: clarify wording |
```

If the file is not yet committed, keep it at `1.0.0` and add the changes to the first version row.
This section does not apply to files not managed by git.

## References Between Documents

A downstream document references the upstream version in frontmatter.

```yaml
based-on: requirements.md v1.2.0
```

The referenced version must have the 3-part form, and must actually exist in the Change History of the
upstream document.

## Common Rationalizations

| Excuse                                             | Rebuttal                                                                                        |
| -------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| It is a small edit, so PATCH is fine               | The criterion is not size. Adding one requirement is MINOR even if it is one line               |
| There are many edits, so I will raise MINOR        | Even 100 clarifications that add no requirement remain PATCH                                    |
| A version is just a label                          | Downstream documents pin to it. If it is wrong, traceability breaks                             |
| I will reconcile the history table later in one go | A version update with no record makes it impossible to tell which version a reference points to |
