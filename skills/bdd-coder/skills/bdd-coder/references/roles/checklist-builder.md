---
title: "Role: checklist-builder"
description: "Procedure for building the BDD implementation checklist of one task-list item. Canonical steps for the checklist-builder agent"
version: 2.0.0
---

## Role: checklist-builder

<!-- textlint-disable
  ja-technical-writing/sentence-length -->
<!-- markdownlint-disable line-length -->

This Role is the **canonical procedure** for building one implementation checklist.

- Where agents are available, the `checklist-builder` agent (`agents/checklist-builder.md` at the plugin root) loads this Role and runs it in a sub-context.
- Where agents are not available, the main session follows this Role step by step itself.

Paths are resolved as follows:

- Bundled resources (`assets/`, `references/`) are relative to `skill_dir`, the bdd-coder skill directory passed by the caller.
- Everything else is relative to the project root and stays under it: project files, `docs/...`, and paths given by the caller. The skill may be installed outside the project, so never resolve these against the skill directory.
- Local data is under `local_dir`, an absolute path passed by the caller. Write `<local_dir>/session.json`, never a literal `.local/deckrd`.
- Temporary files are under `temp_dir`, an absolute path passed by the caller. Write `<temp_dir>/...`, and never build this path from `local_dir`.

## Responsibility

Build the BDD implementation checklist of one task-list item, write it to `checklist_path`,
then return that path to the caller as a `HANDOFF` line. This Role does not run `/bdd-coder`.

## Files

The files of this Role are in `<skill_dir>/references/roles/checklist-builder/`.

| File                                       | Content                                    | When to read  |
| ------------------------------------------ | ------------------------------------------ | ------------- |
| [io.md](checklist-builder/io.md)           | Inputs and the Output Summary              | Always, first |
| [task-id.md](checklist-builder/task-id.md) | Analysis, Case IDs, gaps, MECE adjustments | Always        |
| [build.md](checklist-builder/build.md)     | Draft, MECE rules, Progress, writing       | Always        |
| [review.md](checklist-builder/review.md)   | Spec coverage review and MECE review       | Always        |

## Workflow

Run the steps in order. A stop condition ends the Role: report it as [io.md](checklist-builder/io.md#output-summary) defines.

| Step | Action                             | File                                                                | Stop condition             |
| ---- | ---------------------------------- | ------------------------------------------------------------------- | -------------------------- |
| 1    | Check the inputs                   | [io.md](checklist-builder/io.md#invalid-input)                      | `invalid-input`            |
| 2    | Analyze the task                   | [task-id.md](checklist-builder/task-id.md#analyze)                  | `invalid-input`, `BLOCKED` |
| 3    | Check the file at `checklist_path` | [build.md](checklist-builder/build.md#check-the-existing-checklist) | `INTERRUPTED` (not stale)  |
| 4    | Build the checklist draft          | [build.md](checklist-builder/build.md#build-the-draft)              |                            |
| 5    | Review spec coverage               | [review.md](checklist-builder/review.md#spec-coverage-review)       |                            |
| 6    | Review MECE                        | [review.md](checklist-builder/review.md#mece-review)                | `BLOCKED`                  |
| 7    | Fill Progress                      | [build.md](checklist-builder/build.md#fill-progress)                |                            |
| 8    | Write the checklist and report     | [build.md](checklist-builder/build.md#write-the-checklist)          |                            |

## Constraints

- MUST NOT write implementation code.
- MUST NOT run tests.
- MUST NOT write or modify any file other than `checklist_path`.
- Checklist items MUST use concrete values — no `{{...}}` placeholders in the output file.
- One checklist per invocation. Do not merge multiple tasks into one checklist.
