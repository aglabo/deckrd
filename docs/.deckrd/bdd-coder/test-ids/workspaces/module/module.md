---
title: test-ids
test_scope: RUN
owns:
  - skills/bdd-coder/skills/bdd-coder/scripts/check-test-ids.sh
  - skills/bdd-coder/skills/bdd-coder/scripts/check-ids/languages.sh
  - skills/bdd-coder/skills/bdd-coder/scripts/check-ids/plugins/*.plugin.sh
  - skills/bdd-coder/skills/bdd-coder/scripts/check-ids/plugins/__tests__/unit/*.spec.sh
  - skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/*.lib.sh
  - skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/__tests__/unit/*.spec.sh
  - skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/check-test-ids.unit.spec.sh
---

## test-ids

`check-test-ids.sh`, the bdd-coder test ID checker. Includes its language table, plugins, and libraries.

## Test target abbreviations

| Abbr   | Target                                                           |
| ------ | ---------------------------------------------------------------- |
| `CCD`  | `count_case_declaration` (declaration.lib.sh)                    |
| `CDI`  | `check_declared_id` (test-id.lib.sh)                             |
| `CGD`  | `count_group_declaration` (declaration.lib.sh)                   |
| `CLD2` | `count_line_declaration` (declaration.lib.sh)                    |
| `CLI`  | check-test-ids.sh command line                                   |
| `CNA`  | `counts_add` (report.lib.sh)                                     |
| `CNI`  | `counts_init` (report.lib.sh)                                    |
| `CNS`  | `counts_summary` (report.lib.sh)                                 |
| `DCL`  | check-test-ids.sh declaration line detection and error report    |
| `DII`  | `declared_ids_init` (test-id.lib.sh)                             |
| `FLR`  | check-test-ids.sh languages with no files, listing/read failures |
| `GRR`  | `group_id_reset` (test-id.lib.sh)                                |
| `LBR`  | `loop_block_reset` (test-id.lib.sh)                              |
| `LNG`  | File names and line reading of language plugins                  |
| `LST`  | check-test-ids.sh file listing and scan root                     |
| `PDA`  | `check_dart_line` (dart plugin)                                  |
| `PGO`  | `check_go_line` (go plugin)                                      |
| `PLG`  | check-test-ids.sh language plugins                               |
| `PRG`  | `progress_tick` (progress.lib.sh)                                |
| `PRI`  | check-test-ids.sh progress                                       |
| `PSH`  | `check_sh_line` (sh plugin)                                      |
| `PTS`  | `check_tsjs_line` (tsjs plugin)                                  |
| `RDC`  | `read_declaration` (declaration.lib.sh)                          |
| `RER`  | `report_error` (report.lib.sh)                                   |
| `RFL`  | `read_file_lines` (file-reader.lib.sh)                           |
| `TIP`  | `parse_title_id` (test-id.lib.sh)                                |
| `TLB`  | `track_loop_block` (test-id.lib.sh)                              |
| `WRL`  | `wsl_rerun` (wsl-rerun.lib.sh)                                   |
| `WSI`  | check-test-ids.sh WSL re-run                                     |
