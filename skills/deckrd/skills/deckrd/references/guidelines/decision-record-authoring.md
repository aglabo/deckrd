---
title: "DR Authoring Guideline"
description: "Criteria for what to keep and what to leave out of a Decision Record (DR). The canonical source shared by dr-writer, dr-refiner, and reviewers"
version: 1.6.0
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma,
  ja-technical-writing/no-doubled-joshi,
  ja-technical-writing/ja-no-mixed-period,
  -->
<!-- markdownlint-disable line-length -->

## DR Authoring Guideline

This file is the canonical source for how to write a Decision Record (DR).
dr-writer ([Role](../roles/dr-writer.md)) writes DRs. dr-refiner ([Role](../roles/dr-refiner.md)) rewrites existing DRs.
Reviewers review DRs. All of them use only this file as the standard.
Do not copy the text of these rules into prompts or command definitions. Copies cause conflicts.

This guideline is in English. That does not change the language of a DR or of your messages. Write the DR body in the
specified language (F-1), and ask the user questions in the user's language.
The Japanese text in the examples shows how Japanese DR text looks.

## 1. What a DR Is

A DR is a non-normative document that keeps "why it was decided that way" for a long time.
Append to one `<modulePath>/decision-records.md` per module.

A DR is read again years later. So do not put information in it that changes in a short time.
The reader wants to know "Is this decision still valid?", "Why not another option?", and "What must be reviewed if we
want to change it?".

### Boundaries with Other Documents

| Document               | What it contains                           | Relation to DRs                                                                   |
| ---------------------- | ------------------------------------------ | --------------------------------------------------------------------------------- |
| requirements           | Capabilities the system must have (what)   | A DR does not restate requirements. It points to them by requirement ID           |
| specifications         | Behavior and constraints (how it behaves)  | Details of the realization go in the spec. The DR holds the reason for the choice |
| implementation         | Decision criteria and implementation units | Do not write function names, variable names, or type structures in a DR           |
| tasks / Issue / PR     | Work, progress, assignees                  | Do not write migration plans, progress, or checkboxes in a DR                     |
| Notes in `workspaces/` | Investigation results and drafts           | You may refer to them as evidence. Do not paste note content into a DR            |

## 2. Deciding Whether to Write a DR

Write a DR only when all of the following are true.

1. It affects the behavior, structure, constraints, or operation of the system
2. There were several options, and one was chosen (or "do nothing about it" was chosen)
3. Without a record of the reason, the same discussion will repeat later, or the decision will be overturned by mistake

Do not write a DR for the following.

- Typo fixes, wording clarifications, document cleanup
- Obvious domain constraints (where there is no room for choice)
- Matters still under study and not yet decided (put them in notes in `workspaces/`. Write a DR when decided)

### Granularity

- Put related decisions in one DR (example: one DR for "raise all input validation requirements to MUST")
- Do not put unrelated themes together in one DR (D-5)
- About 1 to 5 DRs per review is a guide. If you greatly exceed it, check whether they can be merged
- "We decided not to address it" may also be a DR. It prevents the same fix proposal from coming up again and again

## 3. DR Structure

Follow the [template](../../assets/templates/decision-record.template.md) for the structure. The role of each section is
as follows.

