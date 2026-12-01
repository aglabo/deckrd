---
title: "checklist-builder: Build"
description: "Checklist draft, MECE rules, Progress section, and file writing of the checklist-builder Role"
---

## Build

<!-- textlint-disable
  ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->
<!-- cspell:words MECE -->

## Check the Existing Checklist

A checklist is not reused. The only checklist used again is one whose implementation was interrupted.

When a file already exists at `checklist_path`, check it before building.
The table in [One task, one checklist](../../checklist-paths.md#one-task-one-checklist) decides its handling.
For an interrupted one, also check whether it is [stale](../../checklist-paths.md#stale-checklist).

| Handling               | Action                                                                                                                                     |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| Interrupted, not stale | Leave the file unchanged, stop, and report `INTERRUPTED` (see [Output Summary](io.md#output-summary)). The caller continues with that file |
| Interrupted, stale     | [Rebuild](#rebuild-a-stale-checklist) it: continue with the next steps, and replace the file                                               |
| Finished               | [Replace](#replace-a-finished-checklist) it: continue with the next steps                                                                  |
| Not started            | Build a new checklist and replace the file                                                                                                 |

## Replace a Finished Checklist

Build a new checklist and replace the file. The task changed after it was done, so every Case is implemented again.
Do not compare hashes.

- Write every Case as unchecked, even when its line in `tasks_md` is `- [x]`.
  [Checked Cases](#checked-cases) do not apply.
- Code for the old Cases already exists. So for each Case that the old file holds, end its Progress rows with
  `state: todo changed`. Rows of other Cases end in `state: todo`.
- For a `T-` task, add the `REPLACED` line to the [Output Summary](io.md#output-summary).
  Do not edit `tasks_md`: the caller [unchecks its lines](../../phases/tasklist-checklist.md#reopened-tasks).

## Rebuild a Stale Checklist

Read the old checklist before you replace it. Build the draft, run the reviews, and fill Progress as for a new
checklist. The hierarchy, headings, check items, and Task ID Mapping then come from the current `tasks_md`.
Then take over the progress of the old file by the first row that matches each Case:

| Case in the current `tasks_md`                       | Progress in the new checklist                                          |
| ---------------------------------------------------- | ---------------------------------------------------------------------- |
| `[x]` in `tasks_md`, and not changed or added        | [Checked Cases](#checked-cases)                                        |
| [Same](../../checklist-paths.md#stale-checklist)     | Keep its check items, Progress rows, and Case Log row                  |
| Changed                                              | Items unchecked, rows ending in `state: todo changed`, no Case Log row |
| Added                                                | Items unchecked, rows `state: todo`, no Case Log row                   |
| Any Case, when the old file has no `## Source` table | Items unchecked, rows ending in `state: todo changed`, no Case Log row |

- A removed Case has no part in the new checklist.
- Keep a `-TF` check only when every Case of its Scenario is same, and a `-CF` check only when every Case is same
  and none is added or removed.
- Carry over the `### Changed Files` section with every line. When the old file has no such section
  and has a `done` row or a checked item, write no section: its absence tells Phase 4 that the list is incomplete.
- Set `write_back: pending`.

## Checked Cases

In a rebuild, a changed or added Case follows its own row of the table above, even when it is checked.
This section does not apply when you [replace a finished checklist](#replace-a-finished-checklist).

A Case of a `T-` task whose line in `tasks_md` is `- [x]` or `- [X]` is already complete. Write it as complete:

- Check its `-R`, `-G`, and `-F` items.
- Write each of its Progress rows as `- [x] ... state: done`.
- Add its Case Log row: RED `FAIL (earlier run)`, GREEN `PASS`, REFACTOR `PASS`.

In a rebuild, keep the Case Log row of the old file when it has one.

## Build the Draft

Use the template at:
`assets/templates/implementation-checklist.tpl.md`

Fill in all `{{...}}` placeholders based on the analyzed task:

The fixed text of the template is in English; keep it as it is.
Write the values that you fill in (Scenario behaviors, Scenario names, and Case descriptions)
in the document language (`lang` in `<local_dir>/session.json`).
If `lang` is absent or `system`, use the language of the user and the task source.

| Placeholder             | How to fill                                        |
| ----------------------- | -------------------------------------------------- |
| `{{TEST_TARGET_NAME}}`  | Exact function/method/class name to implement      |
| `{{FUNCTION_NAME}}`     | Same as TEST_TARGET_NAME (or the primary function) |
| `{{SCENARIO_BEHAVIOR}}` | Concrete behavior description for the scenario     |
| `{{CASE_DESCRIPTION}}`  | One-line description of the specific test case     |
| `{{INPUT_EXAMPLE}}`     | Concrete input value (literal, not abstract)       |
| `{{EXPECTED_EXAMPLE}}`  | Concrete expected output value                     |
| `YYYY-MM-DD HH:MM:SS`   | Current timestamp                                  |

Fill the `## Source` table of a `T-` task with one row per Case of the checklist.
Each `{{CASE_*HASH}}` value is the output of [`case-hashes.sh`](../../checklist-paths.md#stale-checklist),
never a value that you compute or copy by hand. For an `N-` task, delete the whole `## Source` section.

Fill the identification keys in the frontmatter, `task_id` and `tasks_md`, which record the task of the file.
Take their values from [Identification Keys](task-id.md#identification-keys).

Replace every sample ID of the template (such as `T-01` and `T-01-01`) with an ID based on `task_id`.
This applies to the hierarchy diagram, headings, and check items.
It also applies to Task ID Mapping and Progress.
Delete the sample Scenarios and Cases that the task of `task_id` does not have.
The Target ID and the Scenario ID are the leading parts of `task_id`, also when it is a Case ID:
for both `T-03-02` and `T-03-02-04`, the Target is `T-03` and the Scenario is `T-03-02`.

Guidelines:

- Cover the task of `task_id` fully, within the Cases that [Case IDs](task-id.md#case-ids) allows.
- Each Case must have a concrete input/expected pair — no abstract placeholders in the output.
- Follow the ID hierarchy `<T or N>-<Target>-<Scenario>-<Case>`.
- Append `-TF` items after every Scenario group; append `-CF` after all Scenarios.
  `-TF` uses the same Scenario ID and `-CF` the same Target ID: in the example above, they are `T-03-02-TF` and `T-03-CF`.

## WBS 100% Rule and MECE Principle

The generated checklist must be MECE (mutually exclusive and collectively exhaustive: no gaps and no duplicates) at every level.

**The 100% rule at each level:**

| Level    | Meaning of the 100% rule                                                        |
| -------- | ------------------------------------------------------------------------------- |
| Target   | Assign every function and class to implement to a T-XX or N-XX. Leave none out. |
| Scenario | List all behaviors of each T-XX or N-XX as Scenarios. No duplicates.            |
| Case     | Assign all equivalence classes of each Scenario to Cases. No duplicates.        |

**Equivalence partitioning + boundary value analysis (how to make Cases MECE):**

Create Cases with this procedure only for an `N-XX-YY` item. [Case IDs](task-id.md#case-ids) fixes the Cases of the other items.

1. Split the input domain of the function into **equivalence classes**:
   - Valid classes: groups of inputs that work as expected (when there are several value ranges, split per class)
   - Invalid classes: wrong type / null / undefined / empty string / out of range, and so on (1 Case per class)
2. Boundary values: add the upper limit, the lower limit, and their ±1 of each class as Cases
3. Do not create 2 or more Cases from the same equivalence class (this guarantees ME)
4. Confirm that every equivalence class has 1 or more Cases (this guarantees CE)

**1 Case = 1 input (for both valid and invalid classes):**

- The Input/Expected table of 1 Case has only 1 row. For 2 inputs, split them into 2 Cases with 2 Task IDs.
- Make an input for which the behavior must not occur (a control case) a separate Case.
- For an assertion that compares a property of a whole set at once (for example, all IDs are unique), write the set as one Input row.
- The rule to split Cases applies only to an `N-XX-YY` item. `T-` and `N-XX-YY-ZZ` items follow [Multiple Inputs](task-id.md#multiple-inputs).

**5 category criteria (Case classification labels):**

| Label            | Covers                                                                           | Required        |
| ---------------- | -------------------------------------------------------------------------------- | --------------- |
| `[正常]`         | Happy path with valid input (equivalence classes × boundary values)              | Required        |
| `[異常]`         | Invalid input / error state / wrong type / null / empty / too large              | Required        |
| `[エッジケース]` | Boundary values (min/max/min±1/max±1), special characters                        | Required        |
| `[FN確認]`       | False-negative check (does the test turn RED when the implementation is broken?) | When applicable |
| `[状態遷移]`     | State-dependent behavior (initial→active→closed, authorized→unauthorized)        | When applicable |

For an `N-` item, do not check the required categories, and do not add Cases to satisfy a category. The orchestrator is responsible for splitting Scenarios.

## Fill Progress

Fill the `## Progress` section of the template after the cases are final.
Write rows for every Case, including the cases split off in the [MECE Review](review.md#mece-review): one row per assertion.
Each new row has this form:

```markdown
- [ ] [<Case ID>] testCaseN: <description> state: todo
```

- `<Case ID>` is `T-XX-YY-ZZ` or `N-XX-YY-ZZ`.
- A Case with several assertions has several rows with the same Case ID.
- `N` in `testCaseN` is a sequential number across the whole section; it does not restart for each Case.
- In a new checklist, `### Changed Files` has no entry, and `### Case Log` has no data rows.
  A row is added when a Case is completed.
- The exceptions are [checked Cases](#checked-cases), a [rebuild](#rebuild-a-stale-checklist),
  and the [replacement of a finished checklist](#replace-a-finished-checklist).

## Write the Checklist

1. Create the parent directory of `checklist_path` if it does not exist.
2. Write the filled checklist, as the [reviews](review.md) left it, to `checklist_path`.
3. Report the checklist path to the caller, in the [Output Summary](io.md#output-summary) format.
