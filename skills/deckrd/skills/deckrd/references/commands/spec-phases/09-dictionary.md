---
title: "spec Phase 9: Universal Dictionary"
description: Extract the module's terms and concepts and create or update universal-dictionary.md before the specifications are generated
---

<!-- textlint-disable
    ja-technical-writing/no-exclamation-question-mark,
    ja-technical-writing/sentence-length,
    ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## Phase 9: Universal Dictionary

## Standalone Invocation

```bash
/deckrd spec --phase dictionary
```

## Preconditions

| Required input                                                            | Produced by | If missing                                                               |
| ------------------------------------------------------------------------- | ----------- | ------------------------------------------------------------------------ |
| `requirements/requirements.md`                                            | `req`       | Run `req` first                                                          |
| REQ SUMMARY / CONFIRMED DESIGN                                            | Phase 1-4   | Read from the Context Ledger. If missing, run the phase that produces it |
| EXTERNAL DESIGN NOTES / API and FUNCTION DECISIONS                        | Phase 5-7   | Read from the Context Ledger. If missing, you may proceed without them   |
| `decision-records.md` (directly under the module directory, if it exists) | `dr`        | If it does not exist, omit it                                            |

## Rule

For the dictionary structure, UD-ID numbering, versions, and consistency checks, follow the sections
「用語の ID (UD)」 and 「universal-dictionary.md (概念の正本)」 of `docs/.deckrd/rules/deckrd-rule-document-model.md`.
**Read them before you start this phase.**

Put the dictionary directly under the module directory.

```bash
docs/.deckrd/<namespace>/<module>/universal-dictionary.md
```

Create the dictionary by default. However, the rule makes it optional, and the user can choose to skip it in Step 9-3.

## Steps

### Step 9-1: Read the Existing Dictionary

If `universal-dictionary.md` exists:

- Save the frontmatter `version` and the entire `## Change History` table as **DICTIONARY BASELINE**
- Note the list of existing UD-IDs and terms (Step 9-5 uses it to check that none disappeared)

If it does not exist, this is the first creation, and there is no baseline.

### Step 9-2: Extract Term Candidates

Extract terms and concepts from REQ SUMMARY, CONFIRMED DESIGN, EXTERNAL DESIGN NOTES, API DECISIONS,
FUNCTION DECISIONS, and `decision-records.md`. Extract those whose meaning several documents and phases should share.

Compare each candidate with the existing UDs by the procedure in the rule section `新しい概念を見つけたとき`.
Then classify it as one of the following.

| Class           | Meaning                                                | Handling                                                                                                    |
| --------------- | ------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------- |
| Reuse           | An existing UD has the same concept                    | Use the existing UD-ID as it is                                                                             |
| New             | No existing UD matches, and none can be reused         | Choose the chapter that fits the term. Issue the UD-ID that follows the highest number of that chapter code |
| Changed meaning | The meaning of an existing UD definition changes       | List the references and assess the impact                                                                   |
| Inconsistency   | The dictionary and the text of an Accepted DR disagree | Do not reinterpret the DR to fit. Record it in the inconsistency section of the dictionary                  |

Do not extract:

- General words that matter only inside one document
- Implementation identifiers such as function names, type names, and file paths

For a candidate with a changed meaning, list the references and note the affected documents.
(`<章コード>` is the chapter code.)

```bash
MODULE_DOCS_DIR="$(bash "<DECKRD_SKILL_DIR>/scripts/subcommands/module-docs.sh" --dir)" || exit 1
grep -rn "UD-<章コード>-<NNN>" --include=*.md "$MODULE_DOCS_DIR/"
```

### Step 9-3: Confirm with the User

Present the list of candidates to the user and get approval.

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

- `Y`: Fix the approved list as **DICTIONARY TERMS**
- `edit`: Apply the user's comments and present the list again (at most 2 times)
- `skip`: Do not create or update the dictionary. Record `DICTIONARY TERMS: skipped` in the ledger and go to Phase 10.
  If a dictionary already exists, use it unchanged as a reference in Phase 10

If the list contains a changed meaning, you MUST NOT fix only the dictionary. Ask the user whether to revise
the affected DRs and requirements in the same change unit, or to stop the dictionary revision.

### Step 9-4: Generate the Dictionary

The script takes only one context argument, so pass the context on stdin.
`<namespace>/<module>` must be the active module of the session.
Both the input and the output resolve from it.
Read every document before the pipeline starts.
A missing file then stops the run before any overwrite:

```bash
DOCS="<DECKRD_SKILL_DIR>/scripts/subcommands/module-docs.sh"
DICT="$(bash "$DOCS" universal-dictionary)" || exit 1
DRS="$(bash "$DOCS" decision-records)" || exit 1
REQ_DOC="$(bash "$DOCS" requirements)" || exit 1
{
  cat <<'DECKRD_CONTEXT'
DICTIONARY TERMS:
<approved list>
CONFIRMED DESIGN:
<Phase 4>
EXTERNAL DESIGN NOTES:
<Phase 5>
API DECISIONS:
<Phase 6>
FUNCTION DECISIONS:
<Phase 7>
DECKRD_CONTEXT
  if [[ -n $DICT ]]; then printf 'EXISTING DICTIONARY:\n%s\n' "$DICT"; fi
  if [[ -n $DRS ]]; then printf 'DECISION RECORDS:\n%s\n' "$DRS"; fi
  printf 'REQUIREMENTS:\n%s\n' "$REQ_DOC"
} |
  bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @universal-dictionary \
    --lang <DOC_LANG> \
    --output "universal-dictionary.md"
```

The existing dictionary is read before the script overwrites it.

`generate-doc.sh` overwrites the output file. Have the AI carry over the existing UD headings, definitions,
and deprecation records from the existing dictionary that you passed as context.

### Step 9-5: Machine Check

Detect duplicate UD-IDs. The output MUST be empty.

```bash
MODULE_DOCS_DIR="$(bash "<DECKRD_SKILL_DIR>/scripts/subcommands/module-docs.sh" --dir)" || exit 1
[[ -f "$MODULE_DOCS_DIR/universal-dictionary.md" ]] || exit 1
grep -oE "^#{2,6} UD-[A-Z][A-Z0-9]{1,5}-[0-9]{3} " "$MODULE_DOCS_DIR/universal-dictionary.md" \
  | awk '{print $2}' | sort | uniq -d
```

Confirm that every existing UD-ID noted in Step 9-1 still remains as a heading.
A deprecated term also keeps its heading. If any UD-ID disappeared, redo from Step 9-4.

Do not bump the version here. Bump it in Phase 12, after the user approves.

## Output

- `universal-dictionary.md` (not created or updated when skipped)
- Append **DICTIONARY TERMS** and **DICTIONARY BASELINE** to the Context Ledger.
  If any meaning changed, include the list of affected documents in DICTIONARY TERMS

## Next Phase

[Phase 10: Document Generation](10-generate.md)
