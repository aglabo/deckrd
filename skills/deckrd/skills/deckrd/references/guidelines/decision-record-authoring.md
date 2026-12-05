---
title: "DR Authoring Guideline"
description: "What a Decision Record (DR) keeps and leaves out. Canonical source for dr-writer, dr-refiner, and reviewers"
version: 1.5.1
---

<!-- markdownlint-disable line-length -->

## DR Authoring Guideline

This file is the single source of truth for writing Decision Records (DR).
dr-writer ([Role](../roles/dr-writer.md)), dr-refiner ([Role](../roles/dr-refiner.md)), and DR reviewers use only this file as the standard.
Prompts and command definitions MUST NOT copy its rule text.

## 1. What a DR is

A DR is a non-normative, long-lived record of why something was decided.
Append DRs to one `<modulePath>/decision-records.md` per module.
Do not put short-lived information in a DR.

### Boundaries with other documents

| Document            | Holds                            | Relation to DR                                                 |
| ------------------- | -------------------------------- | -------------------------------------------------------------- |
| requirements        | Required capabilities (what)     | A DR does not restate requirements; point by requirement ID    |
| specifications      | Behavior and constraints (how)   | Realization details go in the spec; the DR holds why chosen    |
| implementation      | Judgment criteria, units of work | No function names, variable names, or type structures in a DR  |
| tasks / Issue / PR  | Work, progress, assignees        | No migration plans, progress, or checkboxes in a DR            |
| `workspaces/` memos | Investigation results, drafts    | May be cited as evidence; do not paste their content into a DR |

## 2. Whether to write a DR

Write a DR only if all apply:

1. It affects system behavior, structure, constraints, or operation
2. There were options, and one was chosen (including "do not address")
3. Without the reason, the same discussion would repeat or the decision would be wrongly overturned

Do not write a DR for:

- Typo fixes, wording clarification, document cleanup
- Self-evident domain constraints (no room for choice)
- Undecided items (keep them in `workspaces/` memos; write the DR once decided)

### Granularity

- Put related decisions in one DR.
  - Example: one DR for "raise all input validation requirements to MUST"
- Do not mix unrelated themes in one DR (D-5)
- Aim for 1 to 5 DRs per review. If far above that, check whether they can be merged
- "Decided not to address" may also be a DR

## 3. DR structure

Follow the [template](../../assets/templates/decision-record.template.md).

| Section                       | Required | Content                                                                                        |
| ----------------------------- | -------- | ---------------------------------------------------------------------------------------------- |
| Heading `## DR-NN: <title>`   | yes      | One sentence stating the decision (`ja`: 「〜とする」「〜を採用する」)                         |
| `**Phase**`                   | yes      | Phase of the decision (req / spec / impl / tasks / review-harden)                              |
| `**Status**`                  | yes      | Proposed / Accepted / Deprecated / Partially superseded by DR-NN (scope) / Superseded by DR-NN |
| `**Supersedes**`              | optional | Replaced DR and scope (E-1)                                                                    |
| `### Context`                 | yes      | Actual problem in this project, constraints, why decide now                                    |
| `### Decision`                | yes      | What was decided, stated definitively. Number several as 「決定 1」「決定 2」 (decision 1, 2)  |
| `### Scope`                   | yes      | Where it applies; what this DR does not decide (with delegation target)                        |
| `### Alternatives Considered` | yes      | Other options, each with its rejection reason                                                  |
| `### Rationale`               | yes      | Why the adopted option; evidence (measurements, material)                                      |
| `### Consequences`            | yes      | Positive / Negative / Revisit Trigger                                                          |
| `### Open Questions`          | optional | Unresolved items. A DR with these stays Proposed (G-1)                                         |
| `### Related`                 | yes      | Related REQ / SPEC / DR IDs                                                                    |

## 4. Rules

- MUST: required
- SHOULD: follow in principle; be able to explain any deviation

Cite the rule ID in review findings. Example: "D-4: move the matching method details to the spec".

### A. References and placement

#### A-1 MUST: Do not let an Issue, PR, or ticket number carry the explanation

- Write the content itself, so the DR is readable without opening the number.
- After stating the content, a number may be added as the origin of a requirement or scope.
  Keep it where removing it would blur what asked for it.
- List Issues / PRs that triggered or originated the decision in `### Related` (E-3).
  Do so whether or not the body mentions them.
- Put the source of a version change in the Change History Description.
  Example: `Add DR-05: ... (from review #123)`.
- NG: `#448 の議論により、キャッシュキーはベース名のままとする。` (the reason exists only behind the number)
- OK: `衝突の前提となる「同名ファイルが別ディレクトリにある」状況は、出力名が sessionId 由来のため発生しない。よって、キャッシュキーはベース名のままとする。`
- OK: `Issue #134 は、本 Action の入力を commit-count 1 つにすることを求めている。`

  The content is stated; the number shows the origin.

#### A-2 MUST: One file per module; DR sections are append-only

