---
title: lib
test_scope: LIB
owns:
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/functional/bootstrap.lib.functional.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/functional/kv-store.lib.functional.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/integration/ai-runner.integration.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/integration/bootstrap.lib.integration.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/integration/kv-store.lib.integration.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/system/ai-runner.system.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-build.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-model.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-resolve-timeout.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-resolve.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-stderr-separation.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-stdin-guard.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-stdout-contract.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/args.lib.declare.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/args.lib.parse.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/args.lib.rest.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-copy.lib.assets.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-copy.lib.file.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-copy.lib.sync.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-diff.lib.list-all.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-diff.lib.list-gitbash.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-diff.lib.list.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-diff.lib.workspaces.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/bootstrap.lib.dirs.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/bootstrap.lib.docs.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/bootstrap.lib.finalize.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/bootstrap.lib.run.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/config.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/frontmatter.lib.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/glob.lib.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.access.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.delete-gitbash.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.delete.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.has-gitbash.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.has.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.init.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.load.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.save.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/kv-store.lib.store.unset.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/module-decl.lib.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/naming.lib.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/normalize-doc-type.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.allow-dirs.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.environ.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.normalize.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.shell.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.to-unix-path.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/session.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/spec-helper.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/tempfile.lib.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/utils-language.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/utils.unit.spec.sh
  - skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/validate-env.unit.spec.sh
---

## lib

Shared shell libraries of the deckrd plugin. bdd-coder holds a copy in `scripts/libs`.
`owns` lists each spec this module owns, one by one.

## Test target abbreviations