| Section                       | Required | Role                                                                                                                                 |
| ----------------------------- | -------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| Heading `## DR-NN: <題>`      | ○        | A title (`<題>`) that states the decision in one sentence. Make the content clear, in forms such as 「〜とする」 or 「〜を採用する」 |
| `**Phase**`                   | ○        | The phase in which it was decided (req / spec / impl / tasks / review-harden)                                                        |
| `**Status**`                  | ○        | Proposed / Accepted / Deprecated / Partially superseded by DR-NN（範囲） / Superseded by DR-NN. 範囲 means scope                     |
| `**Supersedes**`              | Optional | The DR being replaced and the replaced scope (E-1)                                                                                   |
| `### Context`                 | ○        | The problem actually occurring in this project, the constraints, and why decide now                                                  |
| `### Decision`                | ○        | What was decided. State it definitively. If there are several, number them 「決定 1」「決定 2」 (決定 = Decision)                    |
| `### Scope`                   | ○        | The scope of application, and what this DR does not decide (with where it is delegated)                                              |
| `### Alternatives Considered` | ○        | The other options considered, and the reason each was rejected                                                                       |
| `### Rationale`               | ○        | The reason for choosing the adopted option. Show evidence (measurements, materials)                                                  |
| `### Consequences`            | ○        | Positive / Negative / Revisit Trigger                                                                                                |
| `### Open Questions`          | Optional | Unresolved matters. A DR that has this stays Proposed (G-1)                                                                          |
| `### Related`                 | ○        | IDs of related REQ / SPEC / DR                                                                                                       |

○ means required.

## 4. Rules

Each rule has an ID and a strength.

- MUST: It has to be satisfied
- SHOULD: Satisfy it as a general rule. If you deviate, you must be able to explain why