- Append to `<modulePath>/decision-records.md` after the last DR.
- What follows the new DR is `## Deleted Decision Records` if present, otherwise `## Change History`.
- Do not rewrite existing DR bodies. The only exception is the Status line update of E-1.

#### A-3 MUST: End every DR section with `---`

This includes the last DR, before `## Deleted Decision Records` / `## Change History`.

### B. How to point

#### B-1 MUST: Do not point by line number

#### B-2 MUST: Point so the target is unique

| Target             | Form                                        |
| ------------------ | ------------------------------------------- |
| Requirement        | `REQ-F-003`                                 |
| Other DR           | `DR-07`; for a part, `DR-07 決定 2`         |
| DR of other module | `<namespace>/<module> DR-03`                |
| Spec section       | `specifications.md §<section title>`        |
| Code               | File path and symbol name (no line numbers) |

To point at a decision, point at the DR that recorded it.
Point at a spec section only to show behavior details.

- NG: `食い違いの検査方法は specifications-action.md §4 で定める` (DR-12 decided the check method)
- OK: `食い違いは静的検査で検出する (DR-12)`

### C. Facts and evidence

#### C-1 MUST: Context states facts of this project

- Write actual problems and constraints, not generalities or hypotheticals.
  A hypothetical reads like 「〜すると〜になりうる」 ("doing X could lead to Y").
- Write only facts verified in code or primary sources. Mark guesses as guesses.

#### C-2 SHOULD: Back Rationale with evidence

- Evidence: measurements, benchmarks, specifications, other DRs. If it is in a `workspaces/` memo, give the path.
- "Decided in a meeting" is not evidence; write the reason.
- When deciding numbers (limits, counts), give evidence for each number. If another DR holds it, point at that DR.
- NG: `上限は 3000 件と 120000 バイトとする。3000 件は GitHub の PR の差分の最大ファイル数に合わせる。` (no evidence for 120000 bytes)
- OK: add to it `120000 バイトは、環境変数 1 つ分の上限（約 131072 バイト）に収めるためである (DR-13)。`

#### C-3 MUST: Readable on its own

The problem, the decision, and the reason are clear without opening other documents.
References are supplements, not prerequisites.

#### C-4 MUST: State whether a list is complete or partial; match claims to the list

- When copying items from a spec or similar, state whether all or some are listed.
- Limit claims such as "the same as X" to the items they hold for.
- NG: `エラーの文言は _ca-filter-files と同じものを使う。対象の文言は次の 4 つとする。`
  - The spec has a fifth message that _ca-filter-files lacks.
- OK: `次の 4 つの文言は _ca-filter-files と同じものを使う。本 Action だけの文言は specifications-diff.md §4 の表に定める。`

#### C-5 MUST: Keep the DR internally consistent

Places naming the same targets (Decision, Consequences, and others) MUST list the same items.
On conflict, Decision is correct.

### D. What to write

#### D-1 MUST: No migration plans, progress, or task tables

- No schedules, assignees, per-ticket status, or checkboxes; put them in tasks or Issues.
- Write a decision about migration as a constraint, not as work steps.
  Example: `移行期間中は旧形式と新形式の両方を読み取れなければならない。`

#### D-2 MUST: No implementation code

No code snippets, function implementations, or config file contents. Handle them in spec / implementation.

#### D-3 MUST: Write the scope and what is not decided

- In `### Scope`, write how far the decision reaches and what this DR does not decide.
- Give each undecided item a delegation target (later DR, spec, impl, and others).
- If no target exists yet, show where it goes.
  Example: 「未定（spec で決める）」 (undecided; decide in spec).

```markdown
### Scope

- 適用範囲: CLI から受け取るすべての入力パス
- 決定しないこと:
  - パスの正規化の具体的な規則 → specifications.md §入力パスの正規化
  - Windows の UNC パスへの対応 → 未定（必要になった時点で DR を追加する）
```

#### D-4 MUST: Write at a level that survives swapping the realization

Test: "If implementation details change while the decision holds, must the DR body be rewritten?"

- If yes, the text belongs in spec / implementation.
  Examples: check location, env var names, matching method, type structure.
- Limit the DR to the chosen approach, its reason, and the conditions the approach must satisfy.
- To change the decision itself, do not edit the body; supersede with a new DR (E-1).
- NG: `決定 4: 許可リストは環境変数 ALLOW_HOSTS をカンマ区切りで読み、小文字に正規化してから前方一致で照合する。`
- OK: `決定 4: 接続先は許可リストで制限する。許可リストは利用者が実行時に変更できなければならない。`

#### D-5 SHOULD: One theme per DR

Do not pack loosely related decisions into one.
When one theme has several decisions, number them so that a later DR can supersede only some.

- Number format: 「決定 1」「決定 2」

#### D-6 MUST: State Decision definitively

- `ja`: write 「〜とする」「〜を採用する」「〜しない」.
- 「〜が望ましい」 ("is preferable") and 「〜を検討する」 ("will consider") are not decisions.
- If it cannot be stated definitively, it is undecided (G-1).

