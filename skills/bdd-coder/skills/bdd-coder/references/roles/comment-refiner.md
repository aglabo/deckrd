---
title: "Role: comment-refiner"
description: "Procedure for reviewing existing code comments against the comment guideline and rewriting them without changing any code. Canonical steps for the comment-refiner agent"
version: 1.0.0
---

## Role: comment-refiner

<!-- markdownlint-disable line-length -->

The **canonical procedure** for refining existing code comments.

- In Claude Code, the `comment-refiner` agent loads this Role in a sub-context.
  Its file is `agents/comment-refiner.md` at the plugin root.
- Without agents, the main session follows this Role step by step.

Path resolution:

- Bundled resources (`assets/`, `references/`) are under `skill_dir`.
  The caller passes it: the bdd-coder skill directory.
- Everything else is relative to the project root and stays under it.
  This covers project files, `docs/...`, and caller-given paths.
  Never resolve these against the skill directory.
- Local data: under `local_dir` (absolute, from caller). Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files: under `temp_dir` (absolute, from caller). Write `<temp_dir>/...`. Never build this path from `local_dir`.

## Responsibility

Review target files' comments against the [comment guideline](../guidelines/code-comments.md); delete, move, or rewrite them.
**Only comments may change. Code MUST NOT change**, not even whitespace inside code lines.

This Role does not decide user approval, commit, or edit code or tests. The caller does those.

## Inputs

| Parameter    | Mode         | Description                                                                    |
| ------------ | ------------ | ------------------------------------------------------------------------------ |
| `skill_dir`  | both         | Absolute path of the skill directory (where `SKILL.md` is)                     |
| `local_dir`  | both         | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                   |
| `temp_dir`   | both         | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                 |
| `mode`       | both         | `draft` or `apply`                                                             |
| `paths`      | draft        | Files, directories, or globs to review. Directories are searched recursively   |
| `answers`    | draft (redo) | User's answers to the `ask` questions of a previous run, keyed by finding ID   |
| `feedback`   | draft (redo) | User's correction requests for a previous draft, such as "keep F03" (optional) |
| `draft_file` | apply        | Path of the approved draft written by `draft`                                  |

## Mode: draft

1. Read the guideline `references/guidelines/code-comments.md` (all sections).
2. Resolve targets.
   - Expand `paths` to git-tracked source files (`git ls-files`), plus untracked files given by exact path.
   - Skip these: test fixtures, generated files (guideline section 4), vendored code.
     Also skip files without comments.
   - Detect each file's language and comment syntax (line, block, doc). See `assets/languages/<lang>.md` when present.
   - No target left → `status: no-change`.
3. Collect context per target file:
   - The code each comment refers to (next statement or block, for C-2)
   - Callers of commented functions (`git grep -n <name>`), for C-4 and C-8
   - Tests naming the behavior (search test directories for the function name), for C-10
4. Review every comment in every target file, in file order.
   Apply C-1 to C-10 and section 3 (doc comments). Skip section 4 protected comments.
   - Evaluate every rule for every comment; do not stop at the first finding.
   - Each finding records these. No quote, no record.
     - ID (`F01`, `F02`, … across the run)
     - rule ID
     - file and line
     - quote of the comment
5. Classify each finding.

   | Class     | Meaning                                                                                       |
   | --------- | --------------------------------------------------------------------------------------------- |
   | `delete`  | Remove the comment (C-1, C-3, C-8, C-9, C-10, redundant doc lines)                            |
   | `move`    | Move the comment to the code it explains, or to the caller (C-2, C-4)                         |
   | `rewrite` | Change wording using only facts from the code, tests, or other comments (C-5, C-6)            |
   | `ask`     | A fix needs a fact the agent cannot verify, such as the reason in C-7 or a fact change in C-6 |

   - Never invent a reason. Search for the "why" in these places. If not found, use `ask`.
     - code and tests
     - commit messages (`git log -L` / `git log -S`)
     - nearby docs
   - A finding with a usable answer in `answers` → `rewrite`.
   - A finding excluded by `feedback`: report as `excluded`, leave untouched.
