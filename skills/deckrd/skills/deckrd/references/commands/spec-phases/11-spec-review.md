---
title: "spec Phase 11: External Spec Review & Cleanup"
description: Strip implementation detail and requirements restatement from each generated file
---

<!-- markdownlint-disable line-length -->

## Phase 11: External Spec Review & Cleanup (max 2 rounds)

## Standalone Invocation

```bash
/deckrd spec --phase spec-review
```

## Preconditions

| Input                                | Source   | If missing         |
| ------------------------------------ | -------- | ------------------ |
| Generated files in `specifications/` | Phase 10 | Run Phase 10 first |

## Steps

Review every generated file: each MUST contain **only external specification content**.

### Step 11-1: Self-Scan

Flag every passage matching a removal criterion:

| Criterion                | Examples                                                                                                   | Action                            |
| ------------------------ | ---------------------------------------------------------------------------------------------------------- | --------------------------------- |
| Implementation detail    | Function names, type signatures, file paths, class names                                                   | Remove or rewrite                 |
| Requirements restatement | Sentences copied verbatim from `requirements.md`; FR/NFR bullet re-listing                                 | Remove                            |
| Notes / impl hints       | `<!-- impl: ... -->`, `> Note for impl:` comments                                                          | **Keep** (pass-through to `impl`) |
| Missing class            | A row in Sections 3–5 with an empty or unknown `Class`                                                     | Suggest a class                   |
| Misclassification        | A caller-observable item marked `Guarantee`; an internal property marked `Contract`                        | Suggest the correct class         |
| Extension overreach      | An `Extension` row with an implementation obligation, or with no source in REQUIREMENTS / confirmed design | Rewrite or remove                 |

Classes follow "Item Classification" in `assets/prompts/specifications.prompt.md`.

**Do NOT remove:**

- Behavioral rules expressed in declarative form
- Edge cases and invariants
- Interface contracts (pre/post-conditions without code)
- Cross-unit interaction ordering
- Notes explicitly marked as implementation hints
- `Extension` rows that have a source (they record scope excluded from `impl` and `tasks`)

### Step 11-1b: Dictionary Consistency

If `universal-dictionary.md` exists, verify the table below.
Follow 「Consistency verification」 (legacy: 「整合性の検証」) in `deckrd-rule-document-model.md`.

| Check          | Verify                                                                                 | Method  |
| -------------- | -------------------------------------------------------------------------------------- | ------- |
| Reference      | Every `UD-<章コード>-NNN` in the specs is a dictionary heading with the intended sense | Machine |
| Definition     | Specs neither use a term in another sense nor redefine it                              | Review  |
| Responsibility | The dictionary does not duplicate spec obligations, guarantees, or concrete values     | Review  |

Detect broken references. Output MUST be empty.

```bash
dict="<docs_dir>/<namespace>/<module>/universal-dictionary.md"
comm -23   <(grep -rhoE "UD-[A-Z][A-Z0-9]{1,5}-[0-9]{3}" "<docs_dir>/<namespace>/<module>/specifications/" | sort -u)   <(grep -oE "^#{2,6} UD-[A-Z][A-Z0-9]{1,5}-[0-9]{3} " "$dict" | awk '{print $2}' | sort -u)
```

Include findings in Step 11-2. For a new concept missing from the dictionary, do not define it in the spec.
Return to Phase 9 to add it, or record it in Section 7 (Open Questions) as a dictionary candidate.

### Step 11-2: Present Findings to User

Present each flagged passage as a concise diff-style summary:

```bash
[Spec Review] specifications-auth.md

REMOVE (implementation detail):
  Line 42: "calls authenticate() function and checks return value"
  → Suggest: "performs authentication and evaluates the result"
  Accept? (Y / keep / custom)

REMOVE (requirements restatement):
  Line 67: "FR-03: The system SHALL validate email format"
  → This duplicates requirements.md FR-03. Remove?
  Accept? (Y / keep)
```

No issues:

```bash
[Spec Review] No external-spec violations found in <filename>.
```

### Step 11-3: Apply Changes

For each accepted change:

1. Edit the file in-place
2. For a rewrite, append the original as an impl note:

   ```yaml
   <!-- impl-note: original said "calls authenticate() function" -->
   ```

3. After all files are cleaned, show a final summary:

   ```bash
   [Cleanup Complete]
   - specifications-auth.md: 2 removed, 1 rewritten
   - specifications-notify.md: no changes
   ```

**Termination conditions:**

1. User approves all changes with "Y" / "OK" / "承認" (approve) or equivalent
2. 2 rounds completed: record disputed items in Section 7 (Open Questions)

## Output

Cleaned specification files, and the user's approval that gates Phase 12.

## Next Phase

[Phase 12: Version Bump](12-version-bump.md)
