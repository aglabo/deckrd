---
title: Command Index
description: Reference table of all deckrd commands
---

## Command Index

<!-- markdownlint-disable line-length -->

## Standard Flow

| Command                         | Description                                                          |
| ------------------------------- | -------------------------------------------------------------------- |
| `init <project> <project-type>` | Bootstrap, write .project.json, init session                         |
| `init <project> <type> --force` | Same; overwrite all assets with bundled ones                         |
| `module <ns>/<mod>`             | Create module directories, set active module                         |
| `module <mod>`                  | Short form; namespace: `.project.json` `project`, else git root name |
| `module <ns>/<mod>` (existing)  | Switch the active module only; progress is kept                      |
| `module <ns>/<mod> --force`     | Re-initialize module (existing files preserved, progress reset)      |
| `module create <ns>/<mod>`      | Create module dirs, set active in session                            |
| `module create <mod>`           | Same; namespace: `.project.json` `project` → git root dir name       |
| `req`                           | Derive requirements from goals                                       |
| `dr`                            | Manage Decision Records (`--add`: req–tasks, `--refine`: any step)   |
| `dr --add`                      | Append a new Decision Record                                         |
| `dr --refine [DR-ID ...]`       | Rewrite DRs for readability; decisions unchanged                     |
| `spec [--phase <phase>]`        | Derive specifications from requirements; phases: `commands/spec.md`  |
| `impl`                          | Derive implementation plan from specifications                       |
| `tasks`                         | Derive executable tasks from implementation                          |

## Alternative Paths

| Command                                              | Description                                 |
| ---------------------------------------------------- | ------------------------------------------- |
| `rev --to tasks\|impl\|spec\|req [--path <path>]...` | Reverse-engineer code into deckrd documents |

## Utility

| Command                                  | Description                                  |
| ---------------------------------------- | -------------------------------------------- |
| `status`                                 | Display current workflow progress and status |
| `update`                                 | List assets that are missing or outdated     |
| `update --update`                        | Copy missing and outdated assets from source |
| `review`                                 | Show review command usage                    |
| `review <doc> [--phase <p>]`             | Review document with phase-specific analysis |
| `project --project <name> --prog <lang>` | Configure project settings                   |