When you raise a finding in a review, add the rule ID (example: 「D-4: 照合方式の詳細は spec へ」, which means "D-4: move the
matching method details to the spec").

### A. References and Placement

#### A-1 MUST: Do Not Leave the Explanation to an Issue, PR, or Ticket Number

Numbers depend on a management system. They may become untraceable after a migration or cleanup. Write the content
itself, so that the DR can be read on its own without opening what the number points to.

After you write the content, you may add a number as an identifier that shows where a requirement or scope came from.
If removing the number would make it unclear "what asked for this", keeping it makes the meaning clearer.
Write the Issues and PRs that triggered or originated the decision in `### Related`, whether or not the body mentions
them (E-3).
Write the source of a version change in the Change History Description (example: `Add DR-05: ... (from review #123)`).

- NG: `#448 の議論により、キャッシュキーはベース名のままとする。` (the reason exists only beyond the number)
- OK: `衝突の前提となる「同名ファイルが別ディレクトリにある」状況は、出力名が sessionId 由来のため発生しない。よって、キャッシュキーはベース名のままとする。`
- OK: `Issue #134 は、本 Action の入力を commit-count 1 つにすることを求めている。` (what was asked for is in the sentence, and the number
  shows the source)

#### A-2 MUST: One File per Module; DR Sections Are Append-Only

Append a DR to `<modulePath>/decision-records.md` after the last DR.
What comes right after it is `## Deleted Decision Records` (if present), otherwise `## Change History`.
Do not rewrite the body of an existing DR. The only exception is the update of the Status line in E-1.

#### A-3 MUST: End Every DR Section with `---`

Put the separator line `---` at the end of every DR section, including the last DR.
The same applies between the last DR and `## Deleted Decision Records` or `## Change History`.

### B. How to Point to References

#### B-1 MUST: Do Not Point by Line Number

Line numbers shift with every edit.

#### B-2 MUST: Point in a Form That Identifies the Target Uniquely

| Target                | Notation                                           |
| --------------------- | -------------------------------------------------- |
| Requirement           | `REQ-F-003`                                        |
| Another DR            | `DR-07`; for a part, `DR-07 決定 2`                |
| DR of another module  | `<namespace>/<module> DR-03`                       |
| Specification section | `specifications.md §<章題>` (章題 = section title) |
| Code                  | File path and symbol name (no line numbers)        |

When you point to a decision, point to the DR that wrote that decision. Point to a specification section only to show
details of behavior.
Pointing this way lets readers follow the links from DR to DR.

- NG: `食い違いの検査方法は specifications-action.md §4 で定める` (DR-12 is what decided the check method)
- OK: `食い違いは静的検査で検出する (DR-12)`

### C. Facts and Evidence

#### C-1 MUST: Write Facts of This Project in Context

Do not write generalities or assumptions (「〜すると〜になりうる」, "doing X may cause Y"). Write problems and constraints that
actually exist.
Write only facts verified in the code or primary sources. Mark guesses as guesses.

- NG: `一般に、同じ保管境界に置くと権限の分離が難しくなる。`
- OK: `現在、設定ファイルと認証トークンは同じディレクトリに置かれ、読み取り権限が同じになっている。`

#### C-2 SHOULD: Support the Rationale with Evidence

Show measurements, benchmarks, specifications, or other DRs as evidence. If the evidence is in a note in `workspaces/`,
show its path.
「会議でそう決まった」 ("it was decided in a meeting") is not evidence. Write the reason it was decided.
When you decide a number such as a limit or a count, write the evidence for each number. If the evidence is in another
DR, point to that DR.

- NG: `上限は 3000 件と 120000 バイトとする。3000 件は GitHub の PR の差分の最大ファイル数に合わせる。` (there is no evidence for 120000 bytes)
- OK: Add `120000 バイトは、環境変数 1 つ分の上限（約 131072 バイト）に収めるためである (DR-13)。` to the sentence above

#### C-3 MUST: Make the DR Readable on Its Own

The reader must understand what the problem is, what was decided, and why, without opening other documents.
Use references as supplements. Do not make them a precondition for understanding.

#### C-4 MUST: State Whether a Listing Is Complete or Partial, and Match the Scope of Claims to the Listing

When you copy items from a specification or elsewhere and list them, write whether it is all of them or a part.
For a claim such as 「〜と同じものを使う」 ("uses the same ones as X"), limit its scope to the items it applies to.

- NG: `エラーの文言は _ca-filter-files と同じものを使う。対象の文言は次の 4 つとする。` (the specification has a fifth message, and _ca-filter-files
  does not have it)
- OK: `次の 4 つの文言は _ca-filter-files と同じものを使う。本 Action だけの文言は specifications-diff.md §4 の表に定める。`

#### C-5 MUST: Keep Statements Inside a DR Consistent

Places that list the same target (such as Decision and Consequences) must have the same items.
When they conflict, the Decision is correct.

- NG: Decision lists `"`, `\`, and control characters, but Negative lists only `"` and `\`

### D. What to Write and Where to Draw the Line

#### D-1 MUST: Do Not Write Migration Plans, Progress, or Task Tables

Do not put schedules, assignees, per-ticket status, or checkboxes in a DR. Put them in tasks or Issues.
If something was decided about migration, write it as a constraint, not as work steps.

- NG: `- [x] 試験環境へ導入した` / `- [ ] 本番へ導入する`
- OK: `移行期間中は旧形式と新形式の両方を読み取れなければならない。`

#### D-2 MUST: Do Not Write Implementation Code

Do not paste code fragments, function implementations, or config file contents. If needed, handle them in spec /
implementation.

#### D-3 MUST: Write the Scope and "What Is Not Decided"

In `### Scope`, write how far this decision reaches, and what this DR does not decide.
For what is not decided, write where it is delegated (a later DR, spec, impl, and so on). If the destination does not
exist yet, show where it will go, such as 「未定（spec で決める）」 ("undecided (decide in spec)").

```markdown
### Scope

- 適用範囲: CLI から受け取るすべての入力パス
- 決定しないこと:
  - パスの正規化の具体的な規則 → specifications.md §入力パスの正規化
  - Windows の UNC パスへの対応 → 未定（必要になった時点で DR を追加する）
```

#### D-4 MUST: Write at a Granularity That Needs No Rewrite When the Realization Is Replaced

The test question: **"If you change implementation details while keeping the decision, do you need to rewrite the DR
body?"**

Statements that would need rewriting (where the check is made, environment variable names, matching method, type
structure, and so on) belong in spec / implementation, not in the DR.
Keep the DR to the chosen method, its reason, and the conditions the method must satisfy.
When you change the decision itself (in the example below, "restrict with an allow list"), do not fix the body.
Supersede it with a new DR (E-1).

- NG: `決定 4: 許可リストは環境変数 ALLOW_HOSTS をカンマ区切りで読み、小文字に正規化してから前方一致で照合する。`
- OK: `決定 4: 接続先は許可リストで制限する。許可リストは利用者が実行時に変更できなければならない。`

#### D-5 SHOULD: One Theme per DR

Do not pack loosely related decisions into one DR. When there are several decisions on the same theme, number them 「決定
1」「決定 2」, so that a later DR can replace them partially.

#### D-6 MUST: State the Decision Definitively

Write 「〜とする」 ("we make it X"), 「〜を採用する」 ("we adopt X"), or 「〜しない」 ("we do not X"). 「〜が望ましい」 ("X is desirable") and
「〜を検討する」 ("we will consider X") are not decisions.
If you cannot state it definitively, it is not yet decided (G-1).

#### D-7 MUST: Write the Rejection Reason for Each Alternative

If you only list alternatives, nobody can tell later "why not this one". Write the rejection reason at the end of each
option.
If there was only one option, treat "do nothing" as an alternative and write the reason.

- NG: `- エラーで終了する`
- OK: `- エラーで終了する。呼び出し元のワークフローが失敗し、初回コミットのリポジトリで使えなくなるため不採用。`

### E. Consistency Between DRs and with Other Documents

#### E-1 MUST: Record a Supersede on Both Sides, and Write the Scope for a Partial Replacement

- New DR: `**Supersedes**: DR-07（決定 2: 入力ディレクトリを拒否する部分）`
- Old DR (replacing the whole): change the Status line to `Superseded by DR-12`
- Old DR (replacing a part): change the Status line to `Partially superseded by DR-12（決定 2）`.
  For the second and later partial replacements, keep the existing entry and append to it.
  Example: `Partially superseded by DR-12（決定 2）, DR-15（決定 3）`.
  When the last remaining decision is also replaced, use `Superseded by DR-12（決定 2）, DR-15（決定 1, 3）`

Updating the Status line of the old DR is the only exception to the append-only rule (A-2). Do not change the body.
You may invalidate the old DR only when the new DR is `Accepted`. A `Proposed` DR does not change the Status of the old
DR.
Because an adopted policy is discarded, raise the MAJOR version
([versioning rule](../../assets/inits/docs/rules/deckrd-rule-document-versioning.md)).

#### E-2 MUST: Do Not Reuse a DR-ID

An ID is a sequence number of 2 or more digits, starting at `DR-01`. Even if a DR was deleted, do not use its number.

When you delete a DR, put the following table right before Change History and record the deleted ID (deletion is MAJOR).

```markdown
## Deleted Decision Records

| ID    | Title  | Reason |
| ----- | ------ | ------ |
| DR-04 | <旧題> | <理由> |
```

(`<旧題>` = old title, `<理由>` = reason)

The new ID is the largest number among the `## DR-NN` headings and the ID column of the `## Deleted Decision Records`
table, plus 1.
Do not use any other text (such as Change History wording) for numbering.

#### E-3 MUST: Write Related IDs in Related, Together with the File That Defines Them

In `### Related`, write the IDs of the REQ / SPEC / DR that this decision affects or relies on, one per line.
If the decision involves adding or changing a requirement, write that requirement ID too.

- On each line, write the file that defines the ID before the ID. The reader does not have to search for the file from
  the ID
- Write the file as a path relative to the module directory. For a file of another module, prefix `<namespace>/<module>`
- Also write the GitHub Issues and PRs that triggered or originated the decision (A-1). Use `#<番号>` (番号 = number) for
  the same repository, and `<owner>/<repo>#<番号>` for another repository

```markdown
### Related

- requirements/requirements.md: REQ-F-003
- specifications/specifications-diff.md: R-DIF-002
- decision-records.md: DR-07
- <namespace>/<module> decision-records.md: DR-03
- GitHub Issue: #134
- GitHub PR: <owner>/<repo>#140
```

#### E-4 MUST: Keep version and Change History in Sync

When you add a DR, always update the frontmatter `version` and the Change History row together.

| Change                                                         | Version |
| -------------------------------------------------------------- | ------- |
| Adding a DR                                                    | MINOR   |
| Superseding, withdrawing, or deleting an existing DR           | MAJOR   |
| Clarifying wording or supplementing evidence in an existing DR | PATCH   |

A newly created file stays at `1.0.0` and is not raised.

Raise only one version per commit. If there is already an uncommitted version bump, do not add a new row.
Raise it once from the committed version, and merge the uncommitted rows into one row
([versioning rule](../../assets/inits/docs/rules/deckrd-rule-document-versioning.md)).

- Example: the committed version is `2.2.0`. Even if you run refine twice, the version is `2.2.1` and there is one row,
  `2.2.1`

PATCH touches the body of an existing DR, so it is an exception to A-2. `/deckrd dr --add` does not do PATCH.
Clarification is done only with `/deckrd dr --refine`, on the condition that the decision, Status, and Phase do not
change ([7. Refine Rules](#7-refine-rules)).

#### E-5 MUST: Do Not Contradict the Referenced Requirements and Specifications

DR statements must not contradict the latest content of the referenced requirements and specifications.
When you write or review a DR, read the relevant parts of the references and confirm that the targets, scopes, and
numbers match.

- NG: The DR includes `INPUT_BEFORE_SHA` in the targets for "compare names only". Specification R-ACT-040 excludes this
  env from the static check

If you find a contradiction, ask the user which side is correct. If the DR was written wrongly, fix the wording. If the
decision differs from the specification, replace it with a new DR or fix the specification.

#### E-6 SHOULD: Match `based-on` to the Latest Upstream Version

When the frontmatter has `based-on: requirements.md vX.Y.Z`, make it match the latest upstream version.
When the upstream version goes up, confirm that the DR content agrees with the new version, then update `based-on`. Do
not rewrite only the version without checking.

### F. Notation and Vocabulary

#### F-1 MUST: Follow the Language Rule

Headings (such as `### Context`) and field names (such as `**Status**`) are fixed in English. Write the body in the
specified language (LANG).
For `ja`, the body is in Japanese, and technical terms may stay in English. Keep one writing style (敬体／常体: polite or
plain form) within one file.

#### F-2 SHOULD: Do Not Write Information That Becomes Stale

Do not write information that ages over time, such as "last updated date", "current assignee", or "within this week".
A fact where the date has meaning (「2026-07 時点の測定で」, "in the measurement as of 2026-07") may be written as part of the
fact.

Do not name a state with words whose target changes with time, such as 「現行」, 「現在の」, 「新」, or 「旧」 ("current", "present",
"new", "old").
After implementation, 「現行」 can also be read as the state after the revision. Write 「改訂前」, 「改訂後」 ("before revision",
"after revision"), or version numbers.

- NG: `現行の入力 before-sha / after-sha を削除する。`
- OK: `改訂前の入力 before-sha / after-sha を削除する。`

#### F-3 SHOULD: Use Consistent Terms

Use the same terms as requirements / specifications. Do not call the same thing by different words.

#### F-4 MUST: Cause No Errors in the Project's Document Lint

Write a DR so that the project's formatter and document lint (markdownlint, textlint, and so on) report no errors.

- Follow the project's lint settings for the limits on sentence length, line length, and style
- If a sentence gets long because you added a definition or a reference, split the sentence or use a bullet list (H-2,
  H-3)
- Do not add lint disable comments (such as `textlint-disable`) to a DR
- dr-writer and dr-refiner run format and lint with the project's scripts after writing, and fix errors in the range
  they wrote themselves. Fix only by changing wording, and do not change the meaning of the decision
- When fixing lint, do not change the role of each sentence (fact, reference, decision). Do not newly create decision
  wording that was not in the approved text (「〜とする」, 「〜しなければならない」, 「MUST」)
  - NG: changing `本 Action だけの文言は、仕様の表に定める。` into `本 Action だけの文言は failed to list changed files とする。` (a reference turns
    into a decision)
  - OK: splitting into 2 sentences, `本 Action だけの文言 (failed to list changed files) もある。` and `その文言は、仕様の表に定める。`
- The range you wrote is: for `--add`, the new DR and the new Change History row; for `--refine`, the target DRs and the
  new row. Only report errors outside that range

### G. Checks Before Accepted

#### G-1 MUST: Do Not Set Accepted While Unresolved Matters Remain

A DR that has items in `### Open Questions` is `Proposed`.

When you finalize a Proposed DR, do not edit its body. Add a new DR with the resolved content as `Accepted`,
and replace the original Proposed DR with `**Supersedes**:` (E-1). The history up to finalization remains while the
append-only rule is kept.

#### G-2 SHOULD: Write a Revisit Trigger

In `Revisit Trigger` under Consequences, write what facts, if they appear, mean this DR must be reviewed.

- Example: `sessionId を持たないチャットログが現れたら、本 DR を見直す。`

### H. Readability

Treat the DR reader as a person who was not present at the decision. Write so that someone reading it for the first time
years later understands it by reading once from the top.

#### H-1 SHOULD: Put the Conclusion at the Start of Each Section

In the first sentence, Context states the problem, Decision states the decision, and Rationale states the biggest
reason. Put history and preconditions after that.

- NG: `当初は設定ファイルで切り替える案もあったが、運用中に変更したいという声があり、検討の結果、環境ごとに許可リストを分ける。`
- OK: `許可リストは環境ごとに分ける。目的は、運用中に接続先を変えられるようにすること。`

#### H-2 SHOULD: One Idea per Sentence

Write only one fact or one judgment in one sentence. Split a sentence that joins 3 or more points with commas.

#### H-3 SHOULD: Use Bullet Lists for Listings and Tables for Comparisons

Do not line up 3 or more parallel items inside a sentence. Use a bullet list. When you compare several options from the
same viewpoints, use a table.

#### H-4 SHOULD: Do Not Rely on Abbreviations or Demonstratives

- Write the full name of an abbreviation at its first appearance in that DR
- Do not point to another section with 「前述の」, 「上記」, or 「これ」 ("the aforementioned", "the above", "this"). Name what you
  point to (C-3)

## 5. What Often Happens When an AI Writes, and Countermeasures

| What often happens                                                                   | Countermeasure                                                                     |
| ------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------- |
| Packing in all information at hand (tasks, discussion history, implementation ideas) | Judge with D-1 and D-4, and drop what does not belong in a DR                      |
| Writing Context as generalities                                                      | C-1. Write only facts verified in code or documents                                |
| Filling in evidence or alternatives with invented stories                            | When information is missing, do not write it. Return what is missing as a question |
| Summarizing the conversation history into a DR on your own                           | Write a DR only for decisions the user explicitly stated                           |
| Writing vaguely, such as 「〜が望ましい」                                            | D-6. If you cannot state it definitively, use Proposed and Open Questions          |

## 6. Self-Check List

After writing a DR, check all of the following before output. Use the same table in reviews.

The "Timing" column shows at which stage dr-writer checks. draft checks the draft content, and apply checks the change
made to the file. `両方` means both.
At the draft stage, treat apply items as 「未実施」 (not yet run), and do not fail them.

| ID  | Strength | Timing | What to check                                                                                                   |
| --- | -------- | ------ | --------------------------------------------------------------------------------------------------------------- |
| A-1 | MUST     | draft  | The explanation is not left to an Issue, PR, or ticket number (the content is clear without opening the number) |
| A-2 | MUST     | apply  | The append position is right after the last DR, and existing bodies are unchanged                               |
| A-3 | MUST     | 両方   | Every DR section (including the last DR) ends with `---`                                                        |
| B-1 | MUST     | draft  | No reference by line number                                                                                     |
| B-2 | MUST     | draft  | References are unique by ID or section title, and decisions point to the DR that wrote them, not to the spec    |
| C-1 | MUST     | draft  | Context holds facts of this project, not generalities                                                           |
| C-2 | SHOULD   | draft  | Rationale has evidence, and each decided number has evidence                                                    |
| C-3 | MUST     | draft  | The problem, decision, and reason are clear from the DR alone                                                   |
| C-4 | MUST     | draft  | Copied listings state whether they are complete or partial, and the scope of claims matches the listing         |
| C-5 | MUST     | draft  | Places listing the same target (such as Decision and Consequences) have the same items                          |
| D-1 | MUST     | draft  | No migration plan, progress, task table, or checkbox                                                            |
| D-2 | MUST     | draft  | No implementation code                                                                                          |
| D-3 | MUST     | draft  | Scope has the scope of application and "what is not decided" (with where it is delegated)                       |
| D-4 | MUST     | draft  | Only statements that need no rewrite when the implementation changes while the decision is kept                 |
| D-5 | SHOULD   | draft  | Fits in one theme, and several decisions are numbered                                                           |
| D-6 | MUST     | draft  | Decision is stated definitively                                                                                 |
| D-7 | MUST     | draft  | Every alternative has a rejection reason                                                                        |
| E-1 | MUST     | 両方   | draft: Supersedes has a scope. apply: the old DR Status was updated (only when Accepted)                        |
| E-2 | MUST     | 両方   | DR-ID is the max over headings and the deleted table, plus 1, and is not reused                                 |
| E-3 | MUST     | draft  | Related has the related IDs and the origin Issues and PRs, and each line writes the file before the ID          |
| E-4 | MUST     | apply  | version and Change History match, and uncommitted version bumps are merged into one row                         |
| E-5 | MUST     | draft  | No contradiction in targets, scopes, or numbers with the relevant parts of referenced requirements and specs    |
| E-6 | SHOULD   | draft  | `based-on` matches the latest upstream version (checked per file)                                               |
| F-1 | MUST     | draft  | Headings and field names are in English, and the body is in the specified language                              |
| F-2 | SHOULD   | draft  | No stale-prone information, and no words whose meaning changes with time such as 「現行」, 「新」, 「旧」       |
| F-3 | SHOULD   | draft  | Terms are the same as in requirements and specifications                                                        |
| F-4 | MUST     | apply  | After format and lint, there are no lint errors in the range you wrote                                          |
| G-1 | MUST     | draft  | A DR with Open Questions is Proposed                                                                            |
| G-2 | SHOULD   | draft  | There is a Revisit Trigger                                                                                      |
| H-1 | SHOULD   | draft  | Each section starts with its conclusion                                                                         |
| H-2 | SHOULD   | draft  | One idea per sentence                                                                                           |
| H-3 | SHOULD   | draft  | 3 or more parallel items are bullet lists, and option comparisons are tables                                    |
| H-4 | SHOULD   | draft  | Abbreviations are defined at first use, and demonstratives do not point to other sections                       |

In refine, review with the draft and `両方` items (classify them by 7.3).
Among the apply items, read A-2 as the invariants in 7.1, and E-4 as the PATCH version update. Check F-4 as it is.
E-2 is a rule for assigning new numbers, so in refine read it as a check that "the DR-IDs stay the same as before, with
no duplicates and no reuse".

## 7. Refine Rules

`/deckrd dr --refine` rewrites existing DRs only within the range of this section. refine is an exception to A-2
(append-only), and the version is PATCH (E-4).

### 7.1 What Must Not Change

The following items must be the same before and after refine. If even one changes, treat it as a change of decision, not
a clarification.

| ID  | Invariant item                                                           | How to compare                                                     |
| --- | ------------------------------------------------------------------------ | ------------------------------------------------------------------ |
| R-1 | The `DR-NN` in the heading                                               | The strings match                                                  |
| R-2 | The `**Phase**`, `**Status**`, and `**Supersedes**` lines                | The whole lines match (an absent line stays absent)                |
| R-3 | The 「決定 N」 numbers and what each decision sets                       | The set of numbers matches, and each decision has the same meaning |
| R-4 | The set of options in Alternatives Considered                            | Do not add or remove options                                       |
| R-5 | Existing IDs in Related                                                  | Do not delete them (additions are limited to those listed in 7.2)  |
| R-6 | The number and order of DRs, and the `## Deleted Decision Records` table | They match                                                         |
| R-7 | Items in Open Questions                                                  | Do not add items, and do not remove them as resolved (G-1)         |

You may fix the heading title (after `DR-NN:`) only by rephrasing that does not change the content of the decision.

### 7.2 What May Change

- Wording, sentence splitting, and structure within a section (the H rules)
- Rewriting places that leave the explanation to an Issue or PR number (A-1). Do not remove a number that was added as a
  source after the content was written
- Replacing line number references (B-1, B-2)
- Removing migration plans, progress, and checkboxes (D-1). Keep constraints related to the decision
- Unifying terms (F-3) and removing stale-prone information (F-2)
- Changing headings and field names to English and reordering them to follow the template (F-1)
- Adding, to each Related line, the file that defines the ID (E-3)
- Appending to Related the Issue and PR numbers found in that DR's body or in a Change History row that names that DR
  (E-3)
- Wording changes to fix lint errors (F-4)
- Adding missing `---` separator lines (A-3)
- Where a decision is pointed to by a specification section, replacing it with the DR that wrote the decision (B-2)
- Adding a reference to evidence written in another DR of the same file (C-2)
- Aligning conflicts inside a DR to the Decision (C-5). Do not change the Decision side
- Supplements based on the user's answers: "what is not decided" in Scope, rejection reasons of alternatives, evidence
  in Rationale, and Revisit Trigger

Without the user's answer, do not invent and fill in evidence, reasons, or scope ("Filling in evidence or alternatives
with invented stories" in section 5).

### 7.3 Classifying Findings

Split the findings of a refine review into the following 3 classes.

| Class       | Meaning                                                                                                                                                                                        | Handling                                                                                                                                              |
| ----------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| `rewrite`   | Fixable within the range of 7.2                                                                                                                                                                | Rewrite                                                                                                                                               |
| `ask`       | Fixing needs information that is not in the DR (such as a gap in D-3, D-7, C-2, or G-2). Or the DR contradicts a reference, and the DR alone cannot determine which side is correct (E-5, C-4) | Ask the user. If the answer is that the DR was written wrongly, fix it within 7.2. If the answer is that the decision differs, move it to `supersede` |
| `supersede` | Fixing would change an item in 7.1 (for example, D-4 implementation details are part of the decision)                                                                                          | Do not rewrite. Report that a new DR should be added with `/deckrd dr --add` to supersede it                                                          |

When in doubt, use `supersede`. Choose not rewriting over a rewrite that changes the meaning.

For an `ask` of E-5 or C-4, attach quotes of the relevant parts from both the DR side and the reference side.

### 7.4 File-Level Checks

Apart from the per-DR checks, confirm the following for the whole file.

- E-6: Whether `based-on` matches the latest upstream version. Report it if it does not. refine does not rewrite
  `based-on` (because the content needs to be checked)
- E-4: Whether there is an uncommitted version bump. If there is, merge it into one row when applying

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
| 2026-12-01 | 1.6.0   | Translate to English; state that its language does not set the DR language; add the F-3 self-check row           |
