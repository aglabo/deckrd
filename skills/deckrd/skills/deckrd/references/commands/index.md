---
title: Command Index
description: Reference table of all deckrd commands
---

## Command Index

<!-- markdownlint-disable line-length -->

## Standard Flow

| Command                         | Description                                                                    |
| ------------------------------- | ------------------------------------------------------------------------------ |
| `init <project> <project-type>` | Bootstrap project, write .project.json, init session                           |
| `init <project> <type> --force` | Same, and overwrite every deployed asset with the bundled version              |
| `module <ns>/<mod>`             | Create module directories, set active module                                   |
| `module <mod>`                  | Short form; namespace from `.project.json` `project` (fallback: git root name) |
| `module <ns>/<mod>` (existing)  | Switch the active module only; progress is kept                                |
| `module <ns>/<mod> --force`     | Re-initialize module (existing files preserved, progress reset)                |
| `module create <ns>/<mod>`      | Create module dirs and update session, set active                              |
| `module create <mod>`           | Same; namespace auto-resolved (`.project.json` `project` → git root dir name)  |
| `req`                           | Derive requirements from goals                                                 |
| `dr`                            | Manage Decision Records (`--add`: req–tasks, `--refine`: any step)             |
| `dr --add`                      | Append a new Decision Record                                                   |
| `dr --refine [DR-ID ...]`       | Rewrite existing DRs for readability without changing the decisions            |
| `spec [--phase <phase>]`        | Derive specifications from requirements; phase list: `commands/spec.md`        |
| `impl`                          | Derive implementation plan from specifications                                 |
| `tasks`                         | Derive executable tasks from implementation                                    |

## Alternative Paths

| Command                                         | Description                                                        |
| ----------------------------------------------- | ------------------------------------------------------------------ |
| `rev [--to req\|spec\|impl] [--path <path>]...` | Reverse-engineer existing code into deckrd documentation artifacts |

## Utility

| Command                                  | Description                                  |
| ---------------------------------------- | -------------------------------------------- |
| `status`                                 | Display current workflow progress and status |
| `update`                                 | List assets that are missing or outdated     |
| `update --update`                        | Copy missing and outdated assets from source |
| `review`                                 | Show review command usage                    |
| `review <doc> [--phase <p>]`             | Review document with phase-specific analysis |
| `project --project <name> --prog <lang>` | Configure project settings                   |
