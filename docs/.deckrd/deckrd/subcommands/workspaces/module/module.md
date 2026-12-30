---
title: subcommands
test_scope: SUB
owns:
  - skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/**
---

## subcommands

deckrd subcommand scripts: `generate-doc.sh`, which generates documents.

## Test target abbreviations

| Abbr    | Target                                                               |
| ------- | -------------------------------------------------------------------- |
| `EP`    | `run_ai` call in `execute_prompt` (generate-doc.sh)                  |
| `GDAV`  | `DECKRD_ASSETS_DIR` own definition removed (generate-doc.sh)         |
| `GPF`   | `get_prompt_file` (generate-doc.sh)                                  |
| `LD`    | Loading ai-runner via generate-doc.sh                                |
| `MAINF` | `main` (generate-doc.sh, functional)                                 |
| `MAINS` | `main` (generate-doc.sh, system)                                     |
| `MSHD`  | mirror and shim directory helpers (generate-doc-main.system.spec.sh) |
| `PO`    | `parse_options` verbose flag (generate-doc.sh)                       |
| `POF`   | `parse_options` force flag (generate-doc.sh)                         |
| `RDB`   | `resolve_deckrd_base` (generate-doc.sh)                              |
| `RDP`   | `resolve_doc_paths` (generate-doc.sh)                                |
| `RTP`   | `reset_tasks_progress` (generate-doc.sh)                             |
| `RTPG`  | `reset_tasks_progress`, Git Bash paths                               |
| `SU`    | `show_usage` (generate-doc.sh)                                       |
| `VAM`   | `validate_ai_model` (used from generate-doc.sh)                      |
| `VE`    | `validate_env` call wiring (generate-doc.sh)                         |
