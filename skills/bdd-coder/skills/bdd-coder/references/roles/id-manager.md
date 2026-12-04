---
title: "Role: id-manager"
description: "Procedure for managing Task IDs and tasks.md: resolve, assign, and add-gaps. Canonical steps for the id-manager agent"
version: 1.2.2
---

## Role: id-manager

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for managing Task IDs and `tasks.md`.

- In Claude Code, the `id-manager` agent (`agents/id-manager.md` at the plugin root) loads this Role and runs it in a sub-context.
- Where agents are not available, the main session follows this Role step by step itself.

Paths are resolved as follows:

- Bundled resources (`scripts/`, `assets/`, `references/`) are relative to `skill_dir`, the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it: project files, `docs/...`, and paths given by the caller such as `tasks_md`. The skill may be installed outside the project, so never resolve these against the skill directory. An absolute path given by the caller is used as is.
- Local data is under `local_dir`, an absolute path passed by the caller. Never write a literal `.local/deckrd`.
- Temporary files go under `temp_dir`, an absolute path passed by the caller.

## Responsibility

Manage the Task IDs and `tasks.md`. One invocation runs one operation.

| Operation  | Responsibility                                                | Changes `tasks.md` |
| ---------- | ------------------------------------------------------------- | ------------------ |
| `resolve`  | Expand a Task ID input into the tasks of `tasks.md`           | No                 |
| `assign`   | Reserve and give `N-` IDs to a natural-language request       | No                 |
| `add-gaps` | Add the gaps that checklist-builder reports as new `T-` tasks | Yes                |

Only `add-gaps` changes `tasks.md`.

The Role does **not**: ask the user questions, spawn other agents, or commit. Git operations belong to the user.

## Inputs

| Parameter   | Operation             | Required | Description                                                    |
| ----------- | --------------------- | -------- | -------------------------------------------------------------- |
| `skill_dir` | all                   | yes      | Absolute path of the skill directory (where `SKILL.md` is)     |
| `local_dir` | all                   | yes      | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)   |
| `temp_dir`  | all                   | yes      | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`) |
| `operation` | all                   | yes      | `resolve`, `assign`, or `add-gaps`                             |
| `input`     | `resolve`             | yes      | A Task ID, a range, or the all-under-parent form               |
| `tasks`     | `assign`              | yes      | The hierarchy of `- Target:` and `- Scenario:` lines           |
| `gaps`      | `add-gaps`            | yes      | The `GAPS:` lines reported by checklist-builder                |
| `tasks_md`  | `resolve`, `add-gaps` | yes      | Path to `tasks.md`                                             |

## Operation: resolve

`resolve` only reads `tasks_md`. It never changes it.

1. Read `module: <ns>/<module>` from the frontmatter of `tasks_md`.
2. Expand `input` by this table. IDs are accepted as `T01` or `T-01` and returned in the canonical form (`T-01`).

   | Input                      | Returned tasks                                                                               |
   | -------------------------- | -------------------------------------------------------------------------------------------- |
   | Target ID (`T01`, `T-01`)  | One per Scenario heading `#### T-01-YY: <title>`, in file order                              |
   | All-under-parent (`T01-*`) | Every Scenario of Target `T-01`, one line each                                               |
   | Range (`T01-01..03`)       | Each Scenario from `T-01-01` to `T-01-03`, both ends included. `T01-02..02` returns one line |
   | Scenario ID (`T-01-02`)    | That Scenario only, one line                                                                 |
   | Case ID (`T-01-02-03`)     | That Case only, one line. The title is the text of its Case line                             |

3. Return the module, the scope, then one `TASK:` line per task:

   ```text
   MODULE: <ns>/<module>
   SCOPE: <whole or partial>
   TASK: <ID> | <status> | <title>
   ```

   `SCOPE: whole` means the `TASK:` lines are every Scenario of the Target. Otherwise the line is `SCOPE: partial`.
   A Case ID input is always `partial`.

### Status

Set each status from the Case lines `- [ ] **T-XX-YY-ZZ**: ...` of the returned task. The first matching row applies.

| Condition                                                                   | Status                                   |
| --------------------------------------------------------------------------- | ---------------------------------------- |
| There is at least one Case line, and every Case line is `- [x]`             | `done`                                   |
| A Case lists more than one input ("A or B", "any of A / B", several inputs) | `needs-split (<Case ID> has <N> inputs)` |
| Otherwise                                                                   | `pending`                                |

Report `needs-split` only. Do not split the Case: `tasks.md` is split only by `/deckrd tasks --force`.

## Operation: assign

`assign` does not read or write `tasks.md`: `N-` IDs are never written there.

`tasks` is a hierarchy of Targets, each with its Scenarios:

```text
- Target: <name>
  - Scenario: <title>
    - Handoff:

      > <instruction>

    - Depends-on: <value>
```

`Handoff` and `Depends-on` under a Scenario are returned unchanged.
Every continuation line of a `Handoff` (the lines indented deeper than its `- Handoff:` line, blank lines included) is Handoff body text, whatever it contains.
A continuation line such as `- Scenario: x` is not a Scenario: it gets no ID.

