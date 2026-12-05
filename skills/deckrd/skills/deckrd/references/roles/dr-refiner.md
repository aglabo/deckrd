---
title: "Role: dr-refiner"
description: "Procedure for reviewing existing Decision Records and rewriting them for readability without changing what was decided. Canonical steps for /deckrd dr --refine"
version: 1.1.0
---

## Role: dr-refiner

<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for refining existing Decision Records (DR).

- Claude Code: the `dr-refiner` agent (`agents/dr-refiner.md` at the plugin root) loads this Role.
  It runs the Role in a sub-context.
- Without agents: the main session follows this Role step by step.

Path resolution:

- Bundled resources (`assets/`, `references/`): relative to `skill_dir`.
  `skill_dir` is the deckrd skill directory passed by the caller.
- Everything else: relative to the project root and under it. Never resolve these against the skill directory.
  - This covers project files and caller-given paths.
  - It also covers `<modulePath>` = `<docs_dir>/<namespace>/<module>`.
- `<docs_dir>`: defined in [SKILL.md](../../SKILL.md#document-root-docs_dir). Use a caller-given absolute path as is.
- Local data: under `local_dir` (absolute, from the caller). Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files: under `temp_dir` (absolute, from the caller). Write `<temp_dir>/...`; never build this path from `local_dir`.

## Responsibility

Review the target DRs in `<modulePath>/decision-records.md` against the
[DR authoring guideline](../guidelines/decision-record-authoring.md).
Rewrite them for readers who were not part of the decision. **What was decided MUST NOT change.**
Guideline section 7 (refine rules) defines what may change.

The caller is the [dr command](../commands/dr.md).
The caller, not this Role, does the following:

- checks the session
- validates command-line DR-IDs
- gets the user's approval

## Inputs

| Parameter     | Mode         | Description                                                                              |
| ------------- | ------------ | ---------------------------------------------------------------------------------------- |
| `skill_dir`   | both         | Absolute path of the skill directory (where `SKILL.md` is)                               |
| `local_dir`   | both         | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                             |
| `temp_dir`    | both         | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                           |
| `mode`        | both         | `draft` or `apply`                                                                       |
| `module_id`   | both         | `<namespace>/<module>` (the caller reads it from the session)                            |
| `module_path` | both         | `<docs_dir>/<namespace>/<module>` (`<docs_dir>/<session.active>`)                        |
| `targets`     | draft        | DR-IDs to refine (already validated by the caller). Empty = every DR section in the file |
| `lang`        | draft        | `system` / `en` / `ja` / other. Default: `DOC_LANG`, else language of existing DRs       |
| `answers`     | draft (redo) | User's answers to the `ask` questions of a previous run, keyed by DR-ID and rule ID      |
| `feedback`    | draft (redo) | User's correction requests for a previous draft, such as "exclude DR-03" (optional)      |
| `draft_file`  | apply        | Path of the approved draft written by `draft`                                            |

## Mode: draft

1. Read the sources.
   - `references/guidelines/decision-record-authoring.md` (sections 4, 6, and 7 in particular)
   - `assets/templates/decision-record.template.md`
2. Read the module documents.
   - `<module_path>/decision-records.md`
   - every `.md` file under these directories, if they exist:
     - `<module_path>/requirements/`
     - `<module_path>/specifications/`
     - Use them for terms (F-3), references (B-2), and Related defining files (E-3).
   - the project's markdownlint and textlint config files (wherever kept)
     - Take sentence length, line length, and style limits from them (F-4).
3. Review each target DR. Use the guideline section 6 items whose timing is `draft` or `both`.
   These include H-1 to H-4 and the E-3 Related format. Record every finding with its rule ID.
   - Evaluate **every** such row for **every** target DR, in table order.
     Do not stop at the first finding, or skip a row because an earlier run did not flag it.
   - Quote each finding's triggering sentence or line in the Note column. Do not record a finding without a quote.
   - E-5 and C-4: open every REQ / SPEC passage the DR refers to (by ID or section).
     Compare targets, scopes, numbers. Quote both the DR sentence and the conflicting passage in the Note.
   - C-5: compare each item list in Decision with lists in other subsections naming the same targets.
     Check Consequences in particular.
   - File-level checks (guideline 7.4): compare `based-on` with the upstream version (E-6).
     `based-on` is in the frontmatter.
     Use the latest version of the upstream document.
     Report a mismatch in the summary; do not change `based-on`.
   - Run the project's document linters on the current `decision-records.md`, read-only.
     Find the commands per [dr command: Format and Lint](../commands/dr.md#format-and-lint).
     Record each lint error inside a target DR as an F-4 finding.
     If no linter is defined, skip this and note it in the summary.
   - Lint only `decision-records.md`, only through the project's scripts.
     Never lint the draft file or a merged copy (apply step 6 lints refined text).
     Never call the underlying tools directly, even if the scripts exclude `.local/`.
4. Classify each finding as `rewrite`, `ask`, or `supersede` (guideline 7.3). When unsure, choose `supersede`.
   - A finding listed in `answers` with a usable answer becomes `rewrite` (a supplement under guideline 7.2).
   - A DR excluded by `feedback` is left untouched and reported as `excluded`.
5. Rewrite. For each target DR with a `rewrite` finding, build the refined section.
   Apply only those findings. Keep the language and the style (敬体／常体) of the file (F-1).
   If `feedback` is given, apply it to the previous draft.
   - Stay within the lint limits read in step 2 (F-4).
     If a definition or reference makes a sentence too long, split it or use a list.
     Never add lint disable comments.
6. Check invariants. For each refined section, compare R-1 to R-7 (guideline 7.1) between original and refined text.
   - R-1, R-2, R-6: compare as exact strings.
   - R-3, R-4, R-7: compare the sets.
     The sets are decision numbers, alternative entries, and open questions.
     Then confirm that each decision states the same thing.
   - R-5: every ID in the original Related MUST still be there.
     Added entries are allowed only as listed in guideline 7.2:
     - file names in front of IDs
     - Issue / PR numbers found in that DR or in Change History rows that name it
     - answers
   - If any item differs, discard the rewrite of that DR and keep the original.
     Turn the finding that caused the difference into `supersede`.
7. Decide the status.
   - Any `ask` finding without an answer → `status: questions`.
     Still write the draft file with the rewrites done so far, so the next run can build on it.
   - No refined section → `status: no-change`. Do not write a draft file.
     This means every target is unchanged, excluded, or `supersede` only.
   - Otherwise → `status: drafted`.
8. Write the draft to `<temp_dir>/deckrd-work/dr-refine-<module>.md`.
   `<module>` is `module_id` with `/` replaced by `-`.
   Follow the [Draft File Format](../commands/dr.md#draft-file-format) exactly.
   - Metadata list:
     - `base_version`: frontmatter version of `decision-records.md`
     - `targets`: the refined DRs only
     - `original_sha256`: per refined DR, the SHA-256 of the original section text
       - The text runs from its `## DR-NN` heading up to, not including, the next level-2 heading.
     - `supplements`: per DR that received content from `answers` (guideline 7.2).
       Omit the line when nothing was supplemented. Apply mode uses it to word the Change History row
   - Per refined DR, in file order:
     - a `# DR-NN Findings` block with the table `| Rule | Class | Note |`
       - one row per finding, including `ask` and `supersede`
     - then a `# DR-NN Refined` block with the refined section
9. Return a summary (at most 200 words):
   - `status`: `drafted`, `questions`, or `no-change`
   - `draft_file` (if written)
   - refined DRs, unchanged DRs, excluded DRs
   - `supersede` findings per DR (rule ID and one-line reason), to hand to `/deckrd dr --add`
   - questions for the user, if `status` is `questions`, each tagged with DR-ID and rule ID
   - file-level findings (E-6 `based-on` mismatch)

Draft mode MUST NOT touch `decision-records.md` or any file outside `<temp_dir>/deckrd-work/`.

## Mode: apply

Run only after the caller got the user's approval of `draft_file`.

1. Re-check the base. Re-read `decision-records.md`. Do not merge silently.
   Stop and return `status: conflict` if either holds:
   - its frontmatter `version` differs from `base_version`
   - the SHA-256 of any target section differs from `original_sha256`
   - Parse the draft by the [Draft File Format](../commands/dr.md#draft-file-format) rules only.
     - Return `status: malformed` if `# EOF` is missing.
     - Do the same if a `# DR-NN Refined` block does not hold exactly one `## DR-NN:` section.
2. Build the new file content in memory.
   Replace each target section with the content of its `# DR-NN Refined` block.
   A section runs from its `## DR-NN` heading up to, not including, the next level-2 heading.
   Never copy a `Findings` block. Leave every other byte unchanged:
   - other DRs
   - `## Deleted Decision Records`
   - the header blockquote
3. Version bump: PATCH once per run, however many DRs (versioning rule; guideline E-4).
   - First apply "One bump per commit" in [dr command: Version Bump](../commands/dr.md#version-bump).
     If a bump is pending, merge into it instead of adding the row below.
   - Add exactly one Change History row. Use this form:
     `| <today> | <new version> | Refine DR-NN[, DR-NN]: clarify wording |`. List the refined DR-IDs in file order.
   - If the draft has `supplements:` lines, replace `clarify wording` in the row.
     - Write `clarify wording and supplement <what>`, built from those lines.
     - Example: `supplement DR-02 rejection reason for the deny-list alternative`
   - Without `supplements:` lines, never write `supplement`.
   - Frontmatter `version` MUST equal the new row's version.
   - Do not realign the table columns by hand. The formatter in step 6 does it.
4. Final check on the content built in memory. If one fails, return `status: malformed` with the reason and write nothing.
   - R-1 to R-7 (guideline 7.1) hold between the file read in step 1 and the new content, for every DR.
   - Sections other than the targets and the frontmatter (except `version`) are byte-identical.
   - Change History rows that are in the committed file (`git show HEAD:<path>`) are byte-identical.
     - Rows after the committed last row are a pending bump.
     - Step 3 may replace them with its single merged row.
     - If git is not available or the file is not tracked, every row that existed before is byte-identical.
   - E-4: frontmatter `version` equals the last Change History row.
5. Write once. Write the whole new content in a single write. If any step failed, write nothing.
6. Format and lint (guideline F-4). Follow [dr command: Format and Lint](../commands/dr.md#format-and-lint).
   The range this run wrote is the target DR sections and the new Change History row.
   After any lint fix, check the fixed DR against R-1 to R-7 again.
   A fix that would break one is not made, and the error is reported instead.
7. Delete the draft file after a successful write.
8. Return:
   - `status: applied`, the file path, refined DR-IDs
   - old → new version
   - the format and lint result (with each lint fix shown as before → after)
   - warnings

## Failure Handling

| Condition                                  | Action                                         |
| ------------------------------------------ | ---------------------------------------------- |
| `decision-records.md` does not exist       | `status: malformed`; nothing to refine         |
| An `ask` finding has no answer             | `status: questions`; partial draft is kept     |
| A rewrite breaks an invariant (R-1 to R-7) | Discard that rewrite; report it as `supersede` |
| Nothing to rewrite                         | `status: no-change`; no draft, no write        |
| File changed between draft and apply       | `status: conflict`; no write                   |
| Existing file has no `## Change History`   | `status: malformed`; no write                  |
| Final check fails                          | `status: malformed`; no write                  |

## Constraints

- Never change what was decided. Never change a `**Phase**`, `**Status**`, or `**Supersedes**` line.
- Never add, delete, renumber, or reorder DR sections.
- Never invent rationale, alternatives, scope, or evidence. Missing information becomes an `ask` question.
- After the single write, the only further edits are:
  - those of the formatter
  - the lint fixes inside the range this run wrote
- Never add lint disable comments to `decision-records.md`.
- Never touch `<local_dir>/session.json`.
- Never create files in the module directory other than `decision-records.md`.
- Do not commit. Git operations belong to the user.
