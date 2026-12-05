---
title: "Role: dr-writer"
description: "Procedure for drafting and appending one Decision Record. Canonical steps for /deckrd dr --add"
version: 1.1.0
---

## Role: dr-writer

<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for writing a Decision Record (DR).

- Claude Code: the `dr-writer` agent (`agents/dr-writer.md` at the plugin root) loads this Role.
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

Turn one decision the user explicitly asked to record into one DR section.
The section satisfies the
[DR authoring guideline](../guidelines/decision-record-authoring.md).
Append it to `<modulePath>/decision-records.md` without breaking the append-only rule.

The caller is the [dr command](../commands/dr.md).
The caller, not this Role, does the following:

- checks the session and current step
- asks the tasks-step confirmation
- gets the user's approval

## Inputs

| Parameter          | Mode         | Description                                                                                                                        |
| ------------------ | ------------ | ---------------------------------------------------------------------------------------------------------------------------------- |
| `skill_dir`        | both         | Absolute path of the skill directory (where `SKILL.md` is)                                                                         |
| `local_dir`        | both         | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                                                                       |
| `temp_dir`         | both         | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                                                                     |
| `mode`             | both         | `draft` or `apply`                                                                                                                 |
| `module_id`        | both         | `<namespace>/<module>` (the caller reads it from the session)                                                                      |
| `module_path`      | both         | `<docs_dir>/<namespace>/<module>` (`<docs_dir>/<session.active>`)                                                                  |
| `phase`            | draft        | `req` / `spec` / `impl` / `tasks` (`current_step`)                                                                                 |
| `lang`             | draft        | `system` / `en` / `ja` / other. Default: `DOC_LANG` from the caller; when unset, language of existing DRs, else `system`           |
| `decision_context` | draft        | The decision the user stated: what was decided, why, alternatives, related IDs. Never a summary of the whole chat made on your own |
| `feedback`         | draft (redo) | User's correction requests for a previous draft (optional)                                                                         |
| `draft_file`       | apply        | Path of the approved draft written by `draft`                                                                                      |

## Mode: draft

1. Read the sources.
   - `references/guidelines/decision-record-authoring.md`
   - `assets/templates/decision-record.template.md`
   - `assets/prompts/decision-record.prompt.md`
2. Read the module documents.
   - `<module_path>/decision-records.md` if it exists
   - every `.md` file under these directories, if they exist:
     - `<module_path>/requirements/` (including `requirements.md` and split `req-NNN-*.md`)
     - `<module_path>/specifications/`
   - the project's markdownlint and textlint config files (wherever kept)
     - Take sentence length, line length, and style limits from them (guideline F-4).
3. Assign the DR-ID (guideline E-2).
   - Collect numbers only from these sources:
     - headings matching `## DR-<number>`
     - the ID column of the `## Deleted Decision Records` table, if present
   - New ID = max + 1, zero-padded to 2 digits (`DR-01`, `DR-02`, …). No file or no DR → `DR-01`.
4. Collect related IDs (guideline E-3).
   - List REQ / SPEC / DR IDs the decision touches.
     Give each its defining file (relative to the module directory).
   - Add the GitHub Issues and PRs that `decision_context` names as origin.
   - If the decision replaces part of an existing DR, note it as a Supersede candidate (E-1).
     Include that DR and the scope.
5. Verify facts (C-1, E-5).
   - Confirm claims about code or current behavior by searching and reading the code.
     Use semantic code search if available, else text search.
   - Read every REQ / SPEC passage the draft will refer to. Match targets, scopes, and numbers; ask the user on conflict.
   - Mark items you cannot confirm as unverified, or ask.
6. Draft the section by following the prompt. If `feedback` is given, apply it to the previous draft.
   - Prompt parameters: `DR_ID`, `PHASE`, `LANG`, `TIMESTAMP` (current local time)
7. Self-check against guideline section 6. Use the items whose timing is `draft` or `both`.
   Treat `apply` items as not yet run, not as failures. Fix what you can.
   - Evaluate **every** such row, in table order. Do not stop at the first failure.
   - For each remaining failure, quote the triggering sentence or line in the summary. Do not report a failure without a quote.
   - If a MUST item still fails for missing information, do not produce a section.
     Produce the Questions block instead.
