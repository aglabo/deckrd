---
title: "spec Phase 11: External Spec Review & Cleanup"
description: Strip implementation detail and requirements restatement from each generated file
---

<!-- textlint-disable
    ja-technical-writing/no-exclamation-question-mark,
    ja-technical-writing/sentence-length,
    ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## Phase 11: External Spec Review & Cleanup (max 2 rounds)

## Standalone Invocation

```bash
/deckrd spec --phase spec-review
```

## Preconditions

| Required input                       | Produced by | If missing         |
| ------------------------------------ | ----------- | ------------------ |
| Generated files in `specifications/` | Phase 10    | Run Phase 10 first |

## Steps

After all specification files are written, review each file.
Ensure each file contains **only external specification content**.

### Step 11-1: Self-Scan

Read each generated file and flag every passage that matches a removal criterion:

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

If `universal-dictionary.md` exists, confirm the following according to the section
「整合性の検証」 of the rule (`deckrd-rule-document-model.md`). `<章コード>` means the chapter code.

| Check                    | What to confirm                                                                                                        | Method        |
| ------------------------ | ---------------------------------------------------------------------------------------------------------------------- | ------------- |
| Reference integrity      | Every `UD-<章コード>-NNN` in the specifications exists as a dictionary heading and points to the intended concept      | Machine check |
| Definition integrity     | The specifications do not use a dictionary term with another meaning and do not redefine it                            | Review        |
| Responsibility integrity | The dictionary does not duplicate definitions of the obligations, guarantees, or concrete values of the specifications | Review        |

Detect broken references with the following command. The output MUST be empty.

<!-- dprint-ignore -->
```bash
MODULE_DOCS_DIR="$(bash "<DECKRD_SKILL_DIR>/scripts/subcommands/module-docs.sh" --dir)" || exit 1
dict="$MODULE_DOCS_DIR/universal-dictionary.md"
[[ -f "$dict" ]] || exit 1
comm -23   <(grep -rhoE "UD-[A-Z][A-Z0-9]{1,5}-[0-9]{3}" "$MODULE_DOCS_DIR/specifications/" | sort -u)   <(grep -oE "^#{2,6} UD-[A-Z][A-Z0-9]{1,5}-[0-9]{3} " "$dict" | awk '{print $2}' | sort -u)
```

Include the findings in the presentation of Step 11-2. If you find a new concept that is not in the dictionary,
do not define it in the specification. Either return to Phase 9 and add it to the dictionary,
or record it in Section 7 (Open Questions) as a candidate to add to the dictionary.

### Step 11-2: Present Findings to User

For each flagged passage, present a concise diff-style summary:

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

If no issues found:

```text
[Spec Review] No external-spec violations found in <filename>.
```

### Step 11-3: Apply Changes

For each accepted removal or rewrite:

1. Edit the file in-place
2. If a passage was rewritten, append the original as an impl note:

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

1. User approves all changes with "Y", "OK", "承認", or equivalent
2. 2 rounds completed — record any remaining disputed items in Section 7 (Open Questions)

## Output

Cleaned specification files, and the user's approval that gates Phase 12.

## Next Phase

[Phase 12: Version Bump](12-version-bump.md)
