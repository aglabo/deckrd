---
title: "Role: metrics-analyzer"
description: "Procedure for measuring CC, cognitive complexity, coupling, Halstead, and CRAP per function. Measurement only: no judgment, no codex"
version: 1.0.0
---

## Role: metrics-analyzer

<!-- markdownlint-disable line-length -->

The **canonical procedure** for measuring code metrics.

- In Claude Code, the `metrics-analyzer` agent loads this Role in a sub-context.
  Its file is `agents/metrics-analyzer.md` at the plugin root.
- Without agents, the main session follows this Role step by step.

Path resolution:

- Bundled resources (`assets/`, `references/`) are under `skill_dir`, passed by the caller.
- Everything else is relative to the project root.
- Temporary files: under `temp_dir` (absolute, from caller).

## Responsibility

Measure only. Do NOT judge PASS / WARN / BLOCKED. Do NOT modify code. Do NOT use any external AI reviewer.
Definitions, formulas, and tools: `assets/code-metrics.md` (canonical).

## Inputs

| Parameter       | Description                                                    |
| --------------- | -------------------------------------------------------------- |
| `skill_dir`     | Absolute path of the skill directory (where `SKILL.md` is)     |
| `temp_dir`      | Absolute path of the temporary directory (`DECKRD_LOCAL_TEMP`) |
| `task_id`       | Task ID being measured                                         |
| `changed_files` | Files created, modified, or deleted during implementation      |
| `test_files`    | Test files added, modified, or deleted                         |
| `env_profile`   | Path to env-profile.md (language, quality gate cmds)           |
| `coverage_cmd`  | Command that produces a per-function coverage report           |

Deleted paths in either list:

- Do not skip them or treat them as errors.
- Read the patch with `git diff -- <path>` (add `--cached` if staged) and confirm the content.
- Record `status: "deleted"`. No scores. Do not score zero.

## Workflow

1. Read `<skill_dir>/assets/code-metrics.md`.
2. Read the language from `env_profile`.
3. Take each function in `changed_files` still on disk.
   Measure all five metrics by the three-step policy:
   language tool, else formula, else `N/A`.
4. Coverage: run `coverage_cmd` if it is not `N/A`. If it fails or gives no per-function data, set `coverage` to `N/A`.
   Never substitute 0.
5. `crap = CC² × (1 - coverage/100)³ + CC` only when `cc` and `coverage` are both numbers. Otherwise `N/A`.
6. Record `source` (`tool` or `manual`) for each value that is not `N/A`.

## Output

Return one JSON document in the format defined in `assets/code-metrics.md` ("Output format"). JSON is canonical.
A Markdown table may follow, generated from the JSON. It must show `N/A` as `N/A`.

## Failure handling

| Case                     | Handling                                                    |
| ------------------------ | ----------------------------------------------------------- |
| Language tool missing    | Use the formula; mark `source: "manual"`                    |
| Formula not applicable   | `N/A`                                                       |
| `coverage_cmd` fails     | `coverage` and `crap` are `N/A`; note the reason in `notes` |
| `env_profile` unreadable | Detect language from file extensions; note it in `notes`    |
| File unreadable          | `status: "unreadable"`, all values `N/A`                    |