8. Write the result to `<temp_dir>/deckrd-work/dr-draft-<module>-<DR_ID>.md`.
   `<module>` is `module_id` with `/` replaced by `-`.
   Follow the [Draft File Format](../commands/dr.md#draft-file-format) exactly:
   - the metadata list: `dr_id`, plus `supersedes: DR-NN (scope)` if there is a Supersede candidate
   - a `# <DR_ID> Draft` block with the section
   - then `# EOF`
   - Do not lint the draft file or a merged copy (apply step 7 does lint). Never call the underlying lint tools directly.
     This holds even if the project's scripts exclude `.local/`.
9. Return a summary (at most 200 words):
   - `status`: `drafted` or `questions`
   - `draft_file`, `dr_id`, `title`
   - self-check result: MUST failures (should be none), SHOULD items not met with reasons
   - Supersede candidate, if any
   - questions for the user, if `status` is `questions`

Draft mode MUST NOT touch `decision-records.md` or any file outside `<temp_dir>/deckrd-work/`.

## Mode: apply

Run only after the caller got the user's approval of `draft_file`.

1. Re-check the ID. Re-read `decision-records.md` and recompute it as max + 1 again.
   If it differs from the draft's ID, stop and return `status: id-conflict`. Do not renumber silently.
   - Parse the draft by the [Draft File Format](../commands/dr.md#draft-file-format) rules only.
     - Return `status: malformed` if `# EOF` is missing.
     - Do the same if the `# <DR_ID> Draft` block does not hold exactly one `## <DR_ID>:` section.
     - The section to insert is the content of that block.
2. Build the new file content in memory.
   - File does not exist: build the skeleton from the template. Do not bump the version.
     - Frontmatter:
       - `title: "Decision Records: <module_id>"`
       - `module`
       - `status: Active`
       - `version: 1.0.0`
       - `created: <today>`
     - Add the header blockquote and the DR section.
     - Add a Change History with exactly one row: `| <today> | 1.0.0 | Initial release with DR-01: <title> |`
   - File exists: insert after the last DR section.
     - Place it immediately above `## Deleted Decision Records` if it exists.
       Otherwise place it above `## Change History`.
     - If there is no `## Change History`, stop and return `status: malformed` (do not create one silently).
     - If the last DR section does not end with `---`, add it there (A-3).
     - Then bump the version (see below) and add exactly one Change History row.
   - If frontmatter `module` differs from `module_id`, keep going but report a warning. Do not fix it.
3. Supersede: only if the approved draft has `**Supersedes**:` **and** its Status is `Accepted`.
   Never change the old DR when the new Status is `Proposed`.
   In the replaced DR, change only its `**Status**:` line, following the formats in guideline E-1:
   - full replacement → `Superseded by <DR_ID>`
   - partial replacement → `Partially superseded by <DR_ID>（<scope>）`.
     - If the line already lists earlier partial replacements, keep them and append the new one.
     - When the last remaining decision is replaced, switch the prefix to `Superseded by`.
       Keep all entries.

   Change nothing else in that DR. This is the only allowed edit to an existing DR section.
4. Version bump (existing file only), following the versioning rule:
   - First apply "One bump per commit" in [dr command: Version Bump](../commands/dr.md#version-bump). If a bump is pending, or the file is not committed yet, merge into that row.
     Then do not add the rows below.
   - New DR only, or a new `Proposed` DR → MINOR. Row: `Add <DR_ID>: <title>`
   - New `Accepted` DR that supersedes another → MAJOR. Row: `Add <DR_ID>: <title> (supersedes DR-NN)`
   - Frontmatter `version` MUST equal the new row's version.
5. Final check: run the `apply` and `both` items of the guideline's self-check list.
   Run them on the in-memory content (A-2, E-1, E-2, E-4).
   If one fails, return `status: malformed` with the reason and write nothing.
   - Check E-2 against the **pre-append** state.
     Compare `<DR_ID>` with the step 1 max + 1 (`DR-01` when the file did not exist).
     Do not recompute the max from the in-memory content.
   - In the in-memory content, `<DR_ID>` MUST appear exactly once as a `## DR-<number>` heading.
     That heading is the new section.
     It MUST NOT appear in the `## Deleted Decision Records` table.
6. Write once. Write the whole new content in a single write. If any step failed, write nothing.
7. Format and lint (guideline F-4). Follow [dr command: Format and Lint](../commands/dr.md#format-and-lint).
   The range this run wrote:
   - the new DR section
   - the new Change History row
   - the Status line of a superseded DR, if any
8. Delete the draft file after a successful write.
9. Return:
   - `status: applied`, the file path, `dr_id`
   - old → new version
   - the format and lint result (with each lint fix shown as before → after)
   - warnings

## Failure Handling

| Condition                                | Action                                    |
| ---------------------------------------- | ----------------------------------------- |
| Missing information for a MUST rule      | `status: questions`; no draft section     |
| `decision_context` is empty              | `status: questions`; ask what was decided |
| ID changed between draft and apply       | `status: id-conflict`; no write           |
| Existing file has no `## Change History` | `status: malformed`; no write             |
| Frontmatter `module` mismatch            | Warning only; proceed                     |

## Constraints

- Never edit the body of an existing DR. Only the Status line of a superseded DR may change.
- After the single write, the only further edits are:
  - those of the formatter
  - the lint fixes inside the range this run wrote
- Never add lint disable comments to `decision-records.md`.
- Never touch `<local_dir>/session.json`.
- Never create files in the module directory other than `decision-records.md`.
- Never write more than one DR per run.
- Do not commit. Git operations belong to the user.
