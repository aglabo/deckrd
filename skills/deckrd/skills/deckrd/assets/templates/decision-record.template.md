---
title: "Decision Records: {{MODULE_ID}}"
module: "{{MODULE_ID}}"
status: Active
version: 1.0.0
created: "{{DATE}}"
---

> This document records architectural and design decisions.
> It is non-normative and exists to preserve rationale.

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length  -->

<!--
Writing rules: references/guidelines/decision-record-authoring.md (single source of truth).
Optional frontmatter `based-on: requirements.md vX.Y.Z` if DRs depend on a requirements version.
Keep `based-on` at the latest upstream version; update only after checking the DRs against it (E-6).
Every DR section, including the last, ends with `---` (A-3).
-->

---

## DR-01: {{DECISION_TITLE}} - {{YYYY-MM-DD HH:MM:SS}}

**Phase**: {{PHASE}}
**Status**: Accepted

<!-- Phase:  req | spec | impl | tasks | review-harden -->
<!-- Status: Proposed | Accepted | Deprecated | Partially superseded by DR-NN (scope) | Superseded by DR-NN -->
<!-- Optional, only when this DR replaces another one (guideline E-1):
**Supersedes**: DR-NN (scope that is replaced)
-->

### Context

{{CONTEXT}}

<!-- Project facts verified in code or primary sources. Why now? (C-1, C-3) -->

### Decision

{{DECISION}}

<!-- State definitively (D-6). Number several decisions on one theme:
1. 決定 1: ...
2. 決定 2: ...
Must survive swapping the implementation (D-4). -->

### Scope

- Applies to: {{SCOPE}}
- Not decided here:
  - {{NOT_DECIDED}} → {{DELEGATED_TO}}

### Alternatives Considered

- {{OPTION_A}}. {{REJECTION_REASON_A}}
- {{OPTION_B}}. {{REJECTION_REASON_B}}

<!-- Every alternative ends with why it was rejected (D-7). -->

### Rationale

{{RATIONALE}}

### Consequences

- Positive:
  - {{POSITIVE_1}}
- Negative:
  - {{NEGATIVE_1}}
- Revisit Trigger:
  - {{REVISIT_TRIGGER}}

<!-- Optional. If present, Status MUST be Proposed (G-1).
### Open Questions

- {{OPEN_QUESTION}}
-->

### Related

- {{RELATED_FILE}}: {{RELATED_ID}}
- GitHub Issue: {{ISSUE_REF}}

---

<!--
Append after the last DR (above `## Deleted Decision Records` if present, else above `## Change History`).
IDs are sequential, never reused: DR-01, DR-02, ... List deleted IDs in a
`## Deleted Decision Records` table (| ID | Title | Reason |) placed above `## Change History`.

Versioning (SemVer, see docs/.deckrd/rules/deckrd-rule-document-versioning.md):
  MINOR — a new DR is added
  PATCH — an existing DR's wording or rationale is clarified
  MAJOR — an accepted DR is superseded, reversed, or deleted

Frontmatter `version` equals the newest Change History row.
One version bump per commit: merge into an uncommitted row instead of adding one (E-4).
-->

## Change History

| Date     | Version | Description                           |
| -------- | ------- | ------------------------------------- |
| {{DATE}} | 1.0.0   | Initial release with DR-01: {{TITLE}} |