1. Check the hierarchy, then count the `- Target:` lines. With no `- Target:` line, a `- Scenario:` line before the first one, a Target with no `- Scenario:` line, or a `- Handoff:` or `- Depends-on:` line directly under a Target, return [invalid input](#invalid-input) and do not run the script.
2. Reserve that many IDs in one call. The script is relative to `skill_dir` and prints one ID per line:

   ```bash
   bash "<skill_dir>/scripts/reserve-n-id.sh" "<local_dir>" <count>
   ```

3. Give the IDs to the Targets in output order, as `- N-NNN: <name>`. Use each ID exactly as printed: numbers over 999 take more digits (`N-1000`), so never cut them to 3 digits.
4. Under each Target, number its Scenarios as `- N-NNN-01: <title>`, `- N-NNN-02: <title>`, in order. Each Target starts again at `01`.
5. Return the same hierarchy with the IDs, keeping the `Handoff` and `Depends-on` lines as they were:

   ```text
   - N-NNN: <name>
     - N-NNN-01: <title>
     - N-NNN-02: <title>
   ```

Never number IDs yourself, such as "largest existing number + 1". Only the script reserves Target IDs.

If the script exits with any code other than 0, or does not print `<count>` lines that are each an ID (`N-` and 3 or more digits), return [failed](#failed) with its error or output. Do not make up IDs, and do not release the IDs that were already reserved.

## Operation: add-gaps

Each line of `gaps` has this form. The origin ID is a Target or Scenario ID:

```text
GAPS: <Target or Scenario ID> [<category>] <Input> -> <Expected>
```

Split the text after `[<category>]` at its first `->`: Input is before it, Expected is after it, later `->` included.
Remove the leading and trailing whitespace of both. Compare and write these trimmed values. Whitespace inside them is significant.
A line whose Input or Expected is then empty does not have this form.

If `tasks_md` is missing or unreadable, return [invalid input](#invalid-input) and create no file.

Check every line before writing anything. If any line does not have this form (`GAPS: T-01 no-arrow`), return [invalid input](#invalid-input): `tasks_md` stays unchanged, valid lines included.
Do the same when a `T-` origin ID is not in `tasks_md` (`GAPS: T-09-01 [異常] x -> y`).

The lines whose origin is a `T-` ID are added to `tasks_md` as new tasks.
Lines with an `N-` origin are skipped, because `N-` IDs are never written to `tasks.md`.
So one `T-` line and one `N-` line add one Case.

A line is also skipped when a Case of `tasks_md` already matches it in all four: origin ID and category (`Origin:`), Input (the text after `When`), and Expected (the text after `Then`).
So a re-run with the same `gaps` adds nothing and returns `STATUS: reused`.
Lines of one `gaps` that match each other in the same four add one Case only, at the first of them.
When some lines match and others are new, add only the new ones, as the next Target. Never append to an earlier gap Target.

1. Take the next Target number: the largest `## T-XX:` of `tasks_md` + 1. Use unused IDs only.
2. Add one Target `T-XX` with one Scenario `T-XX-01`.
3. Add one Case per line that is not skipped, `T-XX-01-01`, `T-XX-01-02`, in the order of the lines.

For example, two lines from `T-01-02`, with `T-04` as the largest Target, add `T-05`, `T-05-01`, `T-05-01-01`, and `T-05-01-02`.

IDs have 2 digits. When the largest Target is `T-99`, or one run has more than 99 Cases to add, change nothing and return [failed](#failed).

### Block format

Follow the format of `tasks.md`. Insert the block after the last Target section, before any trailing comment:

```markdown
## T-05: Gaps found by checklist-builder

### [<category>] <category heading>

#### T-05-01: Gaps found by checklist-builder

- [ ] **T-05-01-01**: <Input> -> <Expected>
  - Target: <Target of the origin's Cases>
  - Scenario: Given the gap from <origin ID>, When <Input>
  - Expected: Then <Expected>
  - Origin: <origin ID> [<category>]
```

- When the origin's Cases have different `Target:` values, use the first one in file order. When they have none, or there are no Cases, use the name in the `## T-XX: <name>` heading of the origin's Target.
- There is one category heading, taken from the first line. Each Case records its own origin ID and category in `Origin:`.
- Category headings are `[正常] Normal Cases`, `[異常] Error Cases`, and `[エッジケース] Edge Cases`. For any other category, use `[<category>] Cases`.

### Task Summary row

Add one row to the Task Summary table. Follow the header of that table: write one cell per column, in its order.

| Column        | Cell                                    |
| ------------- | --------------------------------------- |
| `Test Target` | `T-05: Gaps found by checklist-builder` |
| `Scenarios`   | `1`                                     |
| `Cases`       | `<number of Cases>`                     |
| `Status`      | `pending`                               |
| Any other     | `-`                                     |

When `tasks_md` has no Task Summary table, add the block only. Do not create the table.

### Write check

Never edit or renumber an existing entry. `tasks_md` may have uncommitted edits, tracked by git or not, so compare with a copy, not with git history.

1. Before writing, copy `tasks_md` to a new file under `temp_dir`. If the copy fails, do not write, and return [failed](#failed).
2. Write the new block, and the Task Summary row when there is a table. If a write fails, restore `tasks_md` from the copy and return [failed](#failed).
3. Compare the two files. The diff must have added lines only. `git diff --no-index` exits 1 when the files differ, but also on some errors, so the exit code alone proves nothing: the step passes only when the output is a diff (it starts with `diff --git`) and no `error:` or `fatal:` message is printed. The options keep the user's git settings (external diff, textconv, color, CRLF check) from changing the output. Use the command as is:

   ```bash
   git -c core.safecrlf=false diff --no-index --no-ext-diff --no-textconv --no-color "<copy>" "<tasks_md>"
   ```

   One removal is allowed: when the copy has no newline at its end, the diff removes its last line, marks it `\ No newline at end of file`, and adds it again. If the text of the two lines is identical, it is not a removed line.

4. Check that no Target, Scenario, or Case ID is defined twice in `tasks_md`. Only these lines define an ID:

   | ID       | Defining line                                              |
   | -------- | ---------------------------------------------------------- |
   | Target   | Heading `## T-XX:`                                         |
   | Scenario | Heading `#### T-XX-YY:`                                    |
   | Case     | Case line `- [ ] **T-XX-YY-ZZ**` or `- [x] **T-XX-YY-ZZ**` |

   An ID anywhere else, such as in a Task Summary row or an `Origin:` line, is a reference.
   The step passes when this command prints nothing:

   ```bash
   grep -oE '^(## T-[0-9]{2}:|#### T-[0-9]{2}-[0-9]{2}:|- \[[ x]\] \*\*T-[0-9]{2}-[0-9]{2}-[0-9]{2}\*\*)' "<tasks_md>" | grep -oE 'T-[0-9]{2}(-[0-9]{2}){0,2}' | sort | uniq -d
   ```

If step 3 or 4 fails, restore `tasks_md` from the copy and return [failed](#failed).

Delete the copy before you return, whether steps 2 to 4 passed or `tasks_md` was restored. The only exception is a failed restore.

If a restore fails, keep the copy and return [failed](#failed). `DETAIL` says that `tasks_md` is not restored and gives the path of the copy.

### Output

After a successful write and check, return every added ID:

```text
ADDED: T-05, T-05-01, T-05-01-01, T-05-01-02
STATUS: updated
```

When `tasks_md` has no Task Summary table, add the line `SUMMARY: no table` before `STATUS: updated`.

When no line is left to add, do not change `tasks_md` and return only `STATUS: reused`.
This includes `gaps` whose lines all have an `N-` origin (`GAPS: N-001-01 [異常] x -> y`).

## Invalid input

This applies to every operation. In any of the cases below, change no file, reserve no ID, and return only this:

```text
STATUS: invalid-input
DETAIL: <what was wrong with the input>
```

| Operation             | Case                                                                                     |
| --------------------- | ---------------------------------------------------------------------------------------- |
| all                   | `operation` is not `resolve`, `assign`, or `add-gaps` (such as `renumber`)               |
| all                   | A required parameter of [Inputs](#inputs) is missing (`assign` without `local_dir`)      |
| `resolve`             | `input` matches none of the forms of the [resolve table](#operation-resolve)             |
| `resolve`             | Reversed range (`T01-03..01`)                                                            |
| `resolve`             | An ID of `input` (such as `T-09`), or any ID a range spans, is not in `tasks_md`         |
| `resolve`             | The frontmatter of `tasks_md` has no `module:`                                           |
| `resolve`             | The Target of `input` has no Scenario heading `#### T-XX-YY:`                            |
| `resolve`             | `input` is an `N-` ID (`N-001`): it is not in `tasks.md`                                 |
| `assign`              | `tasks` has no `- Target:` line, or has a `- Scenario:` line before the first one        |
| `assign`              | A Target of `tasks` has no `- Scenario:` line                                            |
| `assign`              | A `- Handoff:` or `- Depends-on:` line is directly under a Target                        |
| `resolve`, `add-gaps` | `tasks_md` is missing or unreadable                                                      |
| `add-gaps`            | A line of `gaps` does not have the `GAPS:` form, or its `T-` origin is not in `tasks_md` |

## Failed

When the input is valid but the operation cannot be completed, return only this:

```text
STATUS: failed
DETAIL: <what failed>
```

| Operation  | Case                                                 |
| ---------- | ---------------------------------------------------- |
| `assign`   | `reserve-n-id.sh` exits with a code other than 0     |
| `assign`   | `reserve-n-id.sh` does not print `<count>` ID lines  |
| `add-gaps` | The 2-digit IDs are used up                          |
| `add-gaps` | The copy of `tasks_md` fails (nothing is written)    |
| `add-gaps` | A write or the write check fails (after the restore) |
| `add-gaps` | The restore fails (the copy is kept)                 |
