---
title: "spec Phase 9: Universal Dictionary"
description: Extract the module's terms and concepts and create or update universal-dictionary.md before the specifications are generated
---

<!-- markdownlint-disable line-length -->

## Phase 9: Universal Dictionary

## Standalone Invocation

```bash
/deckrd spec --phase dictionary
```

## Preconditions

| Input                                           | Source    | If missing                                    |
| ----------------------------------------------- | --------- | --------------------------------------------- |
| `requirements/requirements.md`                  | `req`     | Run `req` first                               |
| REQ SUMMARY / CONFIRMED DESIGN                  | Phase 1-4 | Read from Context Ledger; else run that phase |
| EXTERNAL DESIGN NOTES / API・FUNCTION DECISIONS | Phase 5-7 | Read from Context Ledger; MAY omit if absent  |
| `decision-records.md` (module root, if present) | `dr`      | Omit if absent                                |

## Rule

For dictionary rules, follow these sections of `docs/.deckrd/rules/deckrd-rule-document-model.md`.
They cover structure, UD-ID assignment, versioning, and consistency verification:

- 「Term IDs (UD)」 (legacy: 「用語の ID (UD)」)
- 「universal-dictionary.md (concept source of truth)」 (legacy: 「universal-dictionary.md (概念の正本)」)

**Read them before starting this phase.**

The dictionary sits at the module root:

```bash
<docs_dir>/<namespace>/<module>/universal-dictionary.md
```

Create it by default. The rules make it optional: the user may skip it in Step 9-3.

## Steps

### Step 9-1: Read the Existing Dictionary

If `universal-dictionary.md` exists:

- Save its frontmatter `version` and entire `## Change History` table as **DICTIONARY BASELINE**
- Note the existing UD-IDs and terms (for the Step 9-5 loss check)

Otherwise this is first creation, with no baseline.

### Step 9-2: Extract Term Candidates

Extract terms and concepts whose meaning multiple documents or steps should share.
Sources:

- REQ SUMMARY / CONFIRMED DESIGN / EXTERNAL DESIGN NOTES
- API DECISIONS / FUNCTION DECISIONS
- `decision-records.md`

Match each candidate against existing UDs.
Follow the rule's 「When you find a new concept」 procedure.
(legacy: 「新しい概念を見つけたとき」)
Then classify:

| Class        | Meaning                                       | Handling                                                              |
| ------------ | --------------------------------------------- | --------------------------------------------------------------------- |
| Reuse        | An existing UD has the concept                | Use its UD-ID                                                         |
| New          | No existing UD fits or can be reused          | Pick the fitting chapter; assign the next number after its code's max |
| Changed      | The meaning of an existing definition changes | List referrers and assess impact                                      |
| Inconsistent | Dictionary and an Accepted DR disagree        | Do not reinterpret; record in the dictionary's inconsistency section  |

Do not extract:

- General words used within a single document only
- Implementation identifiers (function names, type names, file paths)

For Changed candidates, list referrers and note affected documents:

```bash
grep -rn "UD-<章コード>-<NNN>" --include=*.md "<docs_dir>/<namespace>/<module>/"
```

### Step 9-3: Confirm with the User

Present the candidates and get approval.

```text
[Universal Dictionary] <namespace>/<module>

NEW:
  UD-CON-004 処理権     (概念 / サーバー / 確定)
  UD-ST-001 処理中      (状態 / サーバー / 未確定)
REUSE:
  UD-CON-001 登録キー
CHANGED:
  UD-CON-002 登録要求   — 定義に「再送」を含める (影響: DR-03, specifications.md)
INCONSISTENT:
  UD-CON-003 有効期間   — DR-05 の記述と食い違う

Create / update universal-dictionary.md with these terms? (Y / edit / skip)
```

- `Y`: fix the approved list as **DICTIONARY TERMS**
- `edit`: apply the user's comments and re-present (max 2 times)
- `skip`: do not create or update. Record `DICTIONARY TERMS: skipped` in the ledger.
  Go to Phase 10.
  Phase 10 still references an existing dictionary

With a Changed term, MUST NOT fix only the dictionary. Ask the user to choose.
Either revise the affected DRs and requirements in the same change, or stop the dictionary revision.

### Step 9-4: Generate the Dictionary

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @universal-dictionary \
  "@requirements/requirements.md" \
  "@universal-dictionary.md" \
  "@decision-records.md" \
  - \
  --lang <DOC_LANG> \
  --output "universal-dictionary.md" <<'DECKRD_CONTEXT'
<DICTIONARY TERMS, CONFIRMED DESIGN, EXTERNAL DESIGN NOTES, API / FUNCTION DECISIONS>
DECKRD_CONTEXT
```

Pass the free-text context on stdin with `-` and a quoted heredoc (`<<'DECKRD_CONTEXT'`).
Never put it inside a double-quoted argument: the shell would run any backticks or `$(...)` in it.
Close the heredoc on a line holding only `DECKRD_CONTEXT`; write nothing else on that line.
`@universal-dictionary.md` is the existing dictionary (EXISTING DICTIONARY).
Drop it, or `@decision-records.md`, only when that file does not exist.

`generate-doc.sh` overwrites the output. Existing UD content must be carried over from the passed existing dictionary.
This covers headings, definitions, and deprecation records.

### Step 9-5: Machine Check

Detect duplicate UD-IDs. Output MUST be empty.

```bash
grep -oE "^#{2,6} UD-[A-Z][A-Z0-9]{1,5}-[0-9]{3} " "<docs_dir>/<namespace>/<module>/universal-dictionary.md" \
  | awk '{print $2}' | sort | uniq -d
```

Confirm every UD-ID noted in Step 9-1 remains as a heading; deprecated terms keep their headings.
If any UD-ID is gone, redo from Step 9-4.

Do not version bump here; Phase 12 does it after user approval.

## Output

- `universal-dictionary.md` (not created or updated if skipped)
- Append **DICTIONARY TERMS** and **DICTIONARY BASELINE** to the Context Ledger.
  With Changed terms, include the affected documents in DICTIONARY TERMS

## Next Phase

[Phase 10: Document Generation](10-generate.md)
