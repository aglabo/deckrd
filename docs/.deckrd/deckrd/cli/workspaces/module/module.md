---
title: cli
test_scope: CLI
owns:
  - skills/deckrd/skills/deckrd/scripts/*.sh
  - skills/deckrd/skills/deckrd/scripts/__tests__/**
---

## cli

deckrd command entry points: the init / module / project / status / update scripts.

## Test target abbreviations

| Abbr    | Target                                                                      |
| ------- | --------------------------------------------------------------------------- |
| `CDS`   | `collect_declared_scopes` (module.sh)                                       |
| `CMD`   | `create_module_dirs` (module.sh)                                            |
| `DEPE`  | init.sh / update.sh asset deploy (e2e)                                      |
| `DTS`   | `derive_test_scope` (module.sh)                                             |
| `GDN`   | `_get_default_ns` (module.sh)                                               |
| `INS`   | `init_session` (init.sh)                                                    |
| `MAINI` | init.sh: main() integration (integration)                                   |
| `MIV`   | `init_vars` (module.sh)                                                     |
| `MMT`   | create_module_meta with the CLI                                             |
| `MOD`   | module.sh argument handling and directory creation                          |
| `MPA`   | `parse_args` (module.sh)                                                    |
| `MSS`   | `switch_session` (module.sh)                                                |
| `MUM`   | module.sh: `update_session` failure propagation in main                     |
| `MUS`   | `update_session` (module.sh)                                                |
| `MSW`   | module.sh: switching to an existing module (main branch)                    |
| `PA`    | `parse_args` (init.sh)                                                      |
| `PRJ`   | project.sh argument handling and `.project.json` update                     |
| `RDS`   | `read_declared_scope` (module.sh)                                           |
| `RTS`   | `resolve_test_scope` (module.sh)                                            |
| `SHIV`  | spec_helper.sh sandbox isolation invariants                                 |
| `SHMT`  | `make_spec_tmpdir` (spec_helper.sh)                                         |
| `SHPO`  | `path_outside_repo` (spec_helper.sh)                                        |
| `SHTD`  | `setup_deckrd_tmpdir` (spec_helper.sh)                                      |
| `ST`    | status.sh session display                                                   |
| `STR`   | init.sh: structure after the args.lib.sh migration (location of parse_args) |
| `UPA`   | `parse_args` (update.sh)                                                    |
| `UPDA`  | update.sh --update: apply outdated assets (integration)                     |
| `UPDI`  | update.sh: list outdated assets (integration)                               |
| `VA`    | `validate_args` (init.sh)                                                   |
| `VAN`   | `validate_and_normalize` (module.sh)                                        |
| `VL`    | `validate_language` (init.sh)                                               |
| `VNF`   | `validate_and_normalize_with_fallback` (module.sh)                          |
| `WPJ`   | `write_project` (init.sh)                                                   |
