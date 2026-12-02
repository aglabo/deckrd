---
title: "Deckrd Rule: Document Model"
description: "A unified model that defines the design chain, ID numbering, document naming, and directory layout"
version: 1.9.2
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma,
  ja-technical-writing/ja-no-mixed-period,
  -->

## Deckrd Rule: Document Model

For Deckrd design documents, the ID format, file name, and location are fixed per kind.
These three are always decided together, so this single rule defines them.

`docs/.deckrd/` in this rule refers to the default document root. If the project overrides
the document root, read this path as the configured root.
This substitution applies to every path and every command search target shown in this rule.

## 1. Design Chain

A Deckrd project keeps the following dependency flow.

```text
REQ → SPEC → TASK → IMPL → TEST → COMMIT
```

A downstream document always references upstream IDs. A document with no reference is cut off
from the chain, and the impact range of changes cannot be traced.

`decision-records.md` and `universal-dictionary.md` directly under a module do not belong to any stage of this chain.
Every stage of the chain may reference both of them.
`decision-records.md` is the canonical source of design decisions, and `universal-dictionary.md` is the canonical source
of the terms and concepts shared by all stages
(see [universal-dictionary.md](#universal-dictionarymd-概念の正本)).

## 2. Kind Definitions

| Kind | Role                                            | ID format | File name            | Location                  |
| ---- | ----------------------------------------------- | --------- | -------------------- | ------------------------- |
| REQ  | Defines capabilities the system has             | REQ-XXX   | `req-NNN-<slug>.md`  | `requirements/`           |
| SPEC | Defines behavior and constraints                | SPEC-XXX  | `spec-NNN-<slug>.md` | `specifications/`         |
| TASK | Defines design work for implementation          | TASK-XXX  | `task-NNN-<slug>.md` | `tasks/`                  |
| IMPL | Defines an implementation unit worth one commit | IMPL-XXX  | `impl-NNN-<slug>.md` | `implementation/`         |
| TEST | Defines verification criteria                   | TEST-XXX  | `test-NNN-<slug>.md` | Follows the upstream kind |

The structure of test code that implements the verification criteria defined by TEST follows
[Testing Guidelines](deckrd-rule-testing-guidelines.md).

### File Name Rules

`<prefix>-<number>-<slug>.md`

- `number`: sequence number, zero-padded to 3 digits (`001`, `002`, `003`)
- `slug`: lowercase, kebab-case, with a meaning a human can understand

```text
req-001-cli-input.md
spec-001-cli-input-format.md
task-001-parser-design.md
impl-001-cli-parser.md
test-001-cli-input.md
```

## 3. ID Numbering

- An ID must be unique
- Do not reuse an ID
- A document declares its own ID in frontmatter

```yaml
---
id: REQ-001
title: CLI Input Support
status: approved
---
```

**Only the `id:` declaration in frontmatter counts as numbering.** Referencing an ID in the prose of other
documents is always allowed.

### Namespaces

When the same subject appears in multiple modules, do not reuse the base ID.
Add a namespace segment to the one created later. **Do not renumber the original number.**

```text
REQ-001      base
REQ-F-001    namespace for functional requirements
REQ-NF-001   namespace for non-functional requirements
```

Before introducing a new namespace segment, confirm that it is unused.

```bash
grep -rl "REQ-<new-namespace>-" --include=*.md docs/.deckrd/
```

### 用語の ID (UD)

(Term IDs (UD))

`UD-<章コード>-NNN` is the ID that a module's `universal-dictionary.md` assigns to each term. `<章コード>` is the chapter code.
The namespace is per module. `UD-ST-001` of another module refers to a different thing.
When you reference it from outside the module, add the module path.

- Only the term headings in `universal-dictionary.md` (such as `### UD-<章コード>-NNN <用語>`, where `<用語>` is the term) count
  as numbering. Mentions in other documents are references
- Define one chapter code per dictionary chapter (category). It is 2 to 6 uppercase letters or digits starting with an
  uppercase letter (`ST`, `CON`), and is not duplicated within the module. Write the mapping between chapters and
  chapter codes in the 「章コード」 (Chapter Codes) table at the top of the dictionary
- NNN is a sequence number per chapter code, zero-padded to 3 digits (`UD-ST-001`, `UD-CON-001`). The next number is the
  one after the largest number of that chapter code
- Issue a new ID in the following order.

  1. Choose a suitable chapter for each term
  2. Use the chapter code of that chapter
  3. Use as NNN the number after the largest number of that chapter code

  **Decide which chapter (chapter code), and then which number within that chapter (NNN), in this order**.
  For a term that fits no chapter, do not force it into an existing chapter. Create a new chapter and chapter code
- Do not renumber. For a deprecated term, keep the row, mark it as deprecated, and do not reuse its ID
- Do not change the ID even if you move a term to another chapter. The chapter code is an identifier that shows the
  chapter at the time the ID was issued, and does not necessarily show the current chapter

Detect duplicates by deriving them from the term headings. The output must be empty.

<!-- dprint-ignore -->
```bash
grep -oE "^#{2,6} UD-[A-Z][A-Z0-9]{1,5}-[0-9]{3} " \
  docs/.deckrd/<namespace>/<module>/universal-dictionary.md \
  | awk '{print $2}' | sort | uniq -d
```

What is defined here is limited to document IDs. The first segment (`test_scope`) of the
test case ID assigned to test code cases is not a namespace of this rule. It is declared by
the module's `workspaces/module/module.md`
(see [Testing Guidelines](deckrd-rule-testing-guidelines.md)).

### Duplicate Detection

"IDs are unique" cannot be guaranteed just by reading documents. Do not maintain a hand-written
ledger of assigned IDs. Derive the check from the documents themselves.

Extract all declared IDs and report those numbered two or more times. The output must be empty.

```bash
grep -rhoE "^id:[[:space:]]*\S+" --include=*.md docs/.deckrd/ \
  | tr -c 'A-Za-z0-9-' '\n' \
  | grep -xE "(REQ|SPEC|TASK|IMPL|TEST)(-[A-Z0-9]+)*-[0-9]{3}" \
  | sort | uniq -d
```

If any ID is reported, locate where it is declared.

```bash
grep -rn "<reported ID>" --include=*.md docs/.deckrd/
```

This command has three key points. Dropping any one of them causes missed or false detections.

1. **Limit to declaration sites** (`^id:`). Scanning whole documents mistakes downstream cross-references
   for numbering
2. **Match at token boundaries** (split with `tr -c` and compare with `grep -x`). With partial matching,
   the `001` inside `REQ-F-001` is reported as colliding with `REQ-001`
3. **Count occurrences across all files**. A per-file `sort -u` hides duplicates within the same
   document

## 4. Directory Layout

Put Deckrd artifacts under the initialized document root `docs/.deckrd/`.
Store documents per module, in two levels: namespace and module.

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

Session state is not under the document root. It is in `.local/deckrd/session.json`
(see [Workflow](deckrd-rule-workflow.md)).

`workspaces/module/module.md` holds the module metadata. Put the scope declaration of test case IDs
(`test_scope` / `owns`) here
(see [Testing Guidelines](deckrd-rule-testing-guidelines.md)).
`/deckrd module` generates it, and the test ID check reads it. Although it is under `workspaces/`,
it is not a working file, so do not delete or move it.

The old layout (`module.md` directly under the module directory) is not read. If a file remains in the
old layout, move it to `workspaces/module/module.md`.

`workspaces/` is the place for notes about that module that are kept for the next session.
Put working notes, drafts, investigation results, and design notes here. It is a directory on the same level
as `requirements/` and the others. Do not put reproducible things such as checklists or phase intermediate
artifacts here. Put them in `.local/deckrd/temp/` (see [Three Layers of Working Files](#three-layers-of-working-files)).

The content of `workspaces/` is not part of the design chain. Do not number IDs there, and do not
reference it from downstream documents.
A backup that `/deckrd tasks` writes there keeps its IDs: it is a copy, not a new numbering.

### Files Allowed in a Module Directory

The allowed files are as shown in the following table. Put every other file in `workspaces/`, even if
it is about the module.

| Location                                                     | What may be placed                                                                                            |
| ------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------- |
| Directly under the module directory                          | `decision-records.md`, `universal-dictionary.md` (optional), and the 5 directories shown in the tree above    |
| `requirements/` `specifications/` `tasks/` `implementation/` | File names defined in [2. Kind Definitions](#2-kind-definitions), aggregate files, and index files for splits |
| `workspaces/module/`                                         | `module.md` (put no working files here)                                                                       |

If only the prescribed files are present, a listing shows what may be deleted and what must not be.
When working files are mixed in, there is a risk of deleting or editing them together with official documents by
mistake.

The same applies directly under the document root. Do not put working files about modules there.

Example:

```text
docs/.deckrd/chatlog/normalize/
  requirements/requirements.md
  specifications/specifications.md
  implementation/implementation.md
  tasks/tasks.md
  workspaces/module/module.md
  workspaces/rename-lib-sh-notes.md
  decision-records.md
  universal-dictionary.md
```

Layouts that are not allowed:

```text
docs/.deckrd/chatlog/normalize/
  todo.md                            # working note directly under the module
  requirements/req-draft-memo.md     # draft without the prescribed naming
```

Move both of them to `workspaces/`.

### universal-dictionary.md (概念の正本)

(The canonical source of concepts)

`universal-dictionary.md` is the single canonical source of the terms and concepts shared by all design stages in a
module (requirements, decision records, specifications, implementation, tasks). Having one is optional.
Its purpose is to keep a state where, by consulting the dictionary, every DR and specification interprets the same term
with the same meaning.
If the same term is defined in multiple documents, its meaning drifts between documents. The dictionary defines it in
one place to prevent this.

#### Division of Canonical Sources

| Document                           | What it is canonical for                                                              |
| ---------------------------------- | ------------------------------------------------------------------------------------- |
| `universal-dictionary.md`          | Concept definitions, identity, relations between concepts, perspective, stable UD-IDs |
| `decision-records.md`              | Decisions, reasons, adopted options                                                   |
| `requirements/`, `specifications/` | Requirements, guarantees, conditions, behavior                                        |
| `implementation/`, `tasks/`, tests | Realization and verification based on the settled concepts and specifications         |

- Do not put into a term definition any obligation to act (MUST, SHOULD, and so on), behavioral conditions, scope of
  guarantees, or concrete values such as the start point or length of a period. Write those in the respective documents;
  the dictionary only references them as related rules
- However, keep in the definition the essential properties that identify the concept. For example, that a processing
  right is "the right, among registration processes with the same key, that is allowed to proceed to registration" is
  the meaning itself, not a restatement of a rule
- Consulting the dictionary does not change the boundaries of responsibility of each stage

#### Relation Between the Dictionary and DRs and Specifications

The dictionary is not a substitute for design decisions. However, DRs and specifications are not allowed to use a
concept with a meaning different from the dictionary. Other documents do not redefine the meaning of a term; they
reference it by UD-ID.

- When the dictionary and the text of an Accepted DR conflict, do not silently reinterpret the DR on the ground that the
  dictionary is canonical
- Resolve a conflict by verifying case by case whether the dictionary or the DR is wrong
  - If the dictionary is wrong, fix the dictionary
  - If the DR wording uses a concept inaccurately, fix the wording with `/deckrd dr --refine`. Do not change the meaning
    of the design decision
  - If the design decision itself must change, distinguish it from a wording fix. Record the reason for the change and
    the impact range, and follow the DR procedure (add or replace)
- Until it is resolved, record it in the dictionary as an inconsistency. Record it as resolved only when you have
  checked the revised DR text and confirmed it

**Do not finish by fixing only the dictionary.** Changing a dictionary definition can also change the meaning of the DRs
and specifications that reference it.
Keep the dictionary change and the changes to affected documents consistent within the same change unit.

#### 新しい概念を見つけたとき

(When you find a new concept)

Even after the dictionary is settled, new concepts are found while studying DRs and specifications. In that case, handle
them in the following order.

1. Check whether an existing UD has the concept. Confirm the relations of duplication, inclusion, and distinction
2. Issue a new UD-ID only if an existing concept cannot be reused
3. If the meaning of an existing concept changes, evaluate the impact on referencing documents
4. Make the dictionary and DRs and specifications consistent within the same change unit
5. Confirm in review that the contradiction is resolved, then finalize

#### Items

For each term, create a heading `UD-<章コード>-NNN <用語>`, and under it place a definition paragraph and a bullet list of
items (definition-list form).
Because there are many items and it would become very wide, do not put the term list in a single table.

When the document language is `ja`, use the Japanese item labels and values shown in this section. When it is `en`, use
the English labels of the dictionary template.

| Item                          | Content                                                                                                                                      | Omittable |
| ----------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- | --------- |
| UD-ID                         | Follows [用語の ID (UD)](#用語の-id-ud) (Term IDs)                                                                                           | No        |
| 用語 (Term)                   | The notation used in documents                                                                                                               | No        |
| 定義 (Definition)             | The paragraph right after the heading. The meaning of the concept and the essential properties that identify it                              | No        |
| 抽象度 (Abstraction)          | A level defined by the dictionary (原則 principle, 概念 concept, 状態 state, 判断 decision, 時間 time, 範囲 scope, 具体 concrete, and so on) | No        |
| 立場 (Perspective)            | Whose viewpoint the concept belongs to (クライアント client, サーバー server, 共通 common)                                                   | No        |
| 確定状況 (Settlement)         | One of the 4 categories below                                                                                                                | No        |
| 上位概念 (Broader concept)    | A concept that this concept is a kind of, or a value of                                                                                      | Yes       |
| 構成要素 (Components)         | Concepts that make up this concept                                                                                                           | Yes       |
| 状態 (States)                 | Concepts that represent states this concept takes                                                                                            | Yes       |
| 対立・区別 (Distinguish from) | Concepts with a different meaning that are easy to confuse. This item is not for banning synonyms                                            | Yes       |
| 関連 (Related)                | Related concepts that do not fall under the relations above                                                                                  | Yes       |
| 定義根拠 (Evidence)           | The text that grounds the meaning of the definition                                                                                          | No        |
| 関連規則 (Related rules)      | DR decisions, requirements, or rules that use this concept to set judgments, obligations, guarantees, or concrete values                     | Yes       |

Keep the direction of relations uniform. For broader concept, components, and states, write only the other side as seen
from this term, and do not write the reverse relation.
For example, a term for a state value writes the state concept as its broader concept, and the state concept side does
not list the values.

Show the settlement (確定状況) with the following 4 categories.

| Category                                                      | Meaning                                                                                                |
| ------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| 確定 (Confirmed)                                              | The meaning is settled                                                                                 |
| 確定 (実現可能性は未確認) (Confirmed, feasibility unverified) | The meaning is settled, but it has not been checked whether sibling issues and the like can realize it |
| 未確定 (Unsettled)                                            | The meaning or content is not yet decided                                                              |
| 廃止 (Deprecated)                                             | The term is no longer used. Keep the heading and UD-ID                                                 |

For a deprecated term, write in the definition paragraph the reason for deprecation and the successor UD-ID (if any).

#### Versions

Versions and Change History follow [Document Versioning](deckrd-rule-document-versioning.md). For the dictionary, judge
the increment as follows.

| Part  | Applicable changes                                                                                   |
| ----- | ---------------------------------------------------------------------------------------------------- |
| MAJOR | Change in the meaning of a definition, deprecation of a term                                         |
| MINOR | Addition of a term, structural changes such as adding items                                          |
| PATCH | Clarification of an explanation without changing meaning, supplementing relations or evidence, typos |

#### 整合性の検証

(Consistency verification)

When you create the dictionary, revise the dictionary, or revise a document that references the dictionary, verify the
following 4 points.

| Verification                            | Content                                                                                          | Method                                                 |
| --------------------------------------- | ------------------------------------------------------------------------------------------------ | ------------------------------------------------------ |
| 定義整合性 (Definition consistency)     | The meaning of the same concept does not differ between documents                                | Review                                                 |
| 参照整合性 (Reference consistency)      | The UD-ID exists and points to the intended concept                                              | Machine check and review                               |
| 責務整合性 (Responsibility consistency) | The dictionary does not define obligations and guarantees of DRs or specifications a second time | Review                                                 |
| 変更影響 (Change impact)                | When the dictionary is revised, recheck the documents that reference that UD-ID                  | List referencing sources by machine check, then review |

Machine checks can verify only duplicate IDs, broken references, and the listing of referencing sources. Lint cannot
detect contradictions in meaning, so confirm them in review.

Listing referencing sources:

<!-- dprint-ignore -->
```bash
grep -rn "UD-<章コード>-<NNN>" --include=*.md docs/.deckrd/<namespace>/<module>/
```

When you revise the dictionary, identify the affected documents (DRs, requirements, specifications, implementation,
tasks) by listing the referencing sources, and confirm that decisions and guarantees do not change when read with the
new meaning.
In the dictionary's Change History, record the documents whose impact was checked and the result. If a decision or
guarantee changes, stop the dictionary revision and handle it together with the revision of the relevant documents.

### Three Layers of Working Files

`workspaces/` is not the only place for working files. **Split them into 3 layers by whether git tracks them.**

| Layer          | Location                              | git tracked | What goes there                                                               |
| -------------- | ------------------------------------- | ----------- | ----------------------------------------------------------------------------- |
| Temporary work | `.local/deckrd/temp/`                 | No          | Checklists, phase intermediate artifacts, environment profiles, progress logs |
| Shared notes   | `.local/deckrd/workspaces/`           | Yes         | Notes to keep that belong to no module                                        |
| Module notes   | `docs/.deckrd/<ns>/<mod>/workspaces/` | Yes         | Per-module notes                                                              |

Two questions decide the layer.

1. **Does it need to be kept for the next session?** If No, put it in the temporary work layer
2. If Yes, **does it belong to a specific module?** If it does, module notes; if not, shared notes

Almost all intermediate files generated by commands and agents belong to the temporary work layer.
`codebase-context.md`, `prior-art.md`, `codebase-extraction.md`, and `env-profile.md` are
machine-generated, and can be recreated by running the same command again. If they are put in the same place
as notes written by people, what may be deleted and what must not be get mixed.

The temporary work layer is not tracked by git. **Put only reproducible things there.**
Because it is not tracked, lost files cannot be restored.

The two locations under `.local/deckrd/` are pointed to by `DECKRD_LOCAL_TEMP` and
`DECKRD_LOCAL_WORKSPACES` respectively. If `DECKRD_LOCAL_TEMP` is overridden by an environment variable,
read the path as that value. `DECKRD_LOCAL_WORKSPACES` is always `${DECKRD_LOCAL_DATA}/workspaces` and
cannot be overridden. The shared notes layer is tracked through the allow list in `.local/deckrd/.gitignore`,
so it cannot be placed outside `DECKRD_LOCAL_DATA`.

The override of `DECKRD_LOCAL_TEMP` applies not only to scripts but also to the steps of commands and agents.
The orchestrator passes the resolved absolute path to the delegate as `temp_dir`. A relative path value starts from the
project root.
When you override it, note the following 2 points.

- If you delete the temporary directory, you cannot resume work with `--resume`
- If you specify another directory inside the project, you separately need a setting that excludes that directory from
  git tracking

### When Splitting Specifications

Use one file per area, and always add an index file (see the spec command).

```text
specifications/specifications-index.md
specifications/specifications-auth.md
specifications/specifications-notify.md
```

## Common Rationalizations

| Excuse                                                                                               | Rebuttal                                                                                                                                              |
| ---------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| Gaps in numbers feel bad, so I will renumber                                                         | Upstream IDs are referenced from downstream. If you renumber, the references silently point to different things                                       |
| This ID belonged to a deleted document, so I may reuse it                                            | Past commit messages and history still point to the old ID, and traceability breaks                                                                   |
| Writing a list of assigned IDs in a note is enough                                                   | The note stops being updated. Do not double-manage what can be derived from the documents themselves                                                  |
| Working notes are temporary, so they can go anywhere                                                 | Notes with no fixed location are invisible to others, and the same investigation is repeated                                                          |
| A draft inside requirements/ is part of the design chain, so it may be placed there                  | A file that does not follow the prescribed naming cannot be referenced from downstream. It hides among official documents and gets deleted by mistake |
| Intermediate artifacts are also investigation results, so I will put them in the module's workspaces | Machine-generated files can be recreated by rerunning. Mixed with human-written notes, you cannot tell what may be deleted                            |
| A term table in each document is enough                                                              | If the same term is defined in multiple documents, the meaning drifts at every revision. Put the definition in one place, the dictionary              |
| It is defined in the dictionary, so I may reinterpret rules or DRs based on the dictionary           | The dictionary is canonical for concepts, not for decisions and rules. Verify case by case which side of a conflict is wrong                          |
| I only fixed the dictionary, so I need not look at the referencing documents                         | If the meaning of a definition changes, the guarantees of referencing rules and DRs can change. List the referencing sources and recheck them         |
| Lint passed, so the dictionary and documents are consistent                                          | Lint checks only IDs and references. Consistency of meaning can be confirmed only by review                                                           |
| The dictionary is canonical, so I only need to fix the dictionary                                    | Changing the meaning in the dictionary also changes the meaning of referencing DRs and specifications. Make them consistent in the same change unit   |
| Writing MUST in a term definition saves the effort of writing a rule                                 | An obligation buried in a definition cannot be traced from rule tags or IDs. Write obligations in rules                                               |
