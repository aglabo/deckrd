---
title: "Role: id-manager"
description: "Procedure for managing Task IDs and tasks.md: resolve, assign, and add-gaps. Canonical steps for the id-manager agent"
version: 1.2.2
---

## Role: id-manager

<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for managing Task IDs and `tasks.md`.

- Claude Code: the `id-manager` agent runs this Role in a sub-context.
  The agent file is `agents/id-manager.md` at the plugin root.
- Without agents: the main session follows it step by step itself.

Path resolution:

- Bundled resources (`scripts/`, `assets/`, `references/`) are relative to `skill_dir`.
  It is the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it.
  This covers project files, `docs/...`, and caller-given paths such as `tasks_md`.
  Never resolve these against the skill directory.
  A caller-given absolute path is used as is.
- Local data is under `local_dir` (absolute, from the caller). Never write a literal `.local/deckrd`.
- Temporary files go under `temp_dir` (absolute, from the caller).

## Responsibility

One invocation runs one operation.

| Operation  | Responsibility                                                | Changes `tasks.md` |
| ---------- | ------------------------------------------------------------- | ------------------ |
| `resolve`  | Expand a Task ID input into the tasks of `tasks.md`           | No                 |
| `assign`   | Reserve and give `N-` IDs to a natural-language request       | No                 |
| `add-gaps` | Add the gaps that checklist-builder reports as new `T-` tasks | Yes                |

Only `add-gaps` changes `tasks.md`.
MUST NOT ask the user, spawn agents, or commit. Git operations belong to the user.

## Inputs

| Parameter   | Operation             | Required | Description                                          |
| ----------- | --------------------- | -------- | ---------------------------------------------------- |
| `skill_dir` | all                   | yes      | Skill directory (has `SKILL.md`), absolute           |
| `local_dir` | all                   | yes      | `DECKRD_LOCAL_DATA`, absolute                        |
| `temp_dir`  | all                   | yes      | `DECKRD_LOCAL_TEMP`, absolute                        |
| `operation` | all                   | yes      | `resolve`, `assign`, or `add-gaps`                   |
| `input`     | `resolve`             | yes      | A Task ID, a range, or the all-under-parent form     |
| `tasks`     | `assign`              | yes      | The hierarchy of `- Target:` and `- Scenario:` lines |
| `gaps`      | `add-gaps`            | yes      | The `GAPS:` lines reported by checklist-builder      |
| `tasks_md`  | `resolve`, `add-gaps` | yes      | Path to `tasks.md`                                   |

## Operation: resolve

Read-only: never change `tasks_md`.

1. Read `module: <ns>/<module>` from the frontmatter of `tasks_md`.
2. Expand `input`. IDs are accepted as `T01` or `T-01` and returned canonical (`T-01`).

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

Set each status from the returned task's Case lines `- [ ] **T-XX-YY-ZZ**: ...`. The first matching row applies.

| Condition                                                                   | Status                                   |
| --------------------------------------------------------------------------- | ---------------------------------------- |
| There is at least one Case line, and every Case line is `- [x]`             | `done`                                   |
| A Case lists more than one input ("A or B", "any of A / B", several inputs) | `needs-split (<Case ID> has <N> inputs)` |
| Otherwise                                                                   | `pending`                                |

Only report `needs-split`. Do not split the Case: `tasks.md` is split only by `/deckrd tasks --force`.

## Operation: assign

Do not read or write `tasks.md`: `N-` IDs are never written there.

`tasks` is a hierarchy of Targets, each with its Scenarios:

```text
- Target: <name>
  - Scenario: <title>
    - Handoff:

      > <instruction>

    - Depends-on: <value>
```

Return `Handoff` and `Depends-on` under a Scenario unchanged.
Every line indented deeper than a `- Handoff:` line is Handoff body text.
Blank lines are included, whatever the lines contain.
A line there such as `- Scenario: x` is not a Scenario: it gets no ID.

