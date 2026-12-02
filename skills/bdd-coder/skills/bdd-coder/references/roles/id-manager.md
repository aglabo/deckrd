---
title: "Role: id-manager"
description: "Procedure for managing task IDs and tasks.md with a fixed input and output contract. Canonical steps for the id-manager agent"
version: 1.0.0
---

## Role: id-manager

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for managing task IDs and `tasks.md`.

- Where agents are available, the `id-manager` agent (`agents/id-manager.md` at the plugin root) loads this Role and runs it in a sub-context.
- Where agents are not available, the main session follows this Role step by step itself.

Paths are resolved as follows:

- Bundled resources (`assets/`, `references/`) are relative to `skill_dir`, the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it: project files, `docs/...`, and paths given by the caller. The skill may be installed outside the project, so never resolve these against the skill directory.
- Local data is under `local_dir`, an absolute path passed by the caller. Write `<local_dir>/...`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir`, an absolute path passed by the caller. Write `<temp_dir>/...`, and never build this path from `local_dir`.

## Responsibility

Manage the **task IDs and `tasks.md`**.
The ID forms and the numbering rules are in [checklist-paths.md](../checklist-paths.md#task-ids).

The input and output contract of each operation is fixed, so that a script can replace this Role later.

## Inputs

| Parameter     | Description                                                                        |
| ------------- | ---------------------------------------------------------------------------------- |
| `skill_dir`   | Absolute path of the skill directory (where `SKILL.md` is)                         |
| `local_dir`   | Absolute path of the deckrd local data (`DECKRD_LOCAL_DATA`)                       |
| `temp_dir`    | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`)                     |
| `operation`   | The operation to run: `resolve`, `assign`, or `add-gaps`                           |
| `instruction` | `resolve`: a Task ID input. `assign`: a Target hierarchy. `add-gaps`: `GAPS` lines |
| `tasks_md`    | Path to `tasks.md` (`resolve`, `add-gaps`)                                         |

## Procedure