| Abbr      | Target                                                                     |
| --------- | -------------------------------------------------------------------------- |
| `ABC`     | `_build_ai_command` (ai-runner.lib.sh)                                     |
| `AFIX`    | `parse_args` fix (args.lib.sh)                                             |
| `AFLG`    | `args_flag` (args.lib.sh)                                                  |
| `AINI`    | `args_init` (args.lib.sh)                                                  |
| `AMLD`    | Loading ai-runner.lib.sh (model resolution spec)                           |
| `AMRM`    | `resolve_ai_model` (ai-runner.lib.sh)                                      |
| `ANDR`    | `_asset_nearest_dir` (asset-diff.lib.sh)                                   |
| `ARPT`    | `_asset_rooted_path` (asset-diff.lib.sh)                                   |
| `APAS`    | `args_passthrough` (args.lib.sh)                                           |
| `APEX`    | `_args_positional`, via `parse_args` (args.lib.sh)                         |
| `APOS`    | `args_positional` (args.lib.sh)                                            |
| `ARLD`    | Loading ai-runner.lib.sh (CLI resolution spec)                             |
| `ARRC`    | `resolve_ai_cli` (ai-runner.lib.sh)                                        |
| `ARVM`    | `validate_ai_model` (ai-runner.lib.sh)                                     |
| `ASCF`    | `copy_asset_file` (asset-copy.lib.sh)                                      |
| `ASCP`    | `copy_assets` (asset-copy.lib.sh)                                          |
| `ASCS`    | `sync_asset_mtimes` and `_copy_listed_assets` (asset-copy.lib.sh)          |
| `ASPL`    | `--name=value` split: `_args_option` (args.lib.sh)                         |
| `ATKV`    | `_args_take_value`, via `parse_args` (args.lib.sh)                         |
| `AVAL`    | `args_value` (args.lib.sh)                                                 |
| `BASSET`  | `DECKRD_ASSETS_DIR` (bootstrap.lib.sh)                                     |
| `BASSETF` | `DECKRD_ASSETS_DIR`: preset kept, real asset tree (functional)             |
| `BDATA`   | `DECKRD_DATA_DIR` (bootstrap.lib.sh)                                       |
| `BDOCS`   | `DECKRD_DOCS_DIR` (bootstrap.lib.sh)                                       |
| `BENVF`   | Side effects: shell environment variables (bootstrap.lib.sh, functional)   |
| `BEXP`    | export verification (bootstrap.lib.sh)                                     |
| `BFIN`    | `bootstrap_finalize` (bootstrap.lib.sh)                                    |
| `BIDEM`   | Idempotency: `bootstrap_init` twice (bootstrap.lib.sh)                     |
| `BIDM2I`  | Idempotency: sourced twice (bootstrap.lib.sh, integration)                 |
| `BIDM3I`  | Idempotency: sourced three times (bootstrap.lib.sh, integration)           |
| `BINTF`   | Side effects: internal variables (bootstrap.lib.sh, functional)            |
| `BLIBD`   | `DECKRD_LIB_DIR` (bootstrap.lib.sh)                                        |
| `BLOAD`   | Loading bootstrap.lib.sh                                                   |
| `BLOCD`   | `DECKRD_LOCAL_DATA` (bootstrap.lib.sh)                                     |
| `BLOCDF`  | `DECKRD_LOCAL_DATA` / `DECKRD_DOCS_DIR`: `PROJECT_ROOT` chain (functional) |
| `BLOCT`   | `DECKRD_LOCAL_TEMP` (bootstrap.lib.sh)                                     |
| `BLOCW`   | `DECKRD_LOCAL_WORKSPACES` (bootstrap.lib.sh)                               |
| `BPRF`    | `PROJECT_ROOT`: preset kept (bootstrap.lib.sh, functional)                 |
| `BPRA`    | `PROJECT_ROOT`: relative value made absolute (bootstrap.lib.sh)            |
| `BPRFI`   | `PROJECT_ROOT`: current directory fallback (integration)                   |
| `BPRGI`   | `PROJECT_ROOT`: git auto-detection (integration)                           |
| `BROOT`   | `DECKRD_ROOT` (bootstrap.lib.sh)                                           |
| `BROOTF`  | `DECKRD_ROOT`: `BASH_SOURCE` based (functional)                            |
| `BRUN`    | `bootstrap` (bootstrap.lib.sh)                                             |
| `BSCR`    | `DECKRD_SCRIPTS_DIR` (bootstrap.lib.sh)                                    |
| `BSCRF`   | `DECKRD_SCRIPTS_DIR` / `DECKRD_LIB_DIR`: `DECKRD_ROOT` chain (functional)  |
| `BSIDE`   | Side effects: other variables (bootstrap.lib.sh)                           |
| `BSKR`    | `SKILL_ROOT` (bootstrap.lib.sh)                                            |
| `BSRC`    | `BASH_SOURCE` dependency: bdd-coder path detection (bootstrap.lib.sh)      |
| `BSRCF`   | bdd-coder path detection (bootstrap.lib.sh, functional)                    |
| `BSYM`    | `SYMBOL` (bootstrap.lib.sh)                                                |
| `BVAL`    | `validate_environment` (bootstrap.lib.sh)                                  |
| `CALL`    | `config_all` (config.lib.sh)                                               |
| `CGS`     | `config_get` / `config_set` (config.lib.sh)                                |
| `CINI`    | `config_init` (config.lib.sh)                                              |
| `CISM`    | `is_safe_module` (config.lib.sh)                                           |
| `CLD`     | Loading config.lib.sh                                                      |
| `FLLS`    | `file_list_by_globs` (glob.lib.sh)                                         |
| `FMLL`    | `fm_load_list` (doc.lib.sh)                                                |
| `FMLS`    | `fm_read_list` (doc.lib.sh)                                                |
| `FMSC`    | `fm_read_scalar` (doc.lib.sh)                                              |
| `GLPM`    | `path_matches_glob` (glob.lib.sh)                                          |
| `GLRE`    | `glob_to_regex` (glob.lib.sh)                                              |
| `IAD`     | `init_asset_dirs` (asset-diff.lib.sh)                                      |
| `IPE`     | `init_path_environ` (path.lib.sh)                                          |
| `KLOADF`  | `kv_load` (kv-store.lib.sh, functional)                                    |
| `KLOADI`  | `kv_load` (kv-store.lib.sh, integration)                                   |
| `KMSF`    | Independence of multiple stores (kv-store.lib.sh, functional)              |
| `KRTF`    | `kv_save` → `kv_load` round trip (functional)                              |
| `KSAL`    | `kv_all` (kv-store.lib.sh)                                                 |
| `KSAVEF`  | `kv_save` (kv-store.lib.sh, functional)                                    |
| `KSAVEI`  | `kv_save` (kv-store.lib.sh, integration)                                   |
| `KSDG`    | `kv_delete`, Git Bash path conversion (kv-store.lib.sh)                    |
| `KSDL`    | `kv_delete` (kv-store.lib.sh)                                              |
| `KSGT`    | `kv_get` (kv-store.lib.sh)                                                 |
| `KSHG`    | `kv_has`, Git Bash path conversion (kv-store.lib.sh)                       |
| `KSHS`    | `kv_has` (kv-store.lib.sh)                                                 |
| `KSIN`    | `kv_init` (kv-store.lib.sh)                                                |
| `KSJB`    | `_kv_json_to_buff` (kv-store.lib.sh)                                       |
| `KSLD`    | `kv_load` (kv-store.lib.sh)                                                |
| `KSNK`    | `_kv_normalize_key` (kv-store.lib.sh)                                      |
| `KSRS`    | `kv_reset` (kv-store.lib.sh)                                               |
| `KSST`    | `kv_set` (kv-store.lib.sh)                                                 |
| `KSSV`    | `kv_save` (kv-store.lib.sh)                                                |
| `KSUS`    | `kv_unset` (kv-store.lib.sh)                                               |
| `LAF`     | `list_asset_files` (asset-diff.lib.sh)                                     |
| `LAFG`    | `list_asset_files`, Git Bash paths (asset-diff.lib.sh)                     |
| `LALF`    | `_list_all_files` (asset-diff.lib.sh)                                      |
| `MDFL`    | `module_decl_file_of` (doc.lib.sh)                                         |
| `MDLS`    | `module_decl_list` (doc.lib.sh)                                            |
| `MDRF`    | `module_decl_ref_of` (doc.lib.sh)                                          |
| `MKT`     | `make_temp` (tempfile.lib.sh)                                              |
| `MTB`     | `make_temp_beside` (tempfile.lib.sh)                                       |
| `NAR`     | `adjective_random` (naming.lib.sh)                                         |
| `NDP`     | `normalize_dir_path` (utils.lib.sh)                                        |
| `NDT`     | `normalize_doc_type` (doc.lib.sh)                                          |
| `NGF`     | `generate_filename` (naming.lib.sh)                                        |
| `NGFR`    | Parallel `generate_filename` (naming.lib.sh)                               |
| `NGH`     | `generate_hash` (naming.lib.sh)                                            |
| `NHR`     | `hacker_random` (naming.lib.sh)                                            |
| `NLD`     | Loading naming.lib.sh                                                      |
| `NPTH`    | `normalize_path` (path.lib.sh)                                             |
| `NTCC`    | `_try_create_cache_file` (naming.lib.sh)                                   |
| `PARG`    | `parse_args` (args.lib.sh)                                                 |
| `PJL`     | `_path_join_allow_dirs` (path.lib.sh)                                      |
| `PLED`    | `_path_list_environ_dirs` (path.lib.sh)                                    |
| `PUD`     | `_path_under_dirs` (path.lib.sh)                                           |
| `PRE`     | `_path_resolve_environ` (path.lib.sh)                                      |
| `RAI`     | `run_ai` (ai-runner.lib.sh, integration)                                   |
| `RAIT`    | `resolve_ai_timeout` (ai-runner.lib.sh)                                    |
| `RAS`     | `run_ai` (ai-runner.lib.sh, system)                                        |
| `RASC`    | `run_ai` stdout contract (ai-runner.lib.sh)                                |
| `RASE`    | `run_ai` stdout/stderr separation (ai-runner.lib.sh)                       |
| `RASI`    | `run_ai` stdin guard (ai-runner.lib.sh)                                    |
| `RATW`    | `run_ai` timeout resolution wiring (ai-runner.lib.sh)                      |
| `RCF`     | `resolve_configs` (utils.lib.sh)                                           |
| `SGS`     | `session_get` / `session_set` (session.lib.sh)                             |
| `SHCT`    | `setup_coder_tmpscript` (spec_helper.sh of libs)                           |
| `SHFD`    | `make_fixture_dir` (spec_helper.sh of libs)                                |
| `SHNC`    | `setup_naming_cache` (spec_helper.sh of libs)                              |
| `SINI`    | `session_init` (session.lib.sh)                                            |
| `SLD`     | Loading session.lib.sh                                                     |
| `SLMN`    | `session_lang_migration_needed` (session.lib.sh)                           |
| `SSTP`    | `session_stored_prog` (session.lib.sh)                                     |
| `SLOAD`   | `session_load` (session.lib.sh)                                            |
| `SMIG`    | `session_migrate_lang_to_prog` (session.lib.sh)                            |
| `SSAVE`   | `session_save` (session.lib.sh)                                            |
| `SSF`     | `strip_suffix` (utils.lib.sh)                                              |
| `TLD`     | Loading tempfile.lib.sh                                                    |
| `TNM`     | `temp_name` (tempfile.lib.sh)                                              |
| `UJR`     | `jq_read` (utils.lib.sh)                                                   |
| `ULNG`    | language helpers: `validate_language` etc. (utils.lib.sh)                  |
| `VENV`    | `validate_env` (utils.lib.sh)                                              |
| `VLD`     | Loading utils.lib.sh (validate_env)                                        |
| `WJF`     | `write_json_file` (utils.lib.sh)                                           |
| `WRB`     | `workspaces_rule_block` (asset-diff.lib.sh)                                |
| `WRM`     | `workspaces_rule_missing` (asset-diff.lib.sh)                              |