1. Check the hierarchy, then count the `- Target:` lines. Return [invalid input](#invalid-input) without running the script if any of these holds:
   - There is no `- Target:` line.
   - A `- Scenario:` line precedes the first one.
   - A Target has no `- Scenario:` line.
   - A `- Handoff:` or `- Depends-on:` line is directly under a Target.
2. Reserve that many IDs in one call. The script is relative to `skill_dir` and prints one ID per line:

   ```bash
   bash "<skill_dir>/scripts/reserve-n-id.sh" "<local_dir>" <count>
   ```

3. Give the IDs to the Targets in output order, as `- N-NNN: <name>`.
   Use each ID exactly as printed.
   Numbers over 999 take more digits (`N-1000`), so never cut them to 3 digits.
4. Under each Target, number its Scenarios `- N-NNN-01: <title>`, `- N-NNN-02: <title>`, in order. Each Target starts again at `01`.
   After `99` comes `100` (`N-007-100`): never cut the number to 2 digits.
5. Return the same hierarchy with the IDs, keeping the `Handoff` and `Depends-on` lines as they were:

   ```text
   - N-NNN: <name>
     - N-NNN-01: <title>
     - N-NNN-02: <title>
   ```

Never number IDs yourself (such as "largest existing number + 1"). Only the script reserves Target IDs.

Any exit code other than 0 means that the script failed.
It also fails if it does not print `<count>` lines that are each an ID.
An ID is `N-` and 3 or more digits.
Then return [failed](#failed) with its error or output.
Do not make up IDs, and do not release the IDs already reserved.

## Operation: add-gaps

Each line of `gaps` has this form. The origin ID is a Target or Scenario ID:

```text
GAPS: <Target or Scenario ID> [<category>] <Input> -> <Expected>
```

- Split the text after `[<category>]` at its first `->`.
  Input is before it. Expected is after it, later `->` included.
- Remove the leading and trailing whitespace of both. Compare and write these trimmed values. Inner whitespace is significant.
- A line whose Input or Expected is then empty does not have this form.

If `tasks_md` is missing or unreadable, return [invalid input](#invalid-input) and create no file.

Check every line before writing anything.
If any line does not have this form (`GAPS: T-01 no-arrow`), return [invalid input](#invalid-input).
`tasks_md` stays unchanged, valid lines included.
Do the same when a `T-` origin ID is not in `tasks_md` (`GAPS: T-09-01 [Error] x -> y`).

Lines with a `T-` origin ID are added to `tasks_md` as new tasks.
Lines with an `N-` origin are skipped, because `N-` IDs are never written to `tasks.md`.
So one `T-` line and one `N-` line add one Case.

A line is also skipped when a Case of `tasks_md` already matches it in all four:

- Origin ID and category (`Origin:`)
- Input (the text after `When`)
- Expected (the text after `Then`)

So a re-run with the same `gaps` adds nothing and returns `STATUS: reused`.
Lines of one `gaps` that match each other in the same four add one Case only, at the first of them.
When some lines match and others are new, add only the new ones, as the next Target. Never append to an earlier gap Target.

1. Take the next Target number: the largest `## T-XX:` of `tasks_md` + 1. Use unused IDs only.
2. Add one Target `T-XX` with one Scenario `T-XX-01`.
3. Add one Case per line that is not skipped, `T-XX-01-01`, `T-XX-01-02`, in the order of the lines.

Example: two lines come from `T-01-02`, and `T-04` is the largest Target.
They add:

- `T-05`
- `T-05-01`
- `T-05-01-01`
- `T-05-01-02`

IDs have 2 digits.
Change nothing and return [failed](#failed) when the largest Target is `T-99`.
Do the same when one run has more than 99 Cases to add.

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

- When the origin's Cases have different `Target:` values, use the first one in file order.
  When they have none, or there are no Cases, use the origin Target's heading.
  Take the name from its `## T-XX: <name>`.
- There is one category heading, taken from the first line. Each Case records its own origin ID and category in `Origin:`.
- Category headings are `[Normal] Normal Cases`, `[Error] Error Cases`, and `[Edge] Edge Cases`. For any other category, use `[<category>] Cases`.
- Legacy tags: `[正常]` = `[Normal]`, `[異常]` = `[Error]`, `[エッジケース]` = `[Edge]`. Accept them as equivalent. When updating a file that uses them, keep them.

### Task Summary row

Add one row to the Task Summary table. Follow the header of that table: one cell per column, in its order.

| Column        | Cell                                    |
| ------------- | --------------------------------------- |
| `Test Target` | `T-05: Gaps found by checklist-builder` |
| `Scenarios`   | `1`                                     |
| `Cases`       | `<number of Cases>`                     |
| `Status`      | `pending`                               |
| Any other     | `-`                                     |

When `tasks_md` has no Task Summary table, add the block only. Do not create the table.

### Write check

Never edit or renumber an existing entry.
`tasks_md` may have uncommitted edits, tracked by git or not.
So compare with a copy, not with git history.

1. Before writing, copy `tasks_md` to a new file under `temp_dir`. If the copy fails, do not write, and return [failed](#failed).
2. Write the new block, and the Task Summary row when there is a table. If a write fails, restore `tasks_md` from the copy and return [failed](#failed).
3. Compare the two files. Use this command unchanged.
   Its options keep the user's git settings from changing the output.

   ```bash
   git -c core.safecrlf=false diff --no-index --no-ext-diff --no-textconv --no-color "<copy>" "<tasks_md>"
   ```

   - The diff MUST have added lines only.
   - The exit code alone proves nothing.
     `git diff --no-index` exits 1 when the files differ, but also on some errors.
   - The step passes only when the output is a diff (it starts with `diff --git`).
     No `error:` or `fatal:` message may be printed.
   - One removal is allowed when the copy has no newline at its end.
     The diff removes its last line and marks it `\ No newline at end of file`.
     Then it adds the line again.
     If the text of the two lines is identical, it is not a removed line.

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
This includes `gaps` whose lines all have an `N-` origin (`GAPS: N-001-01 [Error] x -> y`).

## Invalid input

For every operation: in the cases below, change no file, reserve no ID, and return only:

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

When valid input cannot be completed, return only:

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