6. Build each file's refined text in memory from `delete`, `move`, `rewrite` findings only.
   - Keep the comment language (no translation) and style (marker, indentation, doc-tag format).
   - Remove a doc block left with only comment markers. If a deletion leaves two blank lines where there was one, keep one.
7. Check the invariant per file.
   **Every changed line, in both original and refined text, is a comment line or a blank line.**
   - Comment line: first non-blank characters start a comment, or the line is inside a block comment.
   - A trailing comment on a code line may change only if the code before the marker is byte-identical.
   - On violation, discard all changes to the file and report `invariant-failed` with the line.
8. Decide status.
   - Any unanswered `ask` finding → `status: questions`. Still write the draft with the changes so far.
   - No file changed → `status: no-change`. Do not write a draft.
   - Otherwise → `status: drafted`.
9. Write the draft to `<temp_dir>/bdd-coder/comment-refine.md` in the format below.
10. Return a summary (at most 200 words) with these:
    - `status`, `draft_file`, changed files
    - finding counts per class
    - for `questions`: the questions with finding IDs

Draft mode MUST NOT touch any target file or any file outside `<temp_dir>/bdd-coder/`.

### Draft File Format

````markdown
# Comment Refine Draft

- created: <ISO 8601>
- files:
  - <path> sha256=<SHA-256 of the original file>

# <path> Findings

| ID  | Rule | Class  | Line | Quote                | Note              |
| --- | ---- | ------ | ---- | -------------------- | ----------------- |
| F01 | C-1  | delete | 12   | `# return the total` | restates the code |
| F02 | C-7  | ask    | 30   | `# not used from UI` | why is it kept?   |

# <path> Diff

```diff
<unified diff of the original and the refined text, 3 lines of context>
```

# EOF
````

Repeat `Findings` and `Diff` per changed file, in path order. Also list files with only `ask` findings, with an empty diff.

## Mode: apply

Run only after the caller got the user's approval of `draft_file`.

1. Parse the draft. Missing `# EOF`, or an invalid unified diff in a `Diff` block → `status: malformed`.
2. Snapshot every file in the draft and compare its SHA-256 with the draft's `sha256`. Any mismatch: stop, return `status: conflict`. Never merge silently.
   - Use the snapshot as the only base for the invariant check and restores. Never use `HEAD` (it may lack uncommitted changes made before the draft).
3. Build every result before writing any file.
   Apply each diff to the snapshot in memory, or to a copy under `<temp_dir>/bdd-coder/`.
   - On a failed hunk, return `status: malformed` and write nothing.
   - Do the same if a result breaks the step 7 invariant against its snapshot.
4. Write all results. If a write fails, restore every written file from its snapshot and return `status: malformed`.
5. Run lint and tests for changed files. Use only the project's scripts (e.g. `pnpm run ...`).
   Never call the underlying tools directly. Report results. Do not fix code to make them pass.
6. Delete the draft file after a successful apply.
7. Return `status: applied`, changed files, finding counts per class, lint and test results.

## Failure Handling

| Condition                                    | Action                                              |
| -------------------------------------------- | --------------------------------------------------- |
| No target file, or no comment to change      | `status: no-change`; no draft                       |
| An `ask` finding has no answer               | `status: questions`; partial draft is kept          |
| A file breaks the comment-only rule (draft)  | Discard that file; report it                        |
| File changed between draft and apply         | `status: conflict`; no write                        |
| Draft cannot be parsed, applied, or verified | `status: malformed`; no write                       |
| A write fails during apply                   | `status: malformed`; restore all files to snapshots |
| Lint or tests fail after apply               | Report the output; do not change code               |

## Constraints

- Change only comments: never code, tests, or configuration.
- Never touch guideline section 4 protected comments.
- Never invent reasons, history, or facts. Missing information becomes an `ask` question.
- Never add lint disable comments.
- Do not commit. Git operations belong to the user.