Run the section below that matches `operation`.
Handle any other `operation`, such as `renumber`, as invalid input by [Failure Handling](#failure-handling), and run none of the sections.

### resolve

`resolve` expands the Task ID input in `instruction` into the tasks of `tasks_md`. It changes no file.

#### Input forms

| `instruction`              | Tasks returned                           |
| -------------------------- | ---------------------------------------- |
| Target ID `T01`            | Every Scenario of the Target             |
| Scenario ID `T-01-02`      | That Scenario only                       |
| Case ID `T-01-02-03`       | That Case only                           |
| Range `T01-01..03`         | Every Scenario from the start to the end |
| All under a Target `T01-*` | Every Scenario of the Target             |

A range includes both ends: `T01-01..03` gives `T-01-01` to `T-01-03`, and `T01-02..02` gives only `T-01-02`.

Every form accepts both `T01` and `T-01` at its start, and both give the same output.
Normalize each ID to the hyphen form (`T01-02` becomes `T-01-02`), as in [checklist-paths.md](../checklist-paths.md#task-ids).

#### Output

```text
MODULE: <ns>/<module>
TASK: <ID> | <status> | <title>
```

- `<ns>/<module>` is the `module:` value in the frontmatter of `tasks_md`.
- Write one `MODULE:` line, then one `TASK:` line per task, in file order and with the normalized ID.
- `<title>` is the text after the ID in the task's Scenario heading, or in its Case line for a Case ID.

#### Status

The Case lines of a task are the `- [ ] **T-XX-YY-ZZ**:` or `- [x] **T-XX-YY-ZZ**:` lines of its Scenario in `tasks_md`.
A Case ID task has only its own line.
An upper-case `[X]` counts as `[x]`, here and wherever bdd-coder reads a Case line of `tasks_md`.

Judge the status from the current `tasks_md` on every run: a `needs-split` task becomes `pending` once its Case is split.
Apply the rows in order, and take the first one that matches.

| Condition                                                        | `<status>`                               |
| ---------------------------------------------------------------- | ---------------------------------------- |
| Every Case line is `- [x]`                                       | `done`                                   |
| A Case lists more than one input ("A or B", "any of A / B" etc.) | `needs-split (<Case ID> has <N> inputs)` |
| Otherwise (a Case line is `- [ ]`, every Case has one input)     | `pending`                                |

- Multi-input check: a Case lists more than one input when it names several inputs, such as "A or B" or "any of A / B". When several Cases match, name the first one in file order.
- Do not split the Case yourself: the user splits it, by editing `tasks.md` or with `/deckrd tasks`.

#### Invalid input

Handle each of these as invalid input by [Failure Handling](#failure-handling) instead of the output above.
Reject the whole input: return no `MODULE:` or `TASK:` line, even for the tasks that have no problem.

- `instruction` matches none of the [Input forms](#input-forms), such as `foo`.
- `tasks_md` is missing or unreadable.
- The frontmatter of `tasks_md` has no `module:` ([Input without a scope](../checklist-paths.md#input-without-a-scope)).
- A range in reverse order, such as `T01-03..01`.
- An ID that the input names does not exist in `tasks_md`, such as `T09` without a `## T-09:` section.
  A range names every number from its start to its end: `T01-01..03` without `T-01-02` is invalid.
  `DETAIL` names the missing ID.
- The input includes a `## T-XX:` section that has no `#### T-XX-YY:` Scenario heading, such as `T-05` when `## T-05:` has no Scenario heading.
- The input includes a Scenario that has no Case line, whether a Scenario ID names it or a Target ID, range, or `T01-*` form covers it.

### assign

`assign` gives `N-` IDs to the Target and Scenario hierarchy in `instruction`.
Before it returns them, it creates one task for each Target and [reserves](#reservation) its `N-XX`,
so that another session never gets the same number.
It changes only the files under `<temp_dir>/id-manager/reserved/`: `N-` IDs are not written in `tasks.md`.

#### Input

```text
- Target: <name>
  - Scenario: <title>
    - Handoff: <handoff>
    - Depends-on: <dependencies>
```

The `Handoff` and `Depends-on` lines under a Scenario are optional.
The parent of a `Scenario:` line is the `Target:` line that it is indented under.
The parent of a `Handoff` or `Depends-on` line is the `Scenario:` line that it is indented under.
`<handoff>` may be multi-line text, such as a quoted block. `<dependencies>` is one line.
Only a `Handoff` line has continuation lines: the lines after it that are indented deeper than it, including any blank lines between them.
A continuation line is valid whatever its text: for example, one that reads `- Depends-on: x` is part of the `Handoff`, not a `Depends-on` line.

#### Numbering

1. Search for the issued `N-` IDs of all scopes with this command. An ID is issued only in these three places:

   | Place                                         | Counted text                                  |
   | --------------------------------------------- | --------------------------------------------- |
   | A file under `<temp_dir>/checklist`           | The file name `N-XX-YY[-ZZ].checklist.md`     |
   | A `*.tasklist.md` under `<temp_dir>/tasklist` | The item field line `- Task ID: N-XX-YY[-ZZ]` |
   | `<temp_dir>/id-manager/reserved`              | The directory name `N-XX`                     |

   - The `- Task ID:` line may have leading whitespace, and the ID may be enclosed in backticks. Nothing but whitespace follows the ID.
   - Count no other text, such as a sentence in a body that mentions an ID, or a string like `ISO-N-2024`.
     Never count a line in a quoted block, that is, a line that starts with `>` after any whitespace.
   - The highest `N-XX` is the one whose `XX` is highest as a number, not as text: `N-10` is higher than `N-9`.
   - Search only the directories that exist. A missing directory is not a failure.

   ```bash
   names=''
   rc_names=0
   if [[ -d "<temp_dir>/checklist" ]]; then
     names=$(find -H "<temp_dir>/checklist" -type f -name 'N-*.checklist.md')
     rc_names=$?
   fi
   lines=''
   rc_lines=1
   if [[ -d "<temp_dir>/tasklist" ]]; then
     lines=$(grep -rhE --include='*.tasklist.md' '^[[:space:]]*- Task ID: `?N-[0-9]+-[0-9]+(-[0-9]+)?`?[[:space:]]*$' "<temp_dir>/tasklist")
     rc_lines=$?
   fi
   dirs=''
   rc_dirs=0
   if [[ -d "<temp_dir>/id-manager/reserved" ]]; then
     dirs=$(find -H "<temp_dir>/id-manager/reserved" -mindepth 1 -maxdepth 1 -type d -name 'N-*')
     rc_dirs=$?
   fi
   highest=$({
     sed -nE 's#^.*/(N-[0-9]+)$#\1#p' <<< "$dirs"
     sed -nE 's#^.*/(N-[0-9]+)-[0-9]+(-[0-9]+)?\.checklist\.md$#\1#p' <<< "$names"
     sed -nE 's#^[^N]*(N-[0-9]+).*$#\1#p' <<< "$lines"
   } | sort -t- -k2,2n | tail -n 1)
   echo "rc_names=$rc_names rc_lines=$rc_lines rc_dirs=$rc_dirs highest=$highest"
   ```

2. Judge the search by `rc_names` and `rc_dirs`, the exit statuses of the two `find` commands,
   and `rc_lines`, the exit status of `grep`.
   When a command does not run, its status stays at the initial value.

   | Exit statuses                                                      | Meaning           | Action                                                                                        |
   | ------------------------------------------------------------------ | ----------------- | --------------------------------------------------------------------------------------------- |
   | `rc_names` and `rc_dirs` are `0`, `rc_lines` is `0` or `1`         | The search worked | Go to step 3. When `highest` is empty, start at `N-01`                                        |
   | `rc_names` or `rc_dirs` is not `0`, or `rc_lines` is `2` or higher | The search failed | Give no number, even when `highest` has a value. Follow [Failure Handling](#failure-handling) |

3. Check against the [Numbering Limit](#numbering-limit) before reserving any number:
   the `XX` of `highest` plus the number of Targets, and every `YY`.
4. [Reserve](#reservation) one `N-XX` for each Target ([Task IDs](../checklist-paths.md#task-ids)).
   The Targets get the reserved numbers in input order.
5. Number the Scenarios of each Target from `01`, in input order.
6. Write each Target and its Scenarios, in the [output](#output-1) form,
   to `<temp_dir>/id-manager/reserved/N-XX/task.md`.

#### Reservation

A reservation is the directory `<temp_dir>/id-manager/reserved/N-XX/`.
`mkdir` without `-p` creates it in one step and fails when it exists, so only one run can get a number.
In this command, set `highest` to the value of the search, and `count` to the number of Targets.

```bash
highest='<highest>'
count=<count>
root="<temp_dir>/id-manager/reserved"
number=${highest#N-}
number=$((10#${number:-0}))
claimed=()
rc_reserve=0
mkdir -p "$root" || rc_reserve=2
while ((rc_reserve == 0 && ${#claimed[@]} < count)); do
  number=$((number + 1))
  if ((number > 99)); then
    rc_reserve=3
    break
  fi
  printf -v id 'N-%02d' "$number"
  if mkdir "$root/$id" 2>/dev/null; then
    claimed+=("$id")
  elif [[ ! -d "$root/$id" ]]; then
    rc_reserve=2
  fi
done
if ((rc_reserve != 0)); then
  for id in "${claimed[@]}"; do rmdir "$root/$id"; done
  claimed=()
fi
echo "rc_reserve=$rc_reserve reserved=${claimed[*]}"
```

| `rc_reserve` | Meaning                          | Action                                                         |
| ------------ | -------------------------------- | -------------------------------------------------------------- |
| `0`          | Every Target has its number      | Continue with the IDs in `reserved`                            |
| `2`          | A directory could not be created | Give no number. Follow [Failure Handling](#failure-handling)   |
| `3`          | A number would be over `99`      | Give no number. Follow the [Numbering Limit](#numbering-limit) |

- A number that another run reserved first is skipped, so the numbers of one run can have gaps between them.
- Keep the reservation of a successful run. Never delete or reuse it, even when no task list is made for it.
- When writing a `task.md` fails, delete the directories that this run reserved,
  and follow [Failure Handling](#failure-handling).

#### Output

Return the hierarchy in the same order and nesting, with each `Target:` and `Scenario:` label replaced by the ID:

```text
- N-XX: <name>
  - N-XX-YY: <title>
    - Handoff: <handoff>
    - Depends-on: <dependencies>
```

Return each `Handoff` line with its continuation lines, and each `Depends-on` line, unchanged, with their indentation and blank lines.

#### Invalid input

Handle each of these as invalid input by [Failure Handling](#failure-handling) instead of the output above.

- An empty `instruction`, or one with only blank lines.
- A non-blank line that is not a `- Target:`, `- Scenario:`, `- Handoff:`, or `- Depends-on:` line, nor a continuation line, such as `foo`.
- A `Scenario:` line that has no parent `Target:` line, such as an input without any `Target:` line.
- A `Handoff` or `Depends-on` line that has no parent `Scenario:` line.
- A `Depends-on` line followed by a line that is indented deeper than it, even after blank lines. Blank lines followed by a line that is not indented deeper are valid.
- A `Target:` line that has no `Scenario:` line under it.

### add-gaps

`add-gaps` adds the gaps in `instruction` to `tasks_md` as new tasks.

#### Gap lines

`instruction` has one gap per line:

```text
GAPS: <source ID> [<category>] <Input> -> <Expected>
```

`<source ID>` is the Target ID or Scenario ID where the gap was found: a `T-` ID or an `N-` ID.
Normalize it to the hyphen form, as in [checklist-paths.md](../checklist-paths.md#task-ids).

#### Lines to add

Skip these lines of `instruction`:

- A line with an `N-` source ID: `N-` tasks are not written in `tasks.md`.
- A line for which `tasks_md` has a Case that matches all four of source ID, category, Input, and Expected.
  The source ID and category are in the `Source:` line of the Case, and `<Input> -> <Expected>` is the text of its Case line after the ID.
  A Case added for an earlier line of the same `instruction` counts too.

A line that differs in any one of the four, such as only in Expected, is not a duplicate.
The sections below call the remaining lines the added lines.

#### Numbering

1. Add one new Target, numbered the highest `T-XX` in `tasks_md` + 1.
2. Add one Scenario, `T-XX-01`, under it.
3. Add one Case per added line, numbered `T-XX-01-ZZ` from `01`, in input order.

Check the new `XX` and every `ZZ` against the [Numbering Limit](#numbering-limit) before copying or writing `tasks_md`.

When a later run has both skipped and new lines, only the new lines go into this new Target.
Never extend a Target that an earlier run added.

#### Writing tasks.md

Write the new Target in the existing format of `tasks_md`, as a new section directly after the content of the last `## T-XX:` section.
That section ends just before the first of these after its heading, or at the end of the file:

- a `---` line
- another `##` heading, such as `## Coverage Check`
- a line that starts with `<!--`

Keep that line and everything after it unchanged, below the new section.
The `---` that starts the block below is an added line, even when a `---` line follows.
Separate the new section from the lines around it with one blank line:

```text
---

## T-XX: <Target name>

### [<category>] <label> Cases

#### T-XX-01: <Scenario title>

- [ ] **T-XX-01-ZZ**: <Input> -> <Expected>
  - Target: `<function>`
  - Scenario: Given <Input>, When <action>
  - Expected: Then <Expected>
  - Source: <source ID> [<category>]
```

- The one category heading is that of the first added line, even when later lines have other categories.
  `<label>` is `Normal` for `[正常]`, `Error` for `[異常]`, and `Edge` for `[エッジケース]`.
  For any other category, the heading is `### [<category>] Cases`.
- The `Source:` line of each Case records the source ID and the category of its own line.
- `<Target name>` and `<Scenario title>` are both `Gaps of <source IDs>`: the distinct source IDs of the added lines, in input order.
- `<function>` and `<action>` come from the `Target:` value and the `When` clause of the first Case, in file order, under the source ID of that line.

Add one row after the last row of the Task Summary table: `| T-XX: <Target name> | 1 | <number of Cases> | pending |`.
When `tasks_md` has no Task Summary table, add only the new section: do not create the table.

Only insert lines. Never renumber or edit an existing entry.

#### Post-write check

Check every write to `tasks_md`, whether or not git tracks the file.

1. Before writing, copy `tasks_md` to a new file under `<temp_dir>/id-manager/`.
2. Write `tasks_md` as in [Writing tasks.md](#writing-tasksmd).
3. Check that no ID appears twice among the `## T-XX:` headings, the `#### T-XX-YY:` headings, and the Case lines of `tasks_md`.
4. Run `git diff --no-index -- <copy> <tasks_md>`, and check that the diff adds lines and removes none.
   Exit status `1` only means that the two files differ.
   A last line that only gains its missing final newline (`\ No newline at end of file`) counts as neither removed nor added.
   Compare with the copy, never with `HEAD`, so uncommitted edits made before the write stay out of the diff and do not fail the check.
5. Check that the added lines of the diff, apart from blank lines, are only one `---` line, the new Target's section, and one Task Summary row.
   Without a Task Summary table, expect no row, and skip the row check in step 6.
   Compare which lines were added, not their order or place:
   for an insertion before an existing `---`, the diff can show that line as context and the new `---` after the new section.
6. Check where the lines were added, by reading `tasks_md` and the copy, not the diff:
   - The new section is not inside an HTML comment: every line above its heading that starts with `<!--` has its `-->` above that heading too.
   - The new section is not inside an existing entry. Take the last non-blank line of the former last Target section in the copy.
     In `tasks_md`, only blank lines and one `---` are between that line and the new heading,
     and the first non-blank line after the new section is the one that followed that line in the copy, if any.
   - The new Task Summary row is directly below the former last row of the table.
7. Check that no `#### T-` heading or Case line of a Target that the copy has is below the new `## T-XX:` heading, down to the end of `tasks_md`.
8. Check that every ID of `ADDED` ([Output](#output-2)) is in the added lines of the diff:
   the Target in its `## T-XX:` heading, the Scenario in its `#### T-XX-YY:` heading, and each Case in its Case line.
9. Check that every added Case has a `Source:` line under it, among the indented lines directly below its Case line.
   The duplicate check of the next run ([Lines to add](#lines-to-add)) depends on that line.

Return `STATUS: updated` only when every check passes.
When any check fails, as with a duplicate ID or a removed or changed line, handle it by [Failure Handling](#failure-handling) instead of the output below.

#### Output

```text
ADDED: <added IDs>
STATUS: updated
```

`<added IDs>` is a comma-separated list: the Target, the Scenario, then the Cases.
For example, two lines with the highest Target `T-04` give `T-05, T-05-01, T-05-01-01, T-05-01-02`.

When there is no added line, change no file and return only the following.
This happens when every source ID is an `N-` ID, or when the same `GAPS` lines are run again.

```text
STATUS: reused
```

#### Invalid input

Check every line of `instruction`, including the `N-` lines, before writing anything.
Handle each of these as invalid input by [Failure Handling](#failure-handling) instead of the output above.

- A line that does not have the form in [Gap lines](#gap-lines), such as a line without `-> <Expected>`.
  All four parts must be non-empty, and `<source ID>` must be a Target ID or a Scenario ID.
- A `T-` source ID that does not exist in `tasks_md`, such as `T-09` without a `## T-09:` section.
  A Scenario ID exists when `tasks_md` has its `#### T-XX-YY:` heading.
- A `T-` source ID that has no Case line under it in `tasks_md`.
- A `T-` source ID whose first Case has no `Target:` value or no `When` clause to take [`<function>` and `<action>`](#writing-tasksmd) from.
- `tasks_md` is missing or unreadable.

## Numbering Limit

Every `XX`, `YY`, and `ZZ` of a `T-` or `N-` ID is at most `99`, and `99` itself is valid. For example, with the highest `N-98`, one Target gets `N-99`.

When any number that an operation would give is over `99`, as with a second Target after `N-98` or 100 Scenarios under one Target,
the whole operation fails by [Failure Handling](#failure-handling): return no ID, even for the numbers within the limit.

When the `N-` numbers run out, say in `DETAIL` that only the user can reset them: with no `N-` work in progress,
the user removes the `N-` checklists, the task lists that hold `N-` IDs, and `id-manager/reserved/`
under `<temp_dir>` (all three are counted). An agent never removes them.

## Failure Handling

| Condition                                                                                | Action                                                                                     |
| ---------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| Invalid input, in any operation                                                          | Change no file. Return `STATUS: invalid-input` and `DETAIL: <reason>`                      |
| A failure before writing: the `N-` ID search, or the [Numbering Limit](#numbering-limit) | Change no file, so restore nothing. Return `STATUS: failed` and `DETAIL: <reason>`         |
| A failure of `assign` while [reserving](#reservation) or writing `task.md`               | Delete this run's reservations. Return `STATUS: failed` and `DETAIL: <reason>`             |
| The post-write check of `tasks.md` fails                                                 | Restore `tasks.md` from the pre-write copy. Return `STATUS: failed` and `DETAIL: <reason>` |

## Constraints

- Never ask the user a question, even when something in the input is unclear.
- Never launch another agent, even when the work seems to need one.
- Do not commit. Git operations belong to the user.

## Script Migration Conditions

Replace this Role with a script when any one of these conditions is met:

1. A duplicate number, or a gap that no [reservation](#reservation) explains, occurred even once.
2. An unrelated line of `tasks.md` changed.
3. The startup time or the token cost became a burden.
4. The input and output contract became stable.
