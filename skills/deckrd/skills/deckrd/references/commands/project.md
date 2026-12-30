---
title: project Command
description: Configure project settings including name and programming language
---

<!-- markdownlint-disable line-length-->

## project Command

Configure project name and programming language.

## Usage

```bash
/deckrd project --project <name> [--project-type <type>] [--prog <lang>] [--ai-model <model>]
```

## Parameters

| Parameter                     | Required | Description                                                                                                                    |
| ----------------------------- | -------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `--project <name>`            | Yes      | Project name                                                                                                                   |
| `--project-type <type>`       | No       | Type (e.g. `webapp`, `lib`, `cli`). Omitted on existing file: stored value kept                                                |
| `--prog <lang>`, `--language` | No       | Programming language (default: `typescript`, or the stored one): `go`, `typescript`, `python`, `rust`, `shell` (alias: `bash`) |
| `--ai-model <model>`          | No       | AI model (default: `sonnet`). Default on existing file: stored model kept                                                      |
| `-h`, `--help`                | No       | Show usage information                                                                                                         |

`--lang` is not accepted (`Error: Unknown option: --lang`).
`--lang` always means document language; set it with `/deckrd init --lang <lang>`.

## Actions

1. Validate `--project`, `--prog` and `--ai-model` (exit 1 if missing, unsupported or unknown).
   An unknown `--ai-model` prints `Error: unknown AI model: <value>` and changes no file
2. Create `.local/deckrd/` if missing
3. Write or update `.local/deckrd/.project.json`:
   - New: write all fields, including `created_at` and `updated_at`
   - Existing: preserve `created_at` and refresh `updated_at`.
     `project_type`, `prog` and `ai_model` keep their stored values unless the option is given.
     Other keys are kept.
   - A stored `false` in `created_at`, `project_type` or `ai_model` counts as absent.
   - Broken file: it is an error (`Error: write_project: failed to read: <file>`).
     The file is left unchanged, and `session.json` is not updated. A file is broken when it:
     - is empty, or is not exactly one JSON object
     - has a UTF-8 BOM, invalid UTF-8 or a NUL byte
     - has a literal that is not JSON, such as `NaN`
     - holds an object or array in `created_at`, `project_type` or `ai_model`
     - is not a regular file (for example, a directory)
4. Set `prog` in an existing `.local/deckrd/session.json` when `--prog` is given.
   Other keys are kept.
   A legacy programming-language `lang` is also removed when `prog` is absent.
   Only the languages that `--prog` supports count (`bash` included).
   A document language such as `ja` is kept.
5. Set `ai_model` in an existing `.local/deckrd/session.json` when `--ai-model` is given.

## Project Schema

```json
{
  "project": "<project-name>",
  "project_type": "<project-type>",
  "prog": "<prog>",
  "ai_model": "<ai-model>",
  "created_at": "<ISO8601 timestamp>",
  "updated_at": "<ISO8601 timestamp>"
}
```

> **Note**: `/deckrd init` sets `project_type` and `ai_model`; `/deckrd project` updates them.

## Output

```bash
Deckrd project configured.

  project:      <project>
  project_type: <project-type>
  prog:         <prog>
  ai_model:     <ai-model>
  project:      .local/deckrd/.project.json
```

## Script

Execute: [scripts/project.sh](../../scripts/project.sh)

```bash
bash "<DECKRD_SKILL_DIR>/scripts/project.sh" --project <name> --prog <lang>
```

> **Note**: `<DECKRD_SKILL_DIR>` is a placeholder; see SKILL.md.

## Error Messages

| Error Message                                             | Cause                        | Solution                                                  |
| --------------------------------------------------------- | ---------------------------- | --------------------------------------------------------- |
| `Error: --project is required`                            | `--project` not specified    | Add `--project <name>`                                    |
| `Error: Unsupported language: <lang>. Supported: go, ...` | Language not in allowed list | Use one of: `go`, `typescript`, `python`, `rust`, `shell` |
| `Error: Unknown option: --lang`                           | `--lang` given to `project`  | Use `--prog` for the programming language                 |

## Notes

- Settings: `.local/deckrd/.project.json`, next to `.local/deckrd/session.json`
- Without `--prog` or `--ai-model`, the matching session key is not touched.
  Without either option, `session.json` is not read.
  With either option, the run fails if `session.json` is unreadable or not an object.
  `.project.json` is already written at that point.
  A missing `session.json` is never created
- Runs before or after `init`
- `bdd-coder` reads `prog` in Phase 0 to load language rules.
  It uses `session.json` first, and falls back to these settings when `session.json` has no `prog`
