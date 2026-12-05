---
title: "Deckrd Rule: Document Model"
description: "Unified model for the design chain, ID assignment, document naming, and directory layout"
version: 1.9.1
---

## Deckrd Rule: Document Model

`docs/.deckrd/` here means the default document root.
If the project overrides the root, read it as the configured root.
This covers every path and command search target.

## 1. Design chain

```text
REQ → SPEC → TASK → IMPL → TEST → COMMIT
```

A downstream document MUST reference an upstream ID.

`decision-records.md` and `universal-dictionary.md` directly under a module are not chain stages.
Every stage may reference both.

- `decision-records.md`: canonical for design decisions.
- `universal-dictionary.md`: canonical for shared terms and concepts.

See [universal-dictionary.md](#universal-dictionarymd-concept-source-of-truth).

## 2. Types

| Type | Role                                         | ID format | File name            | Location                  |
| ---- | -------------------------------------------- | --------- | -------------------- | ------------------------- |
| REQ  | Defines capabilities the system has          | REQ-XXX   | `req-NNN-<slug>.md`  | `requirements/`           |
| SPEC | Defines behavior and constraints             | SPEC-XXX  | `spec-NNN-<slug>.md` | `specifications/`         |
| TASK | Defines design work for implementation       | TASK-XXX  | `task-NNN-<slug>.md` | `tasks/`                  |
| IMPL | Defines an implementation unit of one commit | IMPL-XXX  | `impl-NNN-<slug>.md` | `implementation/`         |
| TEST | Defines verification criteria                | TEST-XXX  | `test-NNN-<slug>.md` | Follows the upstream type |

Structure test code for TEST criteria per [Testing Guidelines](deckrd-rule-testing-guidelines.md).

### File name rules

`<prefix>-<number>-<slug>.md`

- `number`: sequence, 3-digit zero-padded (`001`)
- `slug`: lowercase kebab-case, meaningful to a human

Example: `req-001-cli-input.md`

## 3. Assigning IDs

- IDs MUST be unique.
- Never reuse IDs.
- Never renumber existing IDs (e.g. to close gaps); downstream documents reference them.
- A document declares its own ID in frontmatter.

```yaml
---
id: REQ-001
title: CLI Input Support
status: approved
---
```

Only the frontmatter `id:` declaration assigns an ID.

Referencing an ID in other documents' prose is always allowed.

### Namespaces

If the same subject appears in multiple modules, do not reuse the base ID.
Add a namespace segment to the one created later. **Do not renumber the original.**

```text
REQ-001      base
REQ-F-001    functional requirement namespace
REQ-NF-001   non-functional requirement namespace
```

Before introducing a namespace segment, confirm it is unused.

```bash
grep -rl "REQ-<new-namespace>-" --include=*.md docs/.deckrd/
```

### Term IDs (UD)

A module's `universal-dictionary.md` gives each term an ID: `UD-<章コード>-NNN`.
`<章コード>` is the chapter code.
The namespace is per module: `UD-ST-001` in another module is something else.
Add the module path when referencing from outside the module.

- Only term headings in `universal-dictionary.md` assign an ID: `### UD-<章コード>-NNN <用語>` (`<用語>` = term).
  Mentions elsewhere are references.
- One chapter code per dictionary chapter (category).
  - Form: 2-6 uppercase letters and digits. Starts with a letter (`ST`, `CON`).
  - Unique in the module.
- Map chapters to codes in the 「章コード」 ("Chapter Codes") table at the top of the dictionary.
- NNN: 3-digit zero-padded sequence per chapter code (`UD-ST-001`, `UD-CON-001`).
- Issue a new ID in this order. **Decide the chapter (code) first, then NNN.**
  1. Choose the fitting chapter for the term.
  2. Use its code.
  3. NNN = highest number of that code + 1.
- If a term fits no chapter, do not force it. Create a new chapter and code.
- Do not renumber. Keep a retired term's entry, mark it 廃止 (Deprecated), and never reuse its ID.
- Do not change the ID when a term moves chapters. The code shows the chapter at issue time.

Detect duplicates from term headings. The output MUST be empty.

```bash
grep -oE "^#{2,6} UD-[A-Z][A-Z0-9]{1,5}-[0-9]{3} " \
  docs/.deckrd/<namespace>/<module>/universal-dictionary.md \
  | awk '{print $2}' | sort | uniq -d
```

This section covers only document IDs.
The first segment (`test_scope`) of test case IDs is not a namespace of this rule.
The module's `workspaces/module/module.md` declares it
(see [Testing Guidelines](deckrd-rule-testing-guidelines.md)).

### Duplicate detection

Reading cannot guarantee unique IDs.
Never hand-maintain a ledger of assigned IDs. Derive the check from the documents.

List declared IDs assigned twice or more. The output MUST be empty.

```bash
grep -rhoE "^id:[[:space:]]*\S+" --include=*.md docs/.deckrd/ \
  | tr -c 'A-Za-z0-9-' '\n' \
  | grep -xE "(REQ|SPEC|TASK|IMPL|TEST)(-[A-Z0-9]+)*-[0-9]{3}" \
  | sort | uniq -d
```

Locate a reported ID:

```bash
grep -rn "<reported ID>" --include=*.md docs/.deckrd/
```

Keep all three in the command:

1. **Declarations only** (`^id:`). Otherwise cross-references count as assignments.
2. **Token-boundary matching** (`tr -c`, `grep -x`). Otherwise `REQ-F-001` collides with `REQ-001`.
3. **Count across all files.** Per-file `sort -u` hides duplicates within one document.

## 4. Directory layout

Place artifacts under the initialized document root `docs/.deckrd/`, per namespace and module.

```text
docs/.deckrd/
  <namespace>/
    <module>/
      requirements/
      specifications/
      implementation/
      tasks/
      workspaces/
        module/
          module.md
      decision-records.md
      universal-dictionary.md   # optional
```

Session state is in `.local/deckrd/session.json`, not under the document root
(see [Workflow](deckrd-rule-workflow.md)).

`workspaces/module/module.md` holds module metadata.
It includes the test ID scope declaration (`test_scope` / `owns`).
See [Testing Guidelines](deckrd-rule-testing-guidelines.md).
`/deckrd module` generates it and the test ID check reads it.
It is not a working file. Never delete or move it.

The old layout (`module.md` directly under the module directory) is not read.
Move it to `workspaces/module/module.md`.

`workspaces/` (sibling of `requirements/`) holds module notes for later sessions.
Examples: work notes, drafts, research results, design notes.
Do not put things you can generate again (checklists, phase intermediates) there. Put them in `.local/deckrd/temp/`
(see [Three layers of working files](#three-layers-of-working-files)).

`workspaces/` contents are not part of the design chain.
Do not assign IDs to them or reference them from downstream documents.

### Files allowed in module directories

Only these are allowed. Put all other files in `workspaces/`.

| Location                                                     | Allowed                                                                                    |
| ------------------------------------------------------------ | ------------------------------------------------------------------------------------------ |
| Directly under the module directory                          | `decision-records.md`, `universal-dictionary.md` (optional), the 5 directories in the tree |
| `requirements/` `specifications/` `tasks/` `implementation/` | File names in [2. Types](#2-types), aggregate files, index files for splits                |
| `workspaces/module/`                                         | `module.md` (no working files)                                                             |

Never place module working files directly under the document root either.

Forbidden placement (move both into `workspaces/`):

```text
docs/.deckrd/chatlog/normalize/
  todo.md                            # work note directly under the module
  requirements/req-draft-memo.md     # draft not following the naming rule
```

### universal-dictionary.md (concept source of truth)

`universal-dictionary.md` is the single canonical source of terms and concepts.
All the module's design stages share it.
The stages run from requirements and DRs to specifications, implementation, and tasks.
It is optional.
Define each term only there, so every DR and spec reads it with the same meaning.

#### Division of canonical sources

| Document                           | Canonical for                                                                         |
| ---------------------------------- | ------------------------------------------------------------------------------------- |
| `universal-dictionary.md`          | Concept definitions, identity, relations between concepts, perspective, stable UD-IDs |
| `decision-records.md`              | Decisions, reasons, chosen options                                                    |
| `requirements/`, `specifications/` | Requirements, guarantees, conditions, behavior                                        |
| `implementation/`, `tasks/`, tests | Realization and verification based on settled concepts and specs                      |

- Do not put these in definitions:
  - MUST/SHOULD obligations
  - behavioral conditions and guarantee scope
  - concrete values (e.g. period start points and lengths)

    Write them in their documents. The dictionary only references them as related rules.
- Keep identifying essential properties in the definition.
  Example of a meaning, not a restated rule (a processing right):

  - "the right to proceed to registration among same-key registrations"
- Referencing the dictionary does not change stage responsibility boundaries.

#### Dictionary, DRs, and specs

The dictionary does not replace design decisions.
DRs and specs MUST NOT use a concept with a meaning different from the dictionary.
Other documents do not redefine terms. They reference them by UD-ID.

- The dictionary may conflict with a DR that is Accepted.
  Do not silently reinterpret that decision because the dictionary is canonical.
- Verify case by case which is wrong, then resolve:
  - Dictionary wrong: fix it.
  - DR wording uses a concept inaccurately: fix it with `/deckrd dr --refine`.
    Keep the decision's meaning.
  - Decision must change: distinguish this from a wording fix.
    Record reason and impact, and follow the DR procedure (add or replace).
- Until resolved, record it in the dictionary as an inconsistency.
  Record it as resolved only after checking the revised DR text.

Never fix only the dictionary.

A definition change can change the meaning of referencing DRs and specs.
Align them in the same change.

#### When you find a new concept

1. Check whether an existing UD covers it (duplication, inclusion, distinction).
2. Issue a new UD-ID only if no existing concept is reusable.
3. If an existing concept's meaning changes, assess impact on referencing documents.
4. Align the dictionary and DRs/specs in the same change.
5. Settle it only after review confirms the contradiction is resolved.

#### Items

Write each term in this order (definition list form):

1. Heading `UD-<章コード>-NNN <用語>`
2. Definition paragraph
3. Bullet list of items

Do not list terms in one table.

| Item                          | Content                                                                                                   | Omit |
| ----------------------------- | --------------------------------------------------------------------------------------------------------- | ---- |
| UD-ID                         | Follows [Term IDs (UD)](#term-ids-ud)                                                                     | No   |
| 用語 (Term)                   | Notation used in documents                                                                                | No   |
| 定義 (Definition)             | Paragraph right after the heading: meaning and essential identifying properties                           | No   |
| 抽象度 (Abstraction)          | Levels the dictionary defines (principle, concept, state, decision, time, scope, concrete, etc.)          | No   |
| 立場 (Perspective)            | Whose viewpoint (client / server / common)                                                                | No   |
| 確定状況 (Settlement)         | One of the 4 values below                                                                                 | No   |
| 上位概念 (Broader concept)    | Concept this one is a kind or value of                                                                    | Yes  |
| 構成要素 (Components)         | Concepts that make up this one                                                                            | Yes  |
| 状態 (States)                 | Concepts representing states this one takes                                                               | Yes  |
| 対立・区別 (Distinguish from) | Easily confused concepts with different meaning. Not for banning synonyms                                 | Yes  |
| 関連 (Related)                | Related concepts not covered above                                                                        | Yes  |
| 定義根拠 (Evidence)           | Passage grounding the definition                                                                          | No   |
| 関連規則 (Related rules)      | DR decisions, requirements, rules using this concept to set decisions, obligations, guarantees, or values | Yes  |

Relation items: `上位概念`, `構成要素`, `状態`.
Write only the counterpart seen from this term. Never write the reverse.
E.g. a state value lists the state concept as `上位概念`. The state concept does not enumerate values.

Settlement (`確定状況`) values:

| Value                                                         | Meaning                                                          |
| ------------------------------------------------------------- | ---------------------------------------------------------------- |
| 確定 (Confirmed)                                              | Meaning is settled                                               |
| 確定 (実現可能性は未確認) (Confirmed, feasibility unverified) | Settled; feasibility not yet checked against sibling issues etc. |
| 未確定 (Unsettled)                                            | Meaning or content is not yet decided                            |
| 廃止 (Deprecated)                                             | No longer used. Keep heading and UD-ID                           |

For a retired term, write the reason and successor UD-ID (if any) in the definition paragraph.

#### Versions

Versions and Change History follow [Document Versioning](deckrd-rule-document-versioning.md).
Dictionary increments:

| Part  | Changes                                                                       |
| ----- | ----------------------------------------------------------------------------- |
| MAJOR | Change of a definition's meaning, retiring a term                             |
| MINOR | Adding terms, structural changes such as adding items                         |
| PATCH | Clarification without meaning change, added relations or evidence, typo fixes |

#### Consistency verification

Verify when creating or revising the dictionary, or revising documents that reference it.

| Verification               | Content                                                         | Method                                       |
| -------------------------- | --------------------------------------------------------------- | -------------------------------------------- |
| Definition consistency     | A concept's meaning does not differ between documents           | Review                                       |
| Reference consistency      | UD-IDs exist and point to the intended concept                  | Machine check and review                     |
| Responsibility consistency | Dictionary does not duplicate DR/spec obligations or guarantees | Review                                       |
| Change impact              | Recheck documents referencing a revised UD-ID                   | List referrers by machine check, then review |

Machine checks cover only duplicate IDs, broken references, and referrer listing.
Check semantic contradictions by review; lint cannot.

List referrers:

```bash
grep -rn "UD-<章コード>-<NNN>" --include=*.md docs/.deckrd/<namespace>/<module>/
```

On revision:

1. Identify affected documents from the list.
   Check every design stage, DRs included.
2. Check decisions and guarantees do not change under the new meaning.
3. Record checked documents and results in the dictionary's Change History.
4. If decisions or guarantees change, stop and revise the dictionary together with those documents.

### Three layers of working files

**Split working files into 3 layers by git tracking.**

| Layer        | Location                              | git tracked | Contents                                                             |
| ------------ | ------------------------------------- | ----------- | -------------------------------------------------------------------- |
| Temporary    | `.local/deckrd/temp/`                 | No          | Checklists, phase intermediates, environment profiles, progress logs |
| Shared notes | `.local/deckrd/workspaces/`           | Yes         | Notes to keep that belong to no module                               |
| Module notes | `docs/.deckrd/<ns>/<mod>/workspaces/` | Yes         | Per-module notes                                                     |

Placement:

1. **Must it survive to the next session?** If no: temporary layer.
2. **Does it belong to a specific module?** Yes: module notes. No: shared notes.

Almost all intermediate files from commands or agents are temporary.
`codebase-context.md`, `prior-art.md`, `codebase-extraction.md`, and `env-profile.md` are machine-generated.

**Put only things you can generate again in the temporary layer.** Lost files are not restored.

- `DECKRD_LOCAL_TEMP` and `DECKRD_LOCAL_WORKSPACES` point to the two directories under `.local/deckrd/`.
- An environment variable may override `DECKRD_LOCAL_TEMP`; use that value.
- `DECKRD_LOCAL_WORKSPACES` is always `${DECKRD_LOCAL_DATA}/workspaces` and cannot be overridden.
  The allowlist in `.local/deckrd/.gitignore` tracks it.
  So it cannot be outside `DECKRD_LOCAL_DATA`.
- Apply a `DECKRD_LOCAL_TEMP` override to command and agent procedures too, not only scripts.
- The orchestrator passes the resolved absolute path to the delegate as `temp_dir`.
- Relative values start from the project root.

When overriding:

- Deleting the temporary directory prevents resuming with `--resume`.
- Another directory inside the project needs separate configuration to exclude it from git.

### Splitting specifications

One file per area, always with an index file (see the spec command).

```text
specifications/specifications-index.md
specifications/specifications-auth.md
```

## Common Rationalizations

| Excuse                                                                         | Rebuttal                                                                                                                     |
| ------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------- |
| Gaps in numbering look bad, so I will renumber                                 | Downstream documents reference upstream IDs. Renumbering makes references silently point to something else                   |
| This ID belonged to a deleted document, so I can reuse it                      | Past commit messages and history still point to the old ID, and traceability breaks                                          |
| Keeping a list of assigned IDs in a memo is enough                             | Memos stop being updated. Do not double-manage what can be derived from the documents                                        |
| Work notes are temporary, so they can go anywhere                              | Notes without a fixed place are invisible to others, and the same investigation is repeated                                  |
| A draft in requirements/ is part of the design chain, so it may stay there     | Files that break the naming rules cannot be referenced downstream. They hide among real documents and get deleted by mistake |
| Intermediate output is also investigation, so it goes in the module workspaces | Machine output can be regenerated. Mixed with human notes, you cannot tell what is safe to delete                            |
| A term table in each document is enough                                        | Defining a term in several documents shifts its meaning on every revision. Keep the definition in one place: the dictionary  |
| It is defined in the dictionary, so I may reinterpret rules or DRs from it     | The dictionary is canonical for concepts, not for decisions or rules. Verify each discrepancy to find which side is wrong    |
| I only fixed the dictionary, so referring documents need no look               | A changed definition can change what referring rules and DRs guarantee. List the referrers and recheck them                  |
| Lint passed, so the dictionary and documents are consistent                    | Lint checks only IDs and references. Only review can check consistency of meaning                                            |
| The dictionary is canonical, so fixing only the dictionary is enough           | Changing a meaning there also changes the meaning of the DRs and specs that reference it. Align them in the same change      |
| Writing MUST in a term definition saves writing a rule                         | An obligation buried in a definition cannot be traced by rule band or ID. Write obligations in rules                         |