#### D-7 MUST: Give a rejection reason for every alternative

- End each alternative with why it was rejected.
- If there was only one option, list "do nothing" as the alternative with its reason.
- OK: `- エラーで終了する。呼び出し元のワークフローが失敗し、初回コミットのリポジトリで使えなくなるため不採用。`

### E. Consistency between DRs and other documents

#### E-1 MUST: Record Supersede on both sides; give the scope for partial replacement

- New DR: `**Supersedes**: DR-07（決定 2: 入力ディレクトリを拒否する部分）`
- Old DR, fully replaced: change its Status line to `Superseded by DR-12`
- Old DR, partly replaced: change its Status line to `Partially superseded by DR-12（決定 2）`.
  - For later partial replacements, keep existing entries and append.
    Example: (`Partially superseded by DR-12（決定 2）, DR-15（決定 3）`).
  - When the last remaining decision is replaced, switch the prefix.
    Write `Superseded by DR-12（決定 2）, DR-15（決定 1, 3）`.

Rules:

- The old DR's Status line update is the only exception to append-only (A-2). Do not change its body.
- Only an `Accepted` new DR may retire an old DR. A `Proposed` DR does not change the old DR's Status.
- Superseding raises the version by MAJOR ([versioning rule](../../assets/inits/docs/rules/deckrd-rule-document-versioning.md)).

#### E-2 MUST: Never reuse a DR-ID

- IDs are sequential from `DR-01`, 2 digits or more. Never use the number of a deleted DR.
- When a DR is deleted, record its ID in the table below (deletion is MAJOR).
  Place the table just before Change History.

```markdown
## Deleted Decision Records

| ID    | Title       | Reason   |
| ----- | ----------- | -------- |
| DR-04 | <old title> | <reason> |
```

<<<<<<< HEAD

- New ID = 1 plus the highest existing number. Take the number from `## DR-NN` headings
  ||||||| parent of 5e9a84f4 (docs(deckrd/guidelines): translate DR authoring guideline to English)
  新しい ID は、`## DR-NN` 見出しと `## Deleted Decision Records` 表の ID 列の中で最大の番号 + 1 とする。
  それ以外の記述（Change History の文面など）は採番に使わない。 =======
- New ID = highest existing number plus 1. Take the number from `## DR-NN` headings

>>>>>>> 5e9a84f4 (docs(deckrd/guidelines): translate DR authoring guideline to English)
>>>>>>> and the ID column of `## Deleted Decision Records`.

- Do not use other text (such as Change History wording) to assign an ID.

#### E-3 MUST: Write related IDs in Related with their defining files

In `### Related`, write one per line the REQ / SPEC / DR IDs the decision affects or rests on.
If the decision adds or changes a requirement, include that requirement ID.

- On each line, put the defining file before the ID.
- Paths are relative to the module directory. Prefix files of another module with `<namespace>/<module>`.
- Also list the GitHub Issues / PRs that triggered or originated the decision (A-1).
  - Same repository: `#<number>`
  - Another repository: `<owner>/<repo>#<number>`

```markdown
### Related

- requirements/requirements.md: REQ-F-003
- specifications/specifications-diff.md: R-DIF-002
- decision-records.md: DR-07
- <namespace>/<module> decision-records.md: DR-03
- GitHub Issue: #134
- GitHub PR: <owner>/<repo>#140
```

#### E-4 MUST: Sync `version` and Change History

When adding a DR, always update the frontmatter `version` and the Change History row together.

| Change                                             | Bump  |
| -------------------------------------------------- | ----- |
| Add a DR                                           | MINOR |
| Supersede, withdraw, or delete an existing DR      | MAJOR |
| Clarify wording / supplement evidence of an old DR | PATCH |

- A newly created file stays at `1.0.0`.
- Bump only once per commit. If an uncommitted version bump exists, do not add a row.
  Re-bump once from the committed version.
  Merge the uncommitted rows into one ([versioning rule](../../assets/inits/docs/rules/deckrd-rule-document-versioning.md)).
  - Example: committed `2.2.0`; after two refine runs the version is `2.2.1` with one `2.2.1` row.
