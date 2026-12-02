#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/functional/bootstrap.lib.functional.spec.sh
# @(#) : ShellSpec functional tests for bootstrap.lib.sh
#        Multi-variable chain verification, bdd-coder detection, side effects.
#        Each section covers one functional concern with Normal/Edge cases.
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1091

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"

Describe "bootstrap.lib.sh"

  # ------------------------------------------------------------------ #
  #  PROJECT_ROOT: preserve preset value                               #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BPRF: PROJECT_ROOT: preset value is kept"

    It "[Normal] T-LIB-BPRF-01: the preset value is kept"
      When run bash -c "export PROJECT_ROOT=/tmp; . \"$SCRIPT\" && echo \"\$PROJECT_ROOT\""
      The status should equal 0
      The output should equal "/tmp"
    End

    It "[Normal] T-LIB-BPRF-02: readonly because it is already exported"
      When run bash -c "export PROJECT_ROOT=/tmp; . \"$SCRIPT\" && ( PROJECT_ROOT=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Edge] T-LIB-BPRF-03: a path with spaces is kept"
      When run bash -c "export PROJECT_ROOT='/tmp/my project'; . \"$SCRIPT\" && echo \"\$PROJECT_ROOT\""
      The status should equal 0
      The output should equal "/tmp/my project"
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_ROOT <- resolved from BASH_SOURCE                          #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BROOTF: DECKRD_ROOT: based on BASH_SOURCE"

    It "[Normal] T-LIB-BROOTF-01: DECKRD_ROOT ends with /skills/deckrd/skills/deckrd"
      When run bash -c "unset DECKRD_ROOT; unset PROJECT_ROOT; . \"$SCRIPT\" && [[ \"\$DECKRD_ROOT\" == */skills/deckrd/skills/deckrd ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BROOTF-02: a fixed DECKRD_ROOT is not affected by PROJECT_ROOT changes"
      root_a=$(bash -c "export DECKRD_ROOT=/tmp/fixed; export PROJECT_ROOT=/tmp/a; . \"$SCRIPT\" && echo \"\$DECKRD_ROOT\"")
      root_b=$(bash -c "export DECKRD_ROOT=/tmp/fixed; export PROJECT_ROOT=/tmp/b; . \"$SCRIPT\" && echo \"\$DECKRD_ROOT\"")
      When call test "$root_a" = "/tmp/fixed" -a "$root_b" = "/tmp/fixed"
      The status should equal 0
    End

    It "[Edge] T-LIB-BROOTF-03: DECKRD_ROOT stays based on BASH_SOURCE even if PROJECT_ROOT=/tmp/bogus is set"
      # shellcheck disable=SC2016
      When run bash -c "export PROJECT_ROOT=/tmp/bogus; unset DECKRD_ROOT; . \"$SCRIPT\" && [[ \"\$DECKRD_ROOT\" != */tmp/bogus* ]] && [[ \"\$DECKRD_ROOT\" == */skills/deckrd/skills/deckrd ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  Chain rooted at DECKRD_ROOT (SCRIPTS/LIB)                         #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BSCRF: DECKRD_SCRIPTS_DIR / DECKRD_LIB_DIR: DECKRD_ROOT chain"

    It "[Normal] T-LIB-BSCRF-01: DECKRD_SCRIPTS_DIR satisfies its relation to DECKRD_ROOT/scripts"
      When run bash -c "export DECKRD_ROOT=/tmp/deckrd; unset DECKRD_SCRIPTS_DIR; . \"$SCRIPT\" && [[ \"\$DECKRD_SCRIPTS_DIR\" == \"\${DECKRD_ROOT}/scripts\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BSCRF-02: DECKRD_LIB_DIR satisfies its relation to DECKRD_ROOT/scripts/libs"
      When run bash -c "export DECKRD_ROOT=/tmp/deckrd; unset DECKRD_LIB_DIR; . \"$SCRIPT\" && [[ \"\$DECKRD_LIB_DIR\" == \"\${DECKRD_ROOT}/scripts/libs\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BSCRF-03: changing DECKRD_ROOT -> DECKRD_SCRIPTS_DIR follows"
      scripts_a=$(bash -c "export DECKRD_ROOT=/tmp/a; unset DECKRD_SCRIPTS_DIR; . \"$SCRIPT\" && echo \"\$DECKRD_SCRIPTS_DIR\"")
      scripts_b=$(bash -c "export DECKRD_ROOT=/tmp/b; unset DECKRD_SCRIPTS_DIR; . \"$SCRIPT\" && echo \"\$DECKRD_SCRIPTS_DIR\"")
      When call test "$scripts_a" = "/tmp/a/scripts" -a "$scripts_b" = "/tmp/b/scripts"
      The status should equal 0
    End

    It "[Edge] T-LIB-BSCRF-04: DECKRD_SCRIPTS_DIR follows DECKRD_ROOT even when it is fixed"
      When run bash -c "export DECKRD_ROOT=/tmp/fixed; unset DECKRD_SCRIPTS_DIR; . \"$SCRIPT\" && echo \"\$DECKRD_SCRIPTS_DIR\""
      The status should equal 0
      The output should equal "/tmp/fixed/scripts"
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_ASSETS_DIR: preserve preset value and real asset tree      #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BASSETF: DECKRD_ASSETS_DIR: preset value kept and real asset tree"

    It "[Normal] T-LIB-BASSETF-01: the preset value is kept"
      When run bash -c "export DECKRD_ASSETS_DIR=/tmp/custom-assets; . \"$SCRIPT\" && echo \"\$DECKRD_ASSETS_DIR\""
      The status should equal 0
      The output should equal "/tmp/custom-assets"
    End

    It "[Normal] T-LIB-BASSETF-02: the real default directory has prompts/ and templates/"
      When run bash -c "unset DECKRD_ASSETS_DIR; . \"$SCRIPT\" && [[ -d \"\$DECKRD_ASSETS_DIR\" && -d \"\${DECKRD_ASSETS_DIR}/prompts\" && -d \"\${DECKRD_ASSETS_DIR}/templates\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  Chain rooted at PROJECT_ROOT (LOCAL_DATA/DOCS)                    #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BLOCDF: DECKRD_LOCAL_DATA / DECKRD_DOCS_DIR: PROJECT_ROOT chain"

    It "[Normal] T-LIB-BLOCDF-01: DECKRD_LOCAL_DATA satisfies its relation to PROJECT_ROOT/.local/deckrd"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; unset DECKRD_LOCAL_DATA; . \"$SCRIPT\" && [[ \"\$DECKRD_LOCAL_DATA\" == \"\${PROJECT_ROOT}/.local/deckrd\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BLOCDF-02: DECKRD_DOCS_DIR satisfies its relation to PROJECT_ROOT/docs/.deckrd"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS_DIR; . \"$SCRIPT\" && [[ \"\$DECKRD_DOCS_DIR\" == \"\${PROJECT_ROOT}/docs/.deckrd\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BLOCDF-03: DECKRD_LOCAL_DATA depends on PROJECT_ROOT, not on DECKRD_ROOT"
      local_a=$(bash -c "export PROJECT_ROOT=/tmp/p; export DECKRD_ROOT=/tmp/d; unset DECKRD_LOCAL_DATA; . \"$SCRIPT\" && echo \"\$DECKRD_LOCAL_DATA\"")
      When call test "$local_a" = "/tmp/p/.local/deckrd"
      The status should equal 0
    End

    It "[Normal] T-LIB-BLOCDF-04: DECKRD_DOCS_DIR depends on PROJECT_ROOT, not on DECKRD_ROOT"
      docs_a=$(bash -c "export PROJECT_ROOT=/tmp/p; export DECKRD_ROOT=/tmp/d; unset DECKRD_DOCS_DIR; . \"$SCRIPT\" && echo \"\$DECKRD_DOCS_DIR\"")
      When call test "$docs_a" = "/tmp/p/docs/.deckrd"
      The status should equal 0
    End
  End

  # ------------------------------------------------------------------ #
  #  bdd-coder path detection                                          #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BSRCF: bdd-coder path detection"
    Before setup_coder_tmpscript
    After teardown_coder_tmpscript

    It "[Normal] T-LIB-BSRCF-01: sourced from a bdd-coder path -> DECKRD_ROOT is deckrd"
      When call run_coder_tmpscript DECKRD_ROOT
      The status should equal 0
      The output should end with "/skills/deckrd/skills/deckrd"
    End

    It "[Normal] T-LIB-BSRCF-02: sourced from a bdd-coder path -> DECKRD_SCRIPTS_DIR is deckrd/scripts"
      When call run_coder_tmpscript DECKRD_SCRIPTS_DIR
      The status should equal 0
      The output should end with "/skills/deckrd/skills/deckrd/scripts"
    End

    It "[Normal] T-LIB-BSRCF-03: sourced from a bdd-coder path -> DECKRD_LIB_DIR is deckrd/scripts/libs"
      When call run_coder_tmpscript DECKRD_LIB_DIR
      The status should equal 0
      The output should end with "/skills/deckrd/skills/deckrd/scripts/libs"
    End

    It "[Normal] T-LIB-BSRCF-04: even from a bdd-coder path, DECKRD_LOCAL_DATA is based on PROJECT_ROOT"
      When call run_coder_tmpscript DECKRD_LOCAL_DATA "PROJECT_ROOT=/tmp/proj"
      The status should equal 0
      The output should equal "/tmp/proj/.local/deckrd"
    End

    It "[Normal] T-LIB-BSRCF-05: even from a bdd-coder path, DECKRD_DOCS_DIR is based on PROJECT_ROOT"
      When call run_coder_tmpscript DECKRD_DOCS_DIR "PROJECT_ROOT=/tmp/proj"
      The status should equal 0
      The output should equal "/tmp/proj/docs/.deckrd"
    End

    It "[Normal] T-LIB-BSRCF-06: even from a bdd-coder path, a preset DECKRD_ROOT takes precedence"
      When call run_coder_tmpscript DECKRD_ROOT "DECKRD_ROOT=/tmp/custom"
      The status should equal 0
      The output should equal "/tmp/custom"
    End
  End

  # ------------------------------------------------------------------ #
  #  Side effects: internal variables                                  #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BINTF: Side effects: internal variables"

    It "[Normal] T-LIB-BINTF-01: _caller_path does not leak after source (local variable)"
      When run bash -c ". \"$SCRIPT\" && [[ -z \"\${_caller_path+x}\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BINTF-02: _BOOTSTRAP_LOADED is set"
      When run bash -c ". \"$SCRIPT\" && [[ -n \"\${_BOOTSTRAP_LOADED+x}\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BINTF-03: all 11 public variables set by bootstrap_init are set"
      When run bash -c "
        . \"$SCRIPT\"
        expected='PROJECT_ROOT DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR DECKRD_DATA_DIR DECKRD_LOCAL_DATA DECKRD_LOCAL_WORKSPACES DECKRD_LOCAL_TEMP DECKRD_DOCS_DIR SYMBOL'
        for var in \$expected; do
          [[ -n \"\${!var+x}\" ]] || { echo \"missing: \$var\"; exit 1; }
        done
        echo ok
      "
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BINTF-04: all 11 variables locked by bootstrap_finalize are readonly"
      When run bash -c "
        . \"$SCRIPT\"
        readonly_vars='PROJECT_ROOT DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR DECKRD_DATA_DIR DECKRD_LOCAL_DATA DECKRD_LOCAL_WORKSPACES DECKRD_LOCAL_TEMP DECKRD_DOCS_DIR SYMBOL'
        for var in \$readonly_vars; do
          ( eval \"\$var=x\" ) 2>/dev/null && { echo \"not readonly: \$var\"; exit 1; }
        done
        echo ok
      "
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  Side effects: shell environment variables                         #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BENVF: Side effects: shell environment variables"

    It "[Normal] T-LIB-BENVF-01: PATH does not change"
      When run bash -c "before=\"\$PATH\"; . \"$SCRIPT\"; [[ \"\$PATH\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BENVF-02: IFS does not change"
      When run bash -c "before=\"\${IFS}\"; . \"$SCRIPT\"; [[ \"\${IFS}\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BENVF-03: PWD does not change"
      When run bash -c "before=\"\$PWD\"; . \"$SCRIPT\"; [[ \"\$PWD\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Edge] T-LIB-BENVF-04: OLDPWD does not change"
      When run bash -c "before=\"\${OLDPWD:-}\"; . \"$SCRIPT\"; [[ \"\${OLDPWD:-}\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

End
