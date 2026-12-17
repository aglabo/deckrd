---
title: "Implementation Tasks"
module: "bdd-coder/natural-language"
status: Active
created: "2026-12-17 22:45:20"
source: specifications-index.md
---

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

> Implementation tasks derived from specifications.
> Each task is one unit test case (`it()` block).
>
> Issue #417 (bdd-coder): T-25 to T-28, T-32, and the additional cases T-40 to T-49.
> Tasks marked "static check" read a document or prompt with ShellSpec.
> They do not prove that the agent follows the text.

## Task Summary

| Test Target                                                                      | Scenarios | Cases | Status  |
| -------------------------------------------------------------------------------- | --------- | ----- | ------- |
| T-25: `module-builder` agent and role (#417, Phase 1 Commit 3)                   | 8         | 13    | pending |
| T-26: module selection and switch question in the skill (#417, Phase 1 Commit 4) | 16        | 20    | pending |
| T-27: recording outcomes and stop after recording (#417, Phase 2 Commit 3)       | 11        | 20    | pending |
| T-28: duplicate check in `quality-gate.md` (#417, Phase 4 Commit 2)              | 5         | 7     | pending |
| T-32: bdd-coder README and workflow (Issue #417, Phase 4 commit 5)               | 4         | 25    | pending |
| T-40: Additional cases for T-13 (Issue #417, Phase 1 Commit 1)                   | 2         | 2     | pending |
| T-41: Additional cases for T-14 (Issue #417, Phase 1 Commit 2)                   | 4         | 4     | pending |
| T-43: Additional cases for T-16 (Issue #417, Phase 2 Commit 2)                   | 2         | 3     | pending |
| T-44: Additional cases for T-17 (Issue #417, Phase 3 Commit 1)                   | 7         | 7     | pending |
| T-45: Additional cases for T-20 (Issue #417, Phase 3 Commit 4)                   | 3         | 4     | pending |
| T-46: Additional cases for T-21 (Issue #417, Phase 3 Commit 5)                   | 8         | 9     | pending |
| T-47: Additional cases for T-22 (Issue #417, Phase 4 Commit 1)                   | 3         | 3     | pending |
| T-48: Additional cases for T-23 (Issue #417, Phase 4 Commit 3)                   | 8         | 9     | pending |
| T-49: Additional cases for T-24 (Issue #417, Phase 4 Commit 4)                   | 5         | 8     | pending |

---

## T-25: `module-builder` agent and role (#417, Phase 1 Commit 3)

> Files: `skills/bdd-coder/agents/module-builder.md` and `skills/bdd-coder/skills/bdd-coder/references/roles/module-builder.md`. All cases are static checks. T-14 tests the behavior of `setup-module.sh`.

### [Normal] Normal Cases

#### T-25-01: Given the agent file, When it is read

- [ ] **T-25-01-01**: Declare the agent name
  - Target: `module-builder` agent
  - Scenario: Given `agents/module-builder.md`, When its frontmatter is read
  - Expected: Then `name` is `module-builder`

- [ ] **T-25-01-02**: Point to the role file
  - Target: `module-builder` agent
  - Scenario: Given `agents/module-builder.md`, When its body is read
  - Expected: Then it names `references/roles/module-builder.md`, and that file exists

#### T-25-02: Given the role file, When its procedure is read

- [ ] **T-25-02-01**: Infer the name from the request
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the procedure is read
  - Expected: Then it says to infer the module name from the request

- [ ] **T-25-02-02**: Set up the module by script
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the procedure is read
  - Expected: Then it normalizes, creates, or reuses the module with `setup-module.sh`

- [ ] **T-25-02-03**: Return the module
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the output section is read
  - Expected: Then a successful result returns the module name

- [ ] **T-25-02-04**: Pass the name after `--` (static check)
  - Target: `module-builder` role
  - Scenario: Given the `setup-module.sh` command line in the role, When it is checked
  - Expected: Then the name follows `--`

### [Error] Error Cases

#### T-25-03: Given a request that yields no valid name, When the role is read

- [ ] **T-25-03-01**: Return an error to the skill
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the invalid-name handling is read
  - Expected: Then it returns an error status so that the skill can ask the user

#### T-25-04: Given a failing setup script, When the role is read

- [ ] **T-25-04-01**: Do not create the module by hand
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When the failure handling for `setup-module.sh` is read
  - Expected: Then it reports the failure and forbids creating or editing module files directly

### [Edge] Edge Cases

#### T-25-05: Given the role boundary on dialogue, When the agent file is read

- [ ] **T-25-05-01**: Hold no user dialogue
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When its constraints are read
  - Expected: Then it forbids asking the user

#### T-25-06: Given the role boundary on delegation, When the agent tools are read

- [ ] **T-25-06-01**: Grant no spawning tool
  - Target: `module-builder` agent
  - Scenario: Given the `tools` line of `agents/module-builder.md`, When it is checked
  - Expected: Then it lists neither `Agent` nor `Task`

- [ ] **T-25-06-02**: State that no other role is called
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When its constraints are read
  - Expected: Then it forbids calling other roles

#### T-25-07: Given consent-only switching, When the setup command in the role is read

- [ ] **T-25-07-01**: Do not activate the module
  - Target: `module-builder` role
  - Scenario: Given the `setup-module.sh` command line in the role, When it is checked
  - Expected: Then it has no `--activate`

#### T-25-08: Given the scope of the role, When its outputs are read

- [ ] **T-25-08-01**: Write no spec documents
  - Target: `module-builder` role
  - Scenario: Given `roles/module-builder.md`, When its constraints are read
  - Expected: Then it forbids creating requirements, specifications, or implementation documents

---

## T-26: module selection and switch question in the skill (#417, Phase 1 Commit 4)

> Each static check searches for the fixed strings that its Expected line names.
>
> Files: `SKILL.md` and `references/phases/tasklist-checklist.md` of the bdd-coder skill. All cases are static checks. "The flow" is the natural-language input section.

### [Normal] Normal Cases

#### T-26-01: Given the natural-language flow, When its step order is read

- [ ] **T-26-01-01**: Select the module before decomposition
  - Target: natural-language flow
  - Scenario: Given the flow, When the order of its steps is checked
  - Expected: Then `module-builder` is spawned before the `tasklist-builder` decompose step

- [ ] **T-26-01-02**: List the new role in the skill
  - Target: `SKILL.md`
  - Scenario: Given the "Spawning a Role" list, When it is read
  - Expected: Then it links `references/roles/module-builder.md`

#### T-26-02: Given an active module in the session record, When the selection step is read

- [ ] **T-26-02-01**: Compare without the namespace
  - Target: natural-language flow
  - Scenario: Given the selection step, When the comparison rule is read
  - Expected: Then it compares the module names without the namespace (fixed string: `without the namespace`)

- [ ] **T-26-02-02**: Use the active name as recorded
  - Target: natural-language flow
  - Scenario: Given the selection step, When the handling of the active module name is read
  - Expected: Then the active name is not normalized (fixed string: `not normalized`)

#### T-26-03: Given an inferred name equal to the active module, When the flow is read

- [ ] **T-26-03-01**: Target the active module
  - Target: natural-language flow
  - Scenario: Given the equal-name branch, When it is read
  - Expected: Then the active module is the target and no natural-language module is created (fixed string: `active module`)

- [ ] **T-26-03-02**: Ask no switch question
  - Target: natural-language flow
  - Scenario: Given the equal-name branch, When the step after recording is read
  - Expected: Then no switch question is asked (fixed string: `no switch question`)

#### T-26-04: Given a differing name, When the flow is read

- [ ] **T-26-04-01**: Target the natural-language module
  - Target: natural-language flow
  - Scenario: Given the differing-name branch, When it is read
  - Expected: Then the natural-language module is created or reused as the target (fixed string: `natural-language module`)

#### T-26-05: Given no active module, When the flow is read

- [ ] **T-26-05-01**: Target the natural-language module
  - Target: natural-language flow
  - Scenario: Given the no-active-module branch, When it is read
  - Expected: Then the natural-language module is the target (fixed string: `natural-language module`)

#### T-26-06: Given recording is complete for another module, When the last step is read

- [ ] **T-26-06-01**: Report the target and ask to switch
  - Target: natural-language flow
  - Scenario: Given the step after recording, When it is read
  - Expected: Then it reports the target module name and asks whether to switch (fixed string: `switch`)

#### T-26-07: Given the user consents, When the switch step is read

- [ ] **T-26-07-01**: Switch by script
  - Target: natural-language flow
  - Scenario: Given the consent branch, When its command is read
  - Expected: Then it runs `setup-module.sh` with `--activate`

#### T-26-16: Name passed after `--`

- [ ] **T-26-16-01**: Separate the name from the options (static check)
  - Target: natural-language flow
  - Scenario: Given the consent branch, When the name in its `--activate` command is read
  - Expected: Then the name follows `--`

### [Error] Error Cases

#### T-26-08: Given an invalid module name, When the flow is read

- [ ] **T-26-08-01**: Ask until the name is valid
  - Target: natural-language flow
  - Scenario: Given the invalid-name branch, When it is read
  - Expected: Then it asks the user for a name and checks each answer again while it is invalid (fixed string: `name`)

#### T-26-09: Given no name can be obtained, When the flow is read

- [ ] **T-26-09-01**: End with an error
  - Target: natural-language flow
  - Scenario: Given the no-name branch, When it is read
  - Expected: Then the run ends with an error (fixed string: `error`)

- [ ] **T-26-09-02**: Record nothing
  - Target: natural-language flow
  - Scenario: Given the no-name branch, When its side effects are read
  - Expected: Then no module is created, no ID is assigned, and nothing is written (fixed string: `nothing is written`)

### [Edge] Edge Cases

#### T-26-10: Given an absent run status, When the switch step is read

- [ ] **T-26-10-01**: Treat it as unfinished
  - Target: natural-language flow
  - Scenario: Given the warning condition, When the absent-status case is read
  - Expected: Then a warning is shown (fixed string: `warning`)

#### T-26-11: Given a run status other than `done`, When the switch step is read

- [ ] **T-26-11-01**: Warn before the answer
  - Target: natural-language flow
  - Scenario: Given the switch step, When the order of the warning and the question is checked
  - Expected: Then the warning comes before the user is asked to answer (fixed string: `warning`)

#### T-26-12: Given the user declines, When the switch step is read

- [ ] **T-26-12-01**: Keep the active module and the records
  - Target: natural-language flow
  - Scenario: Given the decline branch, When it is read
  - Expected: Then it does not switch, and the records stay in the target module (fixed string: `do not switch`)

#### T-26-13: Given the question cannot be asked, When the switch step is read

- [ ] **T-26-13-01**: Do not switch
  - Target: natural-language flow
  - Scenario: Given the cannot-ask branch, When it is read
  - Expected: Then it does not switch (fixed string: `do not switch`)

#### T-26-14: Given the steps before consent, When their commands are read

- [ ] **T-26-14-01**: Use `--activate` only on consent
  - Target: natural-language flow
  - Scenario: Given every `setup-module.sh` command line in the skill files, When those with `--activate` are located
  - Expected: Then each is inside the consent branch

#### T-26-15: No active module at the switch step

- [ ] **T-26-15-01**: Ask to switch without an active module (static check)
  - Target: natural-language flow
  - Scenario: Given the no-active-module branch, When the step after recording is read
  - Expected: Then it reports the target module name and asks whether to switch (fixed string: `switch`)

---

## T-27: recording outcomes and stop after recording (#417, Phase 2 Commit 3)

> The R-018 cases run `write-tasks.sh` (DR-60) with real files. To force a write failure portably, replace the move step with a stub that fails on a chosen file. The other cases are static checks.

### [Normal] Normal Cases

#### T-27-01: Given decomposition returns questions, When the flow is read

- [ ] **T-27-01-01**: Pass the questions to the user
  - Target: natural-language flow
  - Scenario: Given the questions branch, When it is read
  - Expected: Then the questions go to the user and decomposition runs again with the answers

- [ ] **T-27-01-02**: Assign nothing before the answers
  - Target: natural-language flow
  - Scenario: Given the questions branch, When its side effects are read
  - Expected: Then no ID is assigned and nothing is written before the answers

#### T-27-02: Given the records are written, When the flow ends

- [ ] **T-27-02-01**: Write no specification
  - Target: natural-language flow
  - Scenario: Given the step after recording, When it is read
  - Expected: Then it says to write no specification

- [ ] **T-27-02-02**: Make no checklist
  - Target: natural-language flow
  - Scenario: Given the step after recording, When it is read
  - Expected: Then it does not spawn `checklist-builder`

- [ ] **T-27-02-03**: Run no RGR cycle
  - Target: natural-language flow
  - Scenario: Given the step after recording, When it is read
  - Expected: Then Phases 2 to 5 are skipped

#### T-27-03: Given every write succeeds, When `write-tasks.sh` runs

- [ ] **T-27-03-01**: Report success with the written files
  - Target: `write-tasks.sh`
  - Scenario: Given content with one task and two lists, When the script runs and every write succeeds
  - Expected: Then it exits with status 0 and the output names all three files

### [Error] Error Cases

#### T-27-04: Given a list write fails after earlier writes, When `write-tasks.sh` runs

- [ ] **T-27-04-01**: Do not report success
  - Target: `write-tasks.sh`
  - Scenario: Given content with two lists and a move stub that fails on the second list, When the script runs
  - Expected: Then it exits with status 2

- [ ] **T-27-04-02**: Keep the written records
  - Target: `write-tasks.sh`
  - Scenario: Given the same failure on the second list, When the script ends
  - Expected: Then the task file and the first list remain with their full content

- [ ] **T-27-04-03**: List the written files
  - Target: `write-tasks.sh`
  - Scenario: Given the same failure on the second list, When the output is read
  - Expected: Then it names the task file and the first list as written

- [ ] **T-27-04-04**: List the unwritten items
  - Target: `write-tasks.sh`
  - Scenario: Given the same failure on the second list, When the output is read
  - Expected: Then it names the second list as not written

#### T-27-05: Given the task file write fails, When `write-tasks.sh` runs

- [ ] **T-27-05-01**: Stop before the lists
  - Target: `write-tasks.sh`
  - Scenario: Given content with two lists and a move stub that fails on the task file, When the script runs
  - Expected: Then no basic task list is written, with exit status 2

- [ ] **T-27-05-02**: Report every item as unwritten
  - Target: `write-tasks.sh`
  - Scenario: Given the same failure on the task file, When the output is read
  - Expected: Then it names the task file and both lists as not written

#### T-27-06: Given the script reports a write failure, When the flow is read

- [ ] **T-27-06-01**: Relay the report and stop
  - Target: natural-language flow
  - Scenario: Given the write-failure branch, When it is read
  - Expected: Then it reports the written files and unwritten items, stops, and does not report success

- [ ] **T-27-06-02**: Leave the repair to the user
  - Target: natural-language flow
  - Scenario: Given the write-failure branch, When its recovery instruction is read
  - Expected: Then it keeps the records and tells the user to repair them by hand

### [Edge] Edge Cases

#### T-27-07: Given decomposition yields no task, When the flow is read

- [ ] **T-27-07-01**: End normally with a report
  - Target: natural-language flow
  - Scenario: Given the no-task branch, When it is read
  - Expected: Then it says that nothing was recorded and ends without an error

- [ ] **T-27-07-02**: Call no ID assignment
  - Target: natural-language flow
  - Scenario: Given the no-task branch, When its next step is read
  - Expected: Then `id-manager` is not spawned and nothing is written

#### T-27-08: Given questions that cannot be asked, When the flow is read

- [ ] **T-27-08-01**: Output the questions and end normally
  - Target: natural-language flow
  - Scenario: Given the cannot-ask branch of the questions step, When it is read
  - Expected: Then it outputs the questions, records nothing, and ends without an error

#### T-27-09: Given the last list write fails, When `write-tasks.sh` runs

- [ ] **T-27-09-01**: Keep all earlier records
  - Target: `write-tasks.sh`
  - Scenario: Given content with three lists and a move stub that fails on the third, When the script runs
  - Expected: Then the task file and the first two lists remain

#### T-27-10: Given a partial record, When the index files are compared

- [ ] **T-27-10-01**: Leave the assigned numbers as gaps
  - Target: `write-tasks.sh`
  - Scenario: Given advanced indexes and a move stub that fails on a list, When the script fails
  - Expected: Then every index file is unchanged by the failure handling

#### T-27-11: Given an earlier record in the module, When a new write fails

- [ ] **T-27-11-01**: Leave earlier records untouched
  - Target: `write-tasks.sh`
  - Scenario: Given a module with records of an earlier request and a failing move stub, When the script runs
  - Expected: Then the earlier files are unchanged

---

## T-28: duplicate check in `quality-gate.md` (#417, Phase 4 Commit 2)

> File: `references/phases/quality-gate.md` of the bdd-coder skill. T-22 tests the behavior of `check-dup-ids.sh`. T-28-01-02 checks the file system. The other cases are static checks.

### [Normal] Normal Cases

#### T-28-01: Given the quality gate document, When its duplicate check command is read

- [ ] **T-28-01-01**: Run the duplicate check
  - Target: `quality-gate.md`
  - Scenario: Given `quality-gate.md`, When its command blocks are read
  - Expected: Then one runs `<skill_dir>/scripts/check-dup-ids.sh`

- [ ] **T-28-01-02**: Name an existing script
  - Target: `quality-gate.md`
  - Scenario: Given the script path in that command, When it is resolved against the skill directory
  - Expected: Then the file exists

#### T-28-02: Given the gate table, When it is read

- [ ] **T-28-02-01**: List the duplicate check as a gate
  - Target: `quality-gate.md`
  - Scenario: Given the gate table, When its rows are read
  - Expected: Then a row requires no duplicate file number

### [Error] Error Cases

#### T-28-03: Given the check reports a duplicate, When the failure text is read

- [ ] **T-28-03-01**: Fail the gate
  - Target: `quality-gate.md`
  - Scenario: Given the duplicate check section, When the result of a non-zero exit is read
  - Expected: Then the gate fails and Phase 5 does not start

- [ ] **T-28-03-02**: Renumber only on user instruction
  - Target: `quality-gate.md`
  - Scenario: Given the duplicate check section, When the repair instruction is read
  - Expected: Then it reports the files and renumbers only when the user instructs it

### [Edge] Edge Cases

#### T-28-04: Given a duplicate outside this run's files, When the gate rule is read

- [ ] **T-28-04-01**: Do not limit the check to the session scope
  - Target: `quality-gate.md`
  - Scenario: Given the duplicate check section, When its scope is read
  - Expected: Then a duplicate in any module fails the gate, unlike the test ID and abbreviation checks

#### T-28-05: Given a resumed run that skipped Phase 3, When the gate rule is read

- [ ] **T-28-05-01**: Still run the check
  - Target: `quality-gate.md`
  - Scenario: Given the session scope section for a resumed run, When the gates that still must pass are read
  - Expected: Then the duplicate check is among them

---

## T-32: bdd-coder README and workflow (Issue #417, Phase 4 commit 5)

> All cases are static checks. They search for the fixed strings that the Expected lines name.

Paths are under `skills/bdd-coder/skills/bdd-coder/`.

### [Normal] Normal Cases

#### T-32-01: The README describes the new behavior

- [ ] **T-32-01-01**: The natural-language flow is described
  - Target: `README.md`
  - Scenario: Given the README, When its natural-language section is read
  - Expected: Then it says that tasks are recorded under `tasks/` and the run stops (fixed string: `tasks/`)

- [ ] **T-32-01-02**: Module selection is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for module selection
  - Expected: Then it names both the active module and the natural-language module (fixed string: `active module` and `natural-language module`)

- [ ] **T-32-01-03**: The switch question is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for module switching
  - Expected: Then it says that the module changes only with the user's consent (fixed string: `consent`)

- [ ] **T-32-01-04**: ID resolution is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for the invocation form
  - Expected: Then it contains `/bdd-coder [<module>] <ID>`

- [ ] **T-32-01-05**: Detailed task lists are described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for detailed task lists
  - Expected: Then it says that each new run makes a new list in the module `temp/` (fixed string: `temp/` and `new list`)

- [ ] **T-32-01-06**: Resume is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for `--resume`
  - Expected: Then it says that the recorded detailed task list is used (fixed string: `--resume` and `recorded`)

- [ ] **T-32-01-07**: The duplicate check is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for the duplicate check
  - Expected: Then it says that duplicate file numbers fail the quality gate (fixed string: `duplicate` and `quality gate`)

- [ ] **T-32-01-08**: Renumbering is described
  - Target: `README.md`
  - Scenario: Given the README, When it is searched for renumbering
  - Expected: Then it says that named duplicate files take new numbers (fixed string: `renumber`)

#### T-32-02: The workflow reference describes the new behavior

- [ ] **T-32-02-01**: The natural-language flow is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When its natural-language flow is read
  - Expected: Then it says that tasks are recorded under `tasks/` and the run stops (fixed string: `tasks/`)

- [ ] **T-32-02-02**: Module selection is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for module selection
  - Expected: Then it names `module-builder` as the step that settles the module (fixed string: `module-builder`)

- [ ] **T-32-02-03**: The switch question is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for module switching
  - Expected: Then it places the switch question after recording (fixed string: `switch`)

- [ ] **T-32-02-04**: ID resolution is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for ID resolution
  - Expected: Then it names `find-task.sh`

- [ ] **T-32-02-05**: Detailed task lists are described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for detailed task lists
  - Expected: Then it says that each new run makes a new list in the module `temp/` (fixed string: `temp/`)

- [ ] **T-32-02-06**: Resume is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for `--resume`
  - Expected: Then it says that the recorded detailed task list is used (fixed string: `--resume`)

- [ ] **T-32-02-07**: The duplicate check is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for the duplicate check
  - Expected: Then it runs `check-dup-ids.sh` in the quality gate

- [ ] **T-32-02-08**: Renumbering is described
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When it is searched for renumbering
  - Expected: Then it says that renumbering follows a user instruction (fixed string: `renumber`)

### [Error] Error Cases

#### T-32-03: Removed behavior is not described

- [ ] **T-32-03-01**: The removed find script is not named
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `find-n-tasklist`
  - Expected: Then there is no match

- [ ] **T-32-03-02**: The removed reservation script is not named
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `reserve-n-id`
  - Expected: Then there is no match

- [ ] **T-32-03-03**: The old task list output path is not described
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `<temp_dir>/tasklist/<active>`
  - Expected: Then there is no match

- [ ] **T-32-03-04**: The old checklist path is not described
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `<temp_dir>/checklist/`
  - Expected: Then there is no match

- [ ] **T-32-03-05**: The old task file is not described as current
  - Target: `README.md` and `references/workflow.md`
  - Scenario: Given both documents, When they are searched for `tasks.md`
  - Expected: Then a bare `tasks.md` stands only on a line with `/deckrd update` or `check-tasks-md`

### [Edge] Edge Cases

#### T-32-04: Limits of the behavior are stated

- [ ] **T-32-04-01**: Renumbering is stated as never automatic
  - Target: `README.md`
  - Scenario: Given the README, When its renumbering text is read
  - Expected: Then it says that renumbering does not start by itself (fixed string: `user instruction`)

- [ ] **T-32-04-02**: The default search scope is stated
  - Target: `README.md`
  - Scenario: Given the README, When its text about an omitted module argument is read
  - Expected: Then it says that only the active module is searched (fixed string: `active module`)

- [ ] **T-32-04-03**: The order of the run-status warning is stated
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When its switch step is read
  - Expected: Then it shows the warning for an unfinished run before the user answers (fixed string: `unfinished`)

- [ ] **T-32-04-04**: A restart without `--resume` is stated as a new run
  - Target: `references/workflow.md`
  - Scenario: Given the workflow reference, When its resume text is read
  - Expected: Then it says that a run without `--resume` makes a new detailed task list (fixed string: `--resume` and `new detailed task list`)

---

## T-40: Additional cases for T-13 (Issue #417, Phase 1 Commit 1)

### [Normal] Normal Cases

#### T-40-01: id-manager calls the wrapper

- [ ] **T-40-01-01**: Pass the module and the kind (static check)
  - Target: `id-manager` role
  - Scenario: Given the id-manager role file, When its numbering command is read
  - Expected: Then it passes `<ns>/<module>` and a kind to `get-reserved-id.sh`

### [Edge] Edge Cases

#### T-40-02: Missing `task-id` index with task files

- [ ] **T-40-02-01**: Continue after the tasks of the task files
  - Target: `get-reserved-id.sh`
  - Scenario: Given no `task-id` index and a task file holding tasks up to `T-05`, When a `task-id` is requested
  - Expected: Then stdout is `06`

---

## T-41: Additional cases for T-14 (Issue #417, Phase 1 Commit 2)

### [Normal] Normal Cases

#### T-41-01: Name with an underscore

- [ ] **T-41-01-01**: Keep the underscore in the module name
  - Target: `module_normalize`
  - Scenario: Given the name `log_viewer`, When `module_normalize` runs
  - Expected: Then the module name is `log_viewer`

### [Error] Error Cases

#### T-41-02: Separator name with one initial

- [ ] **T-41-02-01**: Reject a name whose scope has one character
  - Target: `setup-module.sh`
  - Scenario: Given the name `log_`, When the script runs
  - Expected: Then it exits with status 1 and a name error, and creates no module

### [Edge] Edge Cases

#### T-41-03: Reused module without `temp/`

- [ ] **T-41-03-01**: Create the missing `temp/`
  - Target: `setup-module.sh`
  - Scenario: Given an existing natural-language module without `temp/`, When the script runs with its name
  - Expected: Then `temp/` exists

#### T-41-04: Two-digit scope suffix

- [ ] **T-41-04-01**: Shorten the base for a two-digit suffix
  - Target: `setup-module.sh`
  - Scenario: Given `LOG` and `LOG2` to `LOG9` in use, When `logging` is created
  - Expected: Then the scope is `LO10`

---

## T-43: Additional cases for T-16 (Issue #417, Phase 2 Commit 2)

### [Normal] Normal Cases

#### T-43-01: One shared slug function

- [ ] **T-43-01-01**: Define the slug function once (static check)
  - Target: `make_slug`
  - Scenario: Given the bdd-coder scripts without tests, When they are searched for definitions of the slug function
  - Expected: Then there is exactly one definition

### [Edge] Edge Cases

#### T-43-02: Slug that matches a secret-file ignore pattern

- [ ] **T-43-02-01**: Write nothing for an ignored name
  - Target: `write-tasks.sh`
  - Scenario: Given the repository ignore rules and the summary `add api key check`, When `write-tasks.sh` runs
  - Expected: Then it exits with status 1 and writes no file

- [ ] **T-43-02-02**: Leave the ignore rules unchanged
  - Target: `write-tasks.sh`
  - Scenario: Given the same ignored name, When the script ends
  - Expected: Then `.gitignore` is unchanged

---

## T-44: Additional cases for T-17 (Issue #417, Phase 3 Commit 1)

### [Normal] Normal Cases

#### T-44-01: Named module and active module hold the same ID

- [ ] **T-44-01-01**: Resolve from the named module
  - Target: `find-task.sh`
  - Scenario: Given the active module and `ns/beta` both hold `N-001`, When `find-task.sh N-001 ns/beta` runs
  - Expected: Then it returns only the `N-001` list of `ns/beta`

### [Error] Error Cases

#### T-44-02: ID absent from the named module but present in the active module

- [ ] **T-44-02-01**: Search no other module
  - Target: `find-task.sh`
  - Scenario: Given only the active module holds `N-001`, When `find-task.sh N-001 ns/beta` runs
  - Expected: Then it fails with a no match error, with exit status 1

#### T-44-03: Missing `T-xx-yy` item

- [ ] **T-44-03-01**: Report no match for the item
  - Target: `find-task.sh`
  - Scenario: Given `T-01` holds no item `09`, When `T-01-09` is resolved
  - Expected: Then it fails with a no match error, with exit status 1

#### T-44-04: Missing Scenario

- [ ] **T-44-04-01**: Report no match for the Scenario
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` holds no `N-007-09`, When `N-007-09` is resolved
  - Expected: Then it fails with a no match error, with exit status 1

#### T-44-05: Scenario ID twice in one list

- [ ] **T-44-05-01**: List both matches
  - Target: `find-task.sh`
  - Scenario: Given list `N-007` holds `N-007-02` twice, When `N-007-02` is resolved
  - Expected: Then it fails with a duplicate ID error listing both matches, with exit status 1

#### T-44-06: Scenario under a duplicated parent

- [ ] **T-44-06-01**: Report the duplicated parent
  - Target: `find-task.sh`
  - Scenario: Given the `parent` of `N-007` matches two tasks, When `N-007-01` is resolved
  - Expected: Then it fails with a duplicate ID error, with exit status 1

#### T-44-07: Scenario under a missing parent

- [ ] **T-44-07-01**: Name the missing parent
  - Target: `find-task.sh`
  - Scenario: Given the `parent` of `N-007` is `T-09` and no `T-09` exists, When `N-007-01` is resolved
  - Expected: Then it fails with a no match error naming `T-09`, with exit status 1

---

## T-45: Additional cases for T-20 (Issue #417, Phase 3 Commit 4)

### [Normal] Normal Cases

#### T-45-01: Source of the adjective

- [ ] **T-45-01-01**: Take the adjective from `adjective_random`
  - Target: `create-tasklist.sh`
  - Scenario: Given `adjective_random` stubbed to return `calm`, When the list is named
  - Expected: Then the adjective part of the name is `calm`

### [Edge] Edge Cases

#### T-45-02: Every child list of a task is finished

- [ ] **T-45-02-01**: Report completion for the task
  - Target: `create-tasklist.sh`
  - Scenario: Given every Scenario in both child lists of `T-01` is finished, When `T-01` is run
  - Expected: Then it reports that the work is complete and exits 0

- [ ] **T-45-02-02**: Create no list for the task
  - Target: `create-tasklist.sh`
  - Scenario: Given every Scenario in both child lists of `T-01` is finished, When `T-01` is run
  - Expected: Then no detailed task list is created

#### T-45-03: Character limit of the slug

- [ ] **T-45-03-01**: Cut after the last whole word that fits
  - Target: `create-tasklist.sh`
  - Scenario: Given a four-word summary whose slug exceeds 40 characters, When the list is named
  - Expected: Then the slug ends at the last whole word within 40 characters

---

## T-46: Additional cases for T-21 (Issue #417, Phase 3 Commit 5)

### [Normal] Normal Cases

#### T-46-01: Mixed completion results

- [ ] **T-46-01-01**: Mark the Scenario finished
  - Target: `mark-done.sh`
  - Scenario: Given the Cases of one Scenario report a mix of `DONE` and `DONE_WITH_CONCERNS`, When completion is recorded
  - Expected: Then the Scenario is marked finished

#### T-46-02: New run after recorded completion

- [ ] **T-46-02-01**: Read the finished mark that was written
  - Target: `mark-done.sh` and `create-tasklist.sh`
  - Scenario: Given `N-007-01` was marked finished by `mark-done.sh`, When a new run of `N-007` creates its list
  - Expected: Then the list omits `N-007-01`

#### T-46-03: Resume of an interrupted new run

- [ ] **T-46-03-01**: Select the list that the run created
  - Target: `create-tasklist.sh` and `check-resume.sh`
  - Scenario: Given an interrupted new run created a detailed task list, When `--resume` runs
  - Expected: Then that list is selected

### [Error] Error Cases

#### T-46-04: Parent superseded after the list was created

- [ ] **T-46-04-01**: Judge the parent from a created list
  - Target: `create-tasklist.sh` and `check-resume.sh`
  - Scenario: Given a list created by the script whose parent task was superseded afterwards, When `--resume` runs
  - Expected: Then it fails and allows no implementation, with exit status 1

#### T-46-05: Completion with a leftover `tasks.md`

- [ ] **T-46-05-02**: Change no record
  - Target: `mark-done.sh`
  - Scenario: Given the module holds `tasks.md`, When completion is recorded
  - Expected: Then every file in the module is unchanged

#### T-46-06: Checklist creation with a leftover `tasks.md`

- [ ] **T-46-06-01**: Name the update command
  - Target: `create-checklist.sh`
  - Scenario: Given the module holds `tasks.md`, When a checklist is requested
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

- [ ] **T-46-06-02**: Create no checklist
  - Target: `create-checklist.sh`
  - Scenario: Given the module holds `tasks.md`, When a checklist is requested
  - Expected: Then no checklist file is created

### [Edge] Edge Cases

#### T-46-07: A Case reports `SKIPPED`

- [ ] **T-46-07-01**: Keep the Scenario unfinished
  - Target: `mark-done.sh`
  - Scenario: Given one Case reports `SKIPPED` and the rest `DONE`, When completion is recorded
  - Expected: Then the Scenario is not marked finished

#### T-46-08: Completion recorded twice

- [ ] **T-46-08-01**: Give the same result
  - Target: `mark-done.sh`
  - Scenario: Given a completion already recorded, When the same input is recorded again
  - Expected: Then the basic task list is unchanged

---

## T-47: Additional cases for T-22 (Issue #417, Phase 4 Commit 1)

### [Error] Error Cases

#### T-47-01: Duplicate in a third namespace

- [ ] **T-47-01-01**: Examine modules of every namespace
  - Target: `check-dup-ids.sh`
  - Scenario: Given a duplicate only in a module outside the default and natural-language namespaces, When the check runs
  - Expected: Then it fails and reports the files of that module, with exit status 1

#### T-47-02: Leftover `tasks.md`

- [ ] **T-47-02-01**: Stop with the update command
  - Target: `check-dup-ids.sh`
  - Scenario: Given a module holding `tasks.md`, When the check runs
  - Expected: Then it fails with an error naming `/deckrd update --update`, with exit status 1

### [Edge] Edge Cases

#### T-47-03: Module without `tasks/`

- [ ] **T-47-03-01**: Skip the module
  - Target: `check-dup-ids.sh`
  - Scenario: Given a module that has no `tasks/` directory, When the check runs
  - Expected: Then it exits with status 0

---

## T-48: Additional cases for T-23 (Issue #417, Phase 4 Commit 3)

### [Normal] Normal Cases

#### T-48-01: Two duplicate files named in one instruction

- [ ] **T-48-01-01**: Give each named file its own new number
  - Target: `renumber-ids.sh`
  - Scenario: Given two duplicated list numbers and an `n-id` index holding `3`, When one list of each pair is named
  - Expected: Then the two named lists take `N-003` and `N-004`, one each

#### T-48-02: Duplicate-numbered file with shared and unique tasks

- [ ] **T-48-02-01**: Renumber the unique task too
  - Target: `renumber-ids.sh`
  - Scenario: Given a named duplicate-numbered file holding a shared `T-01` and a unique `T-03`, When it is renumbered with a `task-id` index holding `5`
  - Expected: Then neither `T-01` nor `T-03` remains, and its tasks are `T-05` and `T-06`

#### T-48-03: Case IDs in a renumbered file

- [ ] **T-48-03-01**: Move the `T-xx-yy-zz` IDs with their task
  - Target: `renumber-ids.sh`
  - Scenario: Given a named duplicate-numbered file whose task `T-01` holds `T-01-01-01`, When `T-01` is renumbered to `T-05`
  - Expected: Then that case is `T-05-01-01`

#### T-48-04: Same input on identical fixtures

- [ ] **T-48-04-01**: Give identical results
  - Target: `renumber-ids.sh`
  - Scenario: Given two identical module fixtures, When the same instruction is applied to each
  - Expected: Then the resulting files and indexes are identical

#### T-48-05: Skill instructions for renumbering

- [ ] **T-48-05-01**: Ask which lists follow before any change (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the handling of a duplicated parent `T-xx` is read
  - Expected: Then the user is asked which lists follow before any file changes

- [ ] **T-48-05-02**: Renumber by script (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the renumbering step is read
  - Expected: Then it runs `renumber-ids.sh` and forbids editing the files directly

### [Error] Error Cases

#### T-48-06: Stale `n-id` index

- [ ] **T-48-06-01**: Correct the stale index
  - Target: `renumber-ids.sh`
  - Scenario: Given duplicate lists, a list `N-007`, and an `n-id` index holding `3`, When one duplicate is renumbered
  - Expected: Then the index holds `8`

#### T-48-07: The parent question cannot be asked

- [ ] **T-48-07-01**: Change nothing (static check)
  - Target: `bdd-coder` skill
  - Scenario: Given the skill files, When the branch for a parent question that cannot be asked is read
  - Expected: Then no file changes

### [Edge] Edge Cases

#### T-48-08: Case IDs under a repeated `T-xx`

- [ ] **T-48-08-01**: Move the case IDs with the later task
  - Target: `renumber-ids.sh`
  - Scenario: Given one file with `T-01` twice where the second holds `T-01-01-01`, When the second takes `T-05`
  - Expected: Then that case is `T-05-01-01`

---

## T-49: Additional cases for T-24 (Issue #417, Phase 4 Commit 4)

### [Normal] Normal Cases

#### T-49-01: Two gaps with Targets in different task files

- [ ] **T-49-01-01**: Append each task beside its Target
  - Target: `append-gap-task.sh`
  - Scenario: Given two gaps whose Targets are in different task files, When the gap tasks are added
  - Expected: Then each new task is in the file that holds its Target

- [ ] **T-49-01-02**: Give each gap task its own number
  - Target: `append-gap-task.sh`
  - Scenario: Given a `task-id` index holding `4` and two gaps in different task files, When the gap tasks are added
  - Expected: Then the new tasks take `T-04` and `T-05`, one each

#### T-49-02: add-gaps instructions

- [ ] **T-49-02-01**: Append by script (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When its write step is read
  - Expected: Then `append-gap-task.sh` appends the task and the role does not edit the file directly

- [ ] **T-49-02-02**: Take the number from the index (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When its numbering step is read
  - Expected: Then the `T-xx` number comes from the `task-id` index

### [Error] Error Cases

#### T-49-03: Stale `task-id` index

- [ ] **T-49-03-01**: Correct the stale index
  - Target: `append-gap-task.sh`
  - Scenario: Given a `task-id` index holding `3` and a highest task `T-05`, When a gap task is added
  - Expected: Then the index holds `6`

#### T-49-04: Target not in exactly one task file

- [ ] **T-49-04-01**: Report and add nothing (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When the handling of such a Target is read
  - Expected: Then the matching files, or none, are reported and no task is added

### [Edge] Edge Cases

#### T-49-05: Old numbering rules

- [ ] **T-49-05-01**: Drop the largest-plus-one rule (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When it is searched for numbering from the largest Target plus 1
  - Expected: Then there is no match

- [ ] **T-49-05-02**: Drop the `T-99` stop (static check)
  - Target: `id-manager` role
  - Scenario: Given the add-gaps section, When it is searched for a failure at `T-99`
  - Expected: Then there is no match

---

## Manual Checks

These checks are run by hand and are not `it()` cases (DR-66).

T-42 checks numbering for a target module other than the active one.
Run the role on a fixture module.

- T-42-01-01: Number from the target module.
  Given a target `n-id` index holding `4` and an active module `n-id` index holding `9`, When one list is assigned. Then it gets `N-004`.
- T-42-01-02: Leave the active module's numbers.
  Given a target module that is not the active module, When IDs are assigned. Then the index files of the active module are unchanged.

---

## Coverage Check

`MOD` is `specifications-module.md`, `REC` is `specifications-recording.md`, and `RES` is `specifications-resolution.md`.

| Source                                           | Covered by                                       |
| ------------------------------------------------ | ------------------------------------------------ |
| MOD R-001 name inference                         | T-25-02-01, T-25-02-02                           |
| MOD R-002 invalid name                           | T-25-03-01, T-26-08-01                           |
| MOD R-003 active module and comparison           | T-26-02-01, T-26-02-02                           |
| MOD R-004 equal name                             | T-26-03-01, T-26-03-02                           |
| MOD R-005, R-006 reuse or create                 | T-25-02-02, T-26-04-01, T-26-05-01               |
| MOD R-007 report and ask                         | T-26-06-01                                       |
| MOD R-008 warning before the answer              | T-26-10-01, T-26-11-01                           |
| MOD R-009 switch on consent                      | T-26-07-01, T-26-14-01                           |
| MOD R-010 no switch                              | T-26-12-01, T-26-13-01                           |
| MOD R-011 user-given name                        | T-26-08-01                                       |
| MOD R-012 no name                                | T-26-09-01, T-26-09-02                           |
| MOD Section 2.2 role boundaries                  | T-25-05-01 to T-25-06-02                         |
| MOD 3.2 consent-only switching                   | T-25-07-01, T-26-14-01                           |
| MOD 3.2 new module contents                      | T-25-08-01                                       |
| REC R-001 questions                              | T-27-01-01, T-27-01-02, T-27-08-01               |
| REC R-002 no task                                | T-27-07-01, T-27-07-02                           |
| REC R-007 stop after recording                   | T-27-02-01 to T-27-02-03                         |
| REC R-018 write failure                          | T-27-04-01 to T-27-06-02, T-27-09-01             |
| REC 3.2 gap tolerance                            | T-27-10-01                                       |
| REC Edge: a write fails after some records       | T-27-04-02 to T-27-04-04                         |
| REC Edge: recording fails after IDs are assigned | T-27-10-01                                       |
| RES R-013 check in the quality gate              | T-28-01-01, T-28-02-01, T-28-04-01               |
| RES R-014 check fails                            | T-28-03-01                                       |
| RES R-016 user-named renumbering                 | T-28-03-02                                       |
| DR-05 `module-builder` agent                     | T-25-01-01, T-26-01-01                           |
| DR-11 check in the quality gates                 | T-28-01-01                                       |
| DR-15 name validation                            | T-26-08-01, T-26-09-02                           |
| DR-16 comparison without namespace               | T-26-02-01, T-26-02-02                           |
| DR-18 warning order                              | T-26-10-01, T-26-11-01                           |
| DR-21 report and keep partial records            | T-27-04-02 to T-27-04-04, T-27-07-01             |
| DR-31 questions that cannot be asked             | T-27-08-01                                       |
| DR-34 run order                                  | T-26-01-01                                       |
| DR-37 repair by hand                             | T-27-06-02                                       |
| DR-46 changes by scripts                         | T-25-04-01, T-26-07-01                           |
| Plan 417 Phase 4 commit 5 (README and workflow)  | T-32-01-01 to T-32-04-04                         |
| MOD R-007, R-008, R-009                          | T-32-01-03, T-32-02-03, T-32-04-03               |
| RES R-003, R-013, R-016                          | T-32-01-07, T-32-01-08, T-32-02-07, T-32-04-02   |
| REC R-008, R-009                                 | T-32-01-05, T-32-01-06, T-32-04-04               |
| REQ-F-018 wrapper arguments                      | T-40-01-01                                       |
| NUM R-005, edge case: missing `T-xx` index       | T-40-02-01                                       |
| MOD R-001 underscore kept                        | T-41-01-01                                       |
| MOD R-002, DR-38                                 | T-41-02-01                                       |
| REC 3.1 target module readiness                  | T-41-03-01                                       |
| MOD R-013 two-digit suffix                       | T-41-04-01                                       |
| NUM 2.1, module independence                     | T-42-01-01, T-42-01-02                           |
| Plan 417 P2C2 shared slug function, DR-57        | T-43-01-01                                       |
| REQ-C-004 git tracking                           | T-43-02-01                                       |
| RES R-001, R-006, AC-010                         | T-44-01-01, T-44-02-01                           |
| RES R-009                                        | T-44-03-01, T-44-04-01                           |
| RES R-010                                        | T-44-05-01                                       |
| RES R-023                                        | T-44-06-01, T-44-07-01                           |
| REC R-019, DR-35, DR-57                          | T-45-01-01, T-45-03-01                           |
| REC R-022, DR-40                                 | T-45-02-01, T-45-02-02                           |
| REC R-013, DR-32                                 | T-46-01-01, T-46-07-01                           |
| REC R-011, R-013                                 | T-46-02-01                                       |
| REC R-008, R-025, DR-43                          | T-46-03-01, T-46-04-01                           |
| NUM R-020, REQ-F-036, Plan 417 P3C1 shared check | T-46-05-02 to T-46-06-02, T-47-02-01             |
| DR-46 same input, same result                    | T-46-08-01, T-48-04-01                           |
| RES R-013, edge case: module without records     | T-47-01-01, T-47-03-01                           |
| RES R-016, R-017                                 | T-48-01-01, T-48-02-01, T-48-03-01               |
| RES R-025, DR-46                                 | T-48-05-01, T-48-05-02, T-48-07-01               |
| NUM R-014                                        | T-48-06-01, T-49-03-01                           |
| RES R-030, DR-39                                 | T-48-08-01                                       |
| RES R-019, R-020, R-027                          | T-49-01-01 to T-49-02-02, T-49-04-01, T-49-05-01 |
| REQ-C-005 wide numbers                           | T-49-05-02                                       |
| DR-61 to DR-67 (T-25)                            | T-25-02-04                                       |
| DR-61 to DR-67 (T-26)                            | T-26-16-01, T-26-15-01                           |
| DR-61 to DR-67 (T-43)                            | T-43-02-02                                       |

---

## Category Balance

| Test Target | Normal | Error | Edge | Result          |
| ----------- | ------ | ----- | ---- | --------------- |
| T-25        | 6      | 2     | 5    | [OK]            |
| T-26        | 11     | 3     | 6    | [OK]            |
| T-27        | 6      | 8     | 6    | [OK]            |
| T-28        | 3      | 2     | 2    | [OK]            |
| T-32        | 16     | 5     | 4    | [OK]            |
| T-40        | 1      | 0     | 1    | additional only |
| T-41        | 1      | 1     | 2    | [OK]            |
| T-43        | 1      | 0     | 2    | additional only |
| T-44        | 1      | 6     | 0    | additional only |
| T-45        | 1      | 0     | 3    | additional only |
| T-46        | 3      | 4     | 2    | [OK]            |
| T-47        | 0      | 2     | 1    | additional only |
| T-48        | 6      | 2     | 1    | [OK]            |
| T-49        | 4      | 2     | 2    | [OK]            |