- PATCH touches existing DR bodies, so it is an exception to A-2. `/deckrd dr --add` never does PATCH.
- Clarify only via `/deckrd dr --refine`, and only without changing the decision, Status, or Phase.
  See [7. Refine rules](#7-refine-rules).

#### E-5 MUST: Do not contradict referenced requirements / specifications

- A DR MUST NOT contradict the latest content of the requirements / specifications it references.
- When writing or reviewing, read the referenced passages.
  Confirm targets, scopes, and numbers match.
- On a contradiction, ask the user which is correct. If the DR was written wrongly, fix the wording.
  If the decision differs from the spec, supersede with a new DR or fix the spec.

#### E-6 SHOULD: Keep `based-on` at the latest upstream version

If the frontmatter has `based-on: requirements.md vX.Y.Z`, it matches the latest upstream version.
When upstream is bumped, confirm the DRs agree with the new version.
Then update `based-on`. Never change only the version unchecked.

### F. Notation and vocabulary

#### F-1 MUST: Follow the language rules

- Headings (such as `### Context`) and field names (such as `**Status**`) are fixed in English.
- Write the body in the specified language (LANG). For `ja`, the body is Japanese; technical terms may stay English.
- Use one style (敬体／常体, polite / plain) per file.

#### F-2 SHOULD: Do not write information that goes stale

- No "last updated", "current assignee", "within this week", and the like.
- A fact whose date matters may include it (「2026-07 時点の測定で」).
- Do not name states with time-dependent words: 「現行」「現在の」「新」「旧」 (current, new, old). Use 「改訂前」「改訂後」 (before / after revision) or version numbers.

#### F-3 SHOULD: Use consistent terms

Use the same terms as requirements / specifications. Do not give one thing two names.

#### F-4 MUST: No errors from the project's document lint

- Write DRs so the project's formatter and document linters report no errors.
  Examples of linters: markdownlint, textlint.
- Follow the project's lint settings for sentence length, line length, and style.
- If added definitions or references make a sentence long, split it or use a list (H-2, H-3).
- MUST NOT add lint disable comments (such as `textlint-disable`) to a DR.
- After writing, dr-writer and dr-refiner run format and lint via the project's scripts.
  They fix errors in the range they wrote. Fix by wording only; never change the meaning of a decision.
- A lint fix keeps each sentence's role (fact, reference, decision).
  It MUST NOT introduce decision wording absent from the approved text.
  Such wording is, for example, 「〜とする」「〜しなければならない」「MUST」.
  - NG: a reference becomes a decision.
    `本 Action だけの文言は、仕様の表に定める。` becomes `本 Action だけの文言は failed to list changed files とする。`
  - OK: split into `本 Action だけの文言 (failed to list changed files) もある。` and `その文言は、仕様の表に定める。`
- Range written:
  - `--add`: the new DR and the new Change History row
  - `--refine`: the target DRs and the new row
- Only report errors outside that range.

### G. Checks before Accepted

#### G-1 MUST: Do not mark a DR with unresolved items Accepted

- A DR with items under `### Open Questions` is `Proposed`.
- To finalize a Proposed DR, do not edit its body. Add a new `Accepted` DR with the resolution that replaces it via `**Supersedes**:` (E-1).

#### G-2 SHOULD: Write a revisit trigger

In Consequences `Revisit Trigger`, write which facts would cause this DR to be revisited.
Example: `sessionId を持たないチャットログが現れたら、本 DR を見直す。`

### H. Readability

Assume the reader did not take part in the decision. One top-to-bottom read must suffice.

#### H-1 SHOULD: Lead each section with its conclusion

The first sentence gives: Context the problem, Decision the decision, Rationale the main reason. Background comes after.

#### H-2 SHOULD: One sentence, one idea

One fact or judgment per sentence. Split sentences that chain three or more points with commas.

#### H-3 SHOULD: Lists for enumerations, tables for comparisons

Put three or more parallel items in a bullet list. Use a table to compare options on the same criteria.

#### H-4 SHOULD: Do not rely on abbreviations or demonstratives

- Spell out an abbreviation at its first use in the DR.
- Do not point to another section with "the aforementioned", "the above", or "this" (「前述の」「上記」「これ」). Name the target (C-3).

## 5. AI writing pitfalls

- When information is missing, do not invent rationale or alternatives; return the gaps as questions.
- Do not summarize the chat history into a DR. Record only decisions the user stated explicitly.
- Drop information that does not belong in a DR (D-1, D-4).
- If it cannot be stated definitively, use Proposed with Open Questions.

## 6. Self-check list

Verify every item before output. Reviews use the same table.

"Timing" is the stage at which dr-writer checks.
Draft checks the draft content; apply checks the file update.
At draft, treat apply items as not yet run, not as failures.

| ID  | Strength | Timing | Check                                                                                  |
| --- | -------- | ------ | -------------------------------------------------------------------------------------- |
| A-1 | MUST     | draft  | No Issue / PR / ticket number carries the explanation                                  |
| A-2 | MUST     | apply  | Appended right after the last DR; existing bodies unchanged                            |
| A-3 | MUST     | both   | Every DR section (including the last) ends with `---`                                  |
| B-1 | MUST     | draft  | No line-number references                                                              |
| B-2 | MUST     | draft  | References unique by ID / section title; decisions point at their DR, not the spec     |
| C-1 | MUST     | draft  | Context is fact of this project, not generality                                        |
| C-2 | SHOULD   | draft  | Rationale has evidence; every decided number has evidence                              |
| C-3 | MUST     | draft  | Problem, decision, reason clear from the DR alone                                      |
| C-4 | MUST     | draft  | Copied lists say complete or partial; claims match the list                            |
| C-5 | MUST     | draft  | Same-target lists (Decision, Consequences, and others) match                           |
| D-1 | MUST     | draft  | No migration plan, progress, task table, or checkbox                                   |
| D-2 | MUST     | draft  | No implementation code                                                                 |
| D-3 | MUST     | draft  | Scope has applicability and "not decided here" (with delegation target)                |
| D-4 | MUST     | draft  | Nothing needs rewriting if implementation changes under the same decision              |
| D-5 | SHOULD   | draft  | One theme; multiple decisions numbered                                                 |
| D-6 | MUST     | draft  | Decision is definitive                                                                 |
| D-7 | MUST     | draft  | Every alternative has a rejection reason                                               |
| E-1 | MUST     | both   | draft: Supersedes has a scope. apply: old DR Status updated (only when Accepted)       |
| E-2 | MUST     | both   | DR-ID = max of headings and deleted table + 1; not reused                              |
| E-3 | MUST     | draft  | Related has related IDs and origin Issues / PRs; each line puts the file before the ID |
| E-4 | MUST     | apply  | version matches Change History; uncommitted bumps merged into one row                  |
| E-5 | MUST     | draft  | No conflict with referenced requirement / spec passages in targets, scopes, numbers    |
| E-6 | SHOULD   | draft  | `based-on` matches the latest upstream version (checked per file)                      |
| F-1 | MUST     | draft  | Headings and field names English; body in the specified language                       |
| F-2 | SHOULD   | draft  | No staling information or time-dependent words (「現行」「新」「旧」)                  |
| F-4 | MUST     | apply  | After format and lint, no lint errors in the range written                             |
| G-1 | MUST     | draft  | A DR with Open Questions is Proposed                                                   |
| G-2 | SHOULD   | draft  | Has a Revisit Trigger                                                                  |
| H-1 | SHOULD   | draft  | Each section leads with its conclusion                                                 |
| H-2 | SHOULD   | draft  | One idea per sentence                                                                  |
| H-3 | SHOULD   | draft  | 3+ parallel items as a list; option comparisons as a table                             |
| H-4 | SHOULD   | draft  | Abbreviations defined at first use; no demonstratives pointing to other sections       |

Refine reviews the `draft` and `both` items (classify per 7.3).
Of the apply items, read A-2 as the 7.1 invariants and E-4 as the PATCH bump. Check F-4 as is.
Read E-2, a new-ID rule, as "DR-IDs unchanged, with no duplicate or reuse".

## 7. Refine rules

`/deckrd dr --refine` rewrites existing DRs only within this section. It is an exception to A-2 (append-only) and bumps PATCH (E-4).

### 7.1 Must not change

These MUST be the same before and after. If any would change, it is a decision change, not a clarification.

| ID  | Invariant                                              | Comparison                                     |
| --- | ------------------------------------------------------ | ---------------------------------------------- |
| R-1 | `DR-NN` in the heading                                 | Strings match                                  |
| R-2 | `**Phase**`, `**Status**`, `**Supersedes**` lines      | Whole lines match (absent stays absent)        |
| R-3 | 「決定 N」 numbers and what each decision establishes  | Number sets match; each means the same         |
| R-4 | Set of options in Alternatives Considered              | None added, none removed                       |
| R-5 | Existing IDs in Related                                | None removed (additions only as listed in 7.2) |
| R-6 | Number and order of DRs; `## Deleted Decision Records` | Match                                          |
| R-7 | Open Questions items                                   | None added; none removed as resolved (G-1)     |

The title (after `DR-NN:`) may be rephrased only if the decision is unchanged.

### 7.2 May change

- Wording, sentence splitting, structure within a section (H rules)
- Rewrite where an Issue / PR number carries the explanation (A-1). Keep numbers added as origin of stated content
- Replace line-number references (B-1, B-2)
- Remove migration plans, progress, checkboxes (D-1). Keep decision constraints
- Unify terms (F-3); remove staling information (F-2)
- Turn headings / field names into English and reorder per the template (F-1)
- Add the defining file to each Related line (E-3)
- Add Issue / PR numbers to Related (E-3). Take them from that DR's body
  or from Change History rows naming it
- Rewording to clear lint errors (F-4)
- Add missing `---` (A-3)
- Where a decision points at a spec section, point at the DR that recorded it (B-2)
- Add references to evidence in other DRs of the same file (C-2)
- Align internal inconsistencies to Decision (C-5). Do not change the Decision side
- Supplements based on the user's answers:
  - Scope "not decided here"
  - rejection reasons
  - Rationale evidence
  - Revisit Trigger

MUST NOT invent evidence, reasons, or scope without the user's answer (section 5).

### 7.3 Classify findings

<<<<<<< HEAD

| Class       | Meaning                                                                                                                                            | Handling                                                                                                  |
| ----------- | -------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| `rewrite`   | Fixable within 7.2                                                                                                                                 | Rewrite                                                                                                   |
| `ask`       | Fix needs information not in the DR (missing D-3, D-7, C-2, G-2, and others), or the DR conflicts with a reference and cannot settle it (E-5, C-4) | Ask the user. If the DR was written wrongly, fix within 7.2. If the decision differs, move to `supersede` |
| `supersede` | Fixing would change a 7.1 item (such as D-4 implementation detail inside a decision)                                                               | Do not rewrite. Report: add a new DR with `/deckrd dr --add` and supersede                                |
|             |                                                                                                                                                    |                                                                                                           | | | | parent of 5e9a84f4 (docs(deckrd/guidelines): translate DR authoring guideline to English) |

- 文の長さ・行の長さ・文体の上限は、プロジェクトのリント設定に従う
- 定義や参照先を書き足して文が長くなったら、文を分けるか箇条書きにする（H-2・H-3）
- リントを止めるための無効化コメント（`textlint-disable` など）を DR に足してはならない
- dr-writer と dr-refiner は、書き込みの後にプロジェクトのスクリプトでフォーマットとリントを実行し、自分が書いた範囲のエラーを直す。直し方は言い回しの変更に限り、決定の意味を変えない
- リントを直すときは、各文の役割（事実・参照・決定）を変えない。承認された文に無かった決定の言い回し（「〜とする」「〜しなければならない」「MUST」）を新しく作ってはならない
  - NG: `本 Action だけの文言は、仕様の表に定める。` を `本 Action だけの文言は failed to list changed files とする。` に直す（参照が決定に変わる）
  - OK: `本 Action だけの文言 (failed to list changed files) もある。` と `その文言は、仕様の表に定める。` の 2 文に分ける
- 自分が書いた範囲は、`--add` では新しい DR と Change History の新しい行、`--refine` では対象の DR と新しい行とする。それ以外の範囲のエラーは報告だけにする

### G. Accepted にする前の点検

#### G-1 MUST: 未確定事項を残したまま Accepted にしない

`### Open Questions` に項目がある DR は `Proposed` にする。

Proposed の DR を確定するときは、本文を直さない。解決した内容で新しい DR を `Accepted` として追加し、
`**Supersedes**:` で元の Proposed DR を置き換える（E-1）。追記のみの規則を保ったまま、確定までの経緯が残る。

#### G-2 SHOULD: 再検討トリガーを書く

Consequences の `Revisit Trigger` に、どんな事実が現れたらこの DR を見直すかを書く。

- 例: `sessionId を持たないチャットログが現れたら、本 DR を見直す。`

### H. 読みやすさ

DR の読み手は、決定に立ち会っていない人とみなす。何年も後に初めて読む人が、上から一度読めば分かるように書く。

#### H-1 SHOULD: 各セクションの冒頭に結論を書く

Context は問題を、Decision は決定を、Rationale は最大の理由を、最初の 1 文で書く。経緯や前提はその後に置く。

- NG: `当初は設定ファイルで切り替える案もあったが、運用中に変更したいという声があり、検討の結果、環境ごとに許可リストを分ける。`
- OK: `許可リストは環境ごとに分ける。目的は、運用中に接続先を変えられるようにすること。`

#### H-2 SHOULD: 一文一義にする

1 つの文には 1 つの事実か 1 つの判断だけを書く。読点で 3 つ以上の内容をつなぐ文は分ける。

#### H-3 SHOULD: 列挙は箇条書き、比較は表にする

3 つ以上の並列する項目は文の中に並べず、箇条書きにする。複数の案を同じ観点で比べるときは表にする。

#### H-4 SHOULD: 略語と指示語に頼らない

- 略語は、その DR の中の初出で正式名を書く
- 「前述の」「上記」「これ」で別のセクションを指さない。指す対象を名前で書く（C-3）

## 5. AI が書くときに起きやすいことと対策

| 起きやすいこと                                         | 対策                                                     |
| ------------------------------------------------------ | -------------------------------------------------------- |
| 手元の情報（タスク、議論の経緯、実装案）を全部詰め込む | D-1・D-4 で判定し、DR に属さないものは落とす             |
| Context を一般論で書く                                 | C-1。コードや文書で確かめた事実だけを書く                |
| 根拠や代替案を作り話で補う                             | 情報が足りないときは書かずに、足りない点を質問として返す |
| 会話の履歴を勝手に要約して DR にする                   | ユーザーが明示した決定だけを DR にする                   |
| 「〜が望ましい」と曖昧に書く                           | D-6。言い切れないなら Proposed と Open Questions にする  |

## 6. セルフチェックリスト

DR を書いたら、出力する前に次をすべて確かめる。レビューでも同じ表を使う。

「時点」列は、dr-writer がどの段階で確かめるかを示す。draft は下書きの内容、apply はファイルへの反映を確かめる。
draft の時点では apply の項目を「未実施」として扱い、不合格にしない。

| ID  | 強度   | 時点  | 確認すること                                                                          |
| --- | ------ | ----- | ------------------------------------------------------------------------------------- |
| A-1 | MUST   | draft | Issue・PR・チケット番号に説明を任せていない（番号の先を開かずに内容が分かる）         |
| A-2 | MUST   | apply | 追記位置が最後の DR の直後で、既存本文を変えていない                                  |
| A-3 | MUST   | 両方  | 各 DR セクション（最後の DR を含む）が `---` で終わっている                           |
| B-1 | MUST   | draft | 行番号で参照していない                                                                |
| B-2 | MUST   | draft | 参照が ID・節題で一意に定まり、決定は仕様ではなくその決定を書いた DR で指している     |
| C-1 | MUST   | draft | Context がこのプロジェクトの事実で、一般論ではない                                    |
| C-2 | SHOULD | draft | Rationale に根拠があり、決めた数値ごとに根拠がある                                    |
| C-3 | MUST   | draft | DR 単体で問題・決定・理由が分かる                                                     |
| C-4 | MUST   | draft | 写した列挙が全件か一部かを明示し、主張の範囲が列挙と合っている                        |
| C-5 | MUST   | draft | 同じ対象を挙げる箇所（Decision と Consequences など）で項目が揃っている               |
| D-1 | MUST   | draft | 移行計画・進捗・タスク表・チェックボックスがない                                      |
| D-2 | MUST   | draft | 実装コードがない                                                                      |
| D-3 | MUST   | draft | Scope に適用範囲と「決定しないこと」（委譲先つき）がある                              |
| D-4 | MUST   | draft | 決定を保ったまま実装を変えても書き換えずに済む記述だけになっている                    |
| D-5 | SHOULD | draft | 1 テーマに収まり、複数の決定には番号がある                                            |
| D-6 | MUST   | draft | Decision が言い切りになっている                                                       |
| D-7 | MUST   | draft | すべての代替案に不採用理由がある                                                      |
| E-1 | MUST   | 両方  | draft: Supersedes に範囲がある。apply: 旧 DR の Status を更新した（Accepted 時のみ）  |
| E-2 | MUST   | 両方  | DR-ID が見出しと削除済み表の最大 + 1 で、再利用していない                             |
| E-3 | MUST   | draft | Related に関連 ID と出どころの Issue・PR があり、各行で ID の前にファイルを書いている |
| E-4 | MUST   | apply | version と Change History が一致し、コミットしていない版上げが 1 行にまとまっている   |
| E-5 | MUST   | draft | 参照先の要件・仕様の該当箇所と、対象・範囲・数値が矛盾していない                      |
| E-6 | SHOULD | draft | `based-on` が上流の最新版と一致している（ファイル単位で確かめる）                     |
| F-1 | MUST   | draft | 見出し・フィールド名が英語、本文が指定の言語                                          |
| F-2 | SHOULD | draft | 陳腐化する情報と、「現行」「新」「旧」など時点で意味が変わる語がない                  |
| F-4 | MUST   | apply | フォーマットとリントの後、自分が書いた範囲にリントのエラーがない                      |
| G-1 | MUST   | draft | Open Questions がある DR は Proposed になっている                                     |
| G-2 | SHOULD | draft | Revisit Trigger がある                                                                |
| H-1 | SHOULD | draft | 各セクションの冒頭に結論がある                                                        |
| H-2 | SHOULD | draft | 一文一義になっている                                                                  |
| H-3 | SHOULD | draft | 3 つ以上の並列は箇条書き、案の比較は表になっている                                    |
| H-4 | SHOULD | draft | 略語は初出で定義され、指示語で別セクションを指していない                              |

refine では、draft と `両方` の項目でレビューする（7.3 で分類する）。
apply の項目のうち A-2 は 7.1 の不変条件に、E-4 は PATCH の版更新に読み替える。F-4 はそのまま確かめる。
E-2 は新規採番の規則なので、refine では「DR-ID が元のまま変わらず、重複も再利用もない」ことの確認に読み替える。

## 7. refine の規則

`/deckrd dr --refine` は、既存 DR を本節の範囲でだけ書き直す。refine は A-2（追記のみ）の例外であり、版は PATCH とする（E-4）。

### 7.1 変えてはならないもの

refine の前後で、次の項目は同じでなければならない。1 つでも変わるなら、それは明確化ではなく決定の変更とみなす。

| ID  | 不変の項目                                           | 比べ方                                      |
| --- | ---------------------------------------------------- | ------------------------------------------- |
| R-1 | 見出しの `DR-NN`                                     | 文字列が一致する                            |
| R-2 | `**Phase**` 行・`**Status**` 行・`**Supersedes**` 行 | 行全体が一致する（無い行は無いまま）        |
| R-3 | 「決定 N」の番号と、各決定が定める内容               | 番号の集合が一致し、各決定の意味が同じ      |
| R-4 | Alternatives Considered の案の集合                   | 案を増やさず、減らさない                    |
| R-5 | Related の既存の ID                                  | 削除しない（追加は 7.2 に挙げたものに限る） |
| R-6 | DR の数と順序、`## Deleted Decision Records` の表    | 一致する                                    |
| R-7 | Open Questions の項目                                | 足さず、解決扱いで消さない（G-1）           |

見出しの題（`DR-NN:` 以降）は、決定内容が変わらない言い換えに限って直してよい。

### 7.2 変えてよいもの

- 言い回し、文の分割、セクション内の構成（H の各規約）
- Issue・PR 番号に説明を任せている箇所の書き直し（A-1）。内容を書いたうえで出どころとして添えた番号は消さない
- 行番号参照の置き換え（B-1・B-2）
- 移行計画・進捗・チェックボックスの除去（D-1）。決定に関わる制約は残す
- 用語の統一（F-3）、陳腐化する情報の除去（F-2）
- テンプレートに沿った見出し・フィールド名の英語化と並び替え（F-1）
- Related の各行への、ID を定義しているファイルの付記（E-3）
- その DR の本文か、その DR を名指しする Change History の行にある Issue・PR 番号の、Related への追記（E-3）
- リントのエラーを解消するための言い回しの変更（F-4）
- 区切り線 `---` の補完（A-3）
- 決定を仕様の節で指している箇所の、その決定を書いた DR への置き換え（B-2）
- 同じファイルの他の DR に書かれた根拠への参照の付記（C-2）
- DR の中の食い違いを、Decision に合わせて揃えること（C-5）。Decision 側は変えない
- ユーザーの回答に基づく補足: Scope の「決定しないこと」、代替案の不採用理由、Rationale の根拠、Revisit Trigger

ユーザーの回答なしに、根拠・理由・範囲を作って補ってはならない（5. の「根拠や代替案を作り話で補う」）。

### 7.3 指摘の分類

refine のレビューで出た指摘は、次の 3 つに分ける。

| 分類        | 意味                                                                                                                                                   | 扱い                                                                                                          |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------- |
| `rewrite`   | 7.2 の範囲で直せる                                                                                                                                     | 書き直す                                                                                                      |
| `ask`       | 直すには DR に無い情報が要る（D-3・D-7・C-2・G-2 の欠落など）。または、DR が参照先と矛盾していて、どちらが正しいか DR だけでは決められない（E-5・C-4） | ユーザーに質問する。DR の書き誤りという回答なら 7.2 の範囲で直す。決定が違うという回答なら `supersede` に移す |
| `supersede` | 直すと 7.1 の項目が変わる（D-4 の実装詳細が決定に含まれるなど）                                                                                        | 書き換えない。`/deckrd dr --add` で新しい DR を追加し、Supersede するよう報告する                             |

迷ったら `supersede` とする。意味を変えてしまう書き直しより、書き直さないほうを選ぶ。

E-5・C-4 の `ask` には、DR 側と参照先側の両方の該当箇所を引用して添える。

### 7.4 ファイル単位の点検

DR ごとの点検とは別に、ファイル全体について次を確かめる。

- E-6: `based-on` が上流の最新版と一致しているか。一致しなければ報告する。refine は `based-on` を書き換えない（内容の確認が要るため）
- E-4: コミットしていない版上げがあるか。あれば、反映のときに 1 行にまとめる

| Class       | Meaning                                                                                                                                            | Handling                                                                                             |
| ----------- | -------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| `rewrite`   | Fixable within 7.2                                                                                                                                 | Rewrite                                                                                              |
| `ask`       | Fix needs information not in the DR (missing D-3, D-7, C-2, G-2, and others), or the DR conflicts with a reference and cannot settle it (E-5, C-4) | Ask the user. If the DR was miswritten, fix within 7.2. If the decision differs, move to `supersede` |
| `supersede` | Fixing would change a 7.1 item (such as D-4 implementation detail inside a decision)                                                               | Do not rewrite. Report: add a new DR with `/deckrd dr --add` and supersede                           |

- When in doubt, choose `supersede`.
- For an E-5 / C-4 `ask`, quote the passages of both the DR and the reference.

### 7.4 File-level checks

Besides per-DR checks:

- E-6: whether `based-on` matches the latest upstream version. Report a mismatch. Refine never rewrites `based-on`
- E-4: whether an uncommitted bump exists. If so, merge into one row at apply

## Change History

| Date       | Version | Description                                                                                                      |
| ---------- | ------- | ---------------------------------------------------------------------------------------------------------------- |
| 2026-11-09 | 1.0.0   | Initial release                                                                                                  |
| 2026-11-09 | 1.1.0   | Add readability rules (H) and refine rules (section 7)                                                           |
| 2026-11-09 | 1.2.0   | Relax A-1: an Issue or PR number may stay as the origin of stated content                                        |
| 2026-11-09 | 1.3.0   | Add F-4 (no document lint errors); E-3 requires the defining file before each ID and lists GitHub Issues and PRs |
| 2026-11-09 | 1.4.0   | Add A-3, C-4, C-5, E-5, E-6 and file-level checks (7.4); one version bump per commit (E-4); refine B-2, C-2, F-2 |
| 2026-11-09 | 1.5.0   | F-4: a lint fix keeps the role of each sentence and never introduces decision wording                            |
| 2026-11-09 | 1.5.1   | Clarify that refine reads E-2 as "DR-IDs unchanged and unique"                                                   |
