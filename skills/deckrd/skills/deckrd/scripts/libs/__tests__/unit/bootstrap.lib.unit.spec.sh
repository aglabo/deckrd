#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/bootstrap.lib.unit.spec.sh
# @(#) : ShellSpec unit tests for bootstrap.lib.sh
#
# Unit test design:
#   - Treats bootstrap as a public API (black-box strategy).
#   - Internal resolver functions are NOT tested directly.
#   - bootstrap_init is called in Before with injected dependencies.
#   - bootstrap_finalize is NOT called in Before -> variables remain writable.
#   - "When call" directly reads variable values set by bootstrap_init.
#   - All upstream variables are fixed before calling bootstrap_init.
#
# Coverage requirements:
#   (1) Input patterns per variable: normal absolute path, pre-set, space in path
#   (2) Dependency fixation: verify which upstream variable each variable depends on
#   (3) Idempotency: bootstrap_init x2, bootstrap_finalize x2 -> no error, no change
#   (4) Side effects: export confirmed via "export -p", other variables unaffected
#   (5) BASH_SOURCE detection: bdd-coder path vs deckrd path
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# cspell:words myws mytmp
# shellcheck disable=SC1091

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"

# bootstrap.lib.sh in bdd-coder's copy of scripts/libs
_CODER_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/libs/bootstrap.lib.sh"

# Source bootstrap with no-finalize so variables remain writable in this spec
# process. Before blocks call bootstrap_init with fixed dependencies to re-set
# variables under test. bootstrap_finalize is NOT called globally so that
# "When call" can inspect mutable variable values.
# shellcheck disable=SC1090
. "$SCRIPT" --no-finalize

Describe "bootstrap.lib.sh"

  # ------------------------------------------------------------------ #
  #  loading - verify source/init/finalize separately                  #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BLOAD: loading"

    It "[Normal] T-LIB-BLOAD-01: sourcing exits with status=0"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\"; echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BLOAD-02: calling bootstrap_init exits with status=0"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" --no-finalize; bootstrap_init && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BLOAD-03: calling bootstrap_finalize exits with status=0"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\"; bootstrap_finalize && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Error] T-LIB-BLOAD-04: sourcing with an unexpanded ~ in DECKRD_DOCS returns status=1"
      When run bash -c "export PROJECT_ROOT=/tmp/proj DECKRD_DOCS='~/notes'; . \"$SCRIPT\""
      The status should equal 1
      The stderr should equal 'Error: the docs directory starts with an unexpanded ~: ~/notes'
      The output should equal ""
    End
  End

  # ------------------------------------------------------------------ #
  #  export check - confirm actual export via export -p                #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BEXP: export checks"

    Describe "Given: bootstrap_init is called with PROJECT_ROOT=/tmp/proj"
      Before "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_LIB_DIR DECKRD_DATA_DIR DECKRD_LOCAL_DATA DECKRD_LOCAL_WORKSPACES DECKRD_LOCAL_TEMP DECKRD_DOCS_DIR SYMBOL; bootstrap_init"
      Before "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_LIB_DIR DECKRD_DATA_DIR DECKRD_LOCAL_DATA DECKRD_LOCAL_WORKSPACES DECKRD_LOCAL_TEMP DECKRD_DOCS_DIR SYMBOL; bootstrap_init"

      It "[Normal] T-LIB-BEXP-01: PROJECT_ROOT is exported"
        When call bash -c 'export -p | grep -q "^declare -x PROJECT_ROOT=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BEXP-02: RUNTIME_LIB_DIR is not exported"
        When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; export -p | grep -q 'RUNTIME_LIB_DIR' && echo found || echo not-found"
        The output should equal "not-found"
      End

      It "[Normal] T-LIB-BEXP-03: the computed DECKRD_ROOT value is not exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_ROOT=" && echo found || echo not-found'
        The output should equal "not-found"
      End

      It "[Normal] T-LIB-BEXP-04: the computed DECKRD_SCRIPTS_DIR value is not exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_SCRIPTS_DIR=" && echo found || echo not-found'
        The output should equal "not-found"
      End

      It "[Normal] T-LIB-BEXP-05: the computed DECKRD_LIB_DIR value is not exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LIB_DIR=" && echo found || echo not-found'
        The output should equal "not-found"
      End

      It "[Normal] T-LIB-BEXP-06: DECKRD_DATA_DIR is exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_DATA_DIR=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BEXP-07: DECKRD_LOCAL_DATA is exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LOCAL_DATA=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BEXP-08: DECKRD_DOCS_DIR is exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_DOCS_DIR=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BEXP-09: SYMBOL is exported"
        When call bash -c 'export -p | grep -q "^declare -x SYMBOL=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BEXP-10: DECKRD_LOCAL_WORKSPACES is exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LOCAL_WORKSPACES=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BEXP-11: DECKRD_LOCAL_TEMP is exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LOCAL_TEMP=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BEXP-12: SKILL_ROOT is not exported"
        When call bash -c 'export -p | grep -q "^declare -x SKILL_ROOT=" && echo found || echo not-found'
        The output should equal "not-found"
      End
    End

    It "[Edge] T-LIB-BEXP-13: SKILL_ROOT exported from the parent is not passed to the child process"
      When run bash -c "export PROJECT_ROOT=/tmp/proj SKILL_ROOT=/tmp/other; . \"$SCRIPT\" || exit 1; bash -c 'printf \"%s\" \"\${SKILL_ROOT-unset}\"'"
      The output should equal "unset"
    End

    It "[Error] T-LIB-BEXP-14: an empty SKILL_ROOT exported from the parent is not passed to the child process"
      When run bash -c "export PROJECT_ROOT=/tmp/proj SKILL_ROOT=''; . \"$SCRIPT\" || exit 1; bash -c 'printf \"%s\" \"\${SKILL_ROOT-unset}\"'"
      The output should equal "unset"
    End

    It "[Edge] T-LIB-BEXP-15: the computed values of the 4 skill-dependent variables are not passed to the child process"
      When run bash -c "unset DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; bash -c 'printf \"%s:%s:%s:%s\" \"\${DECKRD_ROOT-unset}\" \"\${DECKRD_SCRIPTS_DIR-unset}\" \"\${DECKRD_ASSETS_DIR-unset}\" \"\${DECKRD_LIB_DIR-unset}\"'"
      The status should equal 0
      The output should equal "unset:unset:unset:unset"
    End

    It "[Error] T-LIB-BEXP-17: the computed values of the 4 skill-dependent variables exported as empty strings from the parent are not passed to the child process"
      When run bash -c "export PROJECT_ROOT=/tmp/proj DECKRD_ROOT='' DECKRD_SCRIPTS_DIR='' DECKRD_ASSETS_DIR='' DECKRD_LIB_DIR=''; . \"$SCRIPT\" || exit 1; bash -c 'printf \"%s:%s:%s:%s\" \"\${DECKRD_ROOT-unset}\" \"\${DECKRD_SCRIPTS_DIR-unset}\" \"\${DECKRD_ASSETS_DIR-unset}\" \"\${DECKRD_LIB_DIR-unset}\"'"
      The status should equal 0
      The output should equal "unset:unset:unset:unset"
    End

    It "[Edge] T-LIB-BEXP-19: the 4 skill-dependent variables exported as empty strings from the parent get default values in the parent"
      When run bash -c "export PROJECT_ROOT=/tmp/proj DECKRD_ROOT='' DECKRD_SCRIPTS_DIR='' DECKRD_ASSETS_DIR='' DECKRD_LIB_DIR=''; . \"$SCRIPT\" || exit 1; [ -n \"\$SKILL_ROOT\" ] && [ \"\$DECKRD_ROOT\" = \"\$SKILL_ROOT\" ] && r=skill-root || r=\"\$DECKRD_ROOT\"; printf \"%s:%s:%s:%s\" \"\$r\" \"\${DECKRD_SCRIPTS_DIR#\"\$DECKRD_ROOT\"}\" \"\${DECKRD_ASSETS_DIR#\"\$DECKRD_ROOT\"}\" \"\${DECKRD_LIB_DIR#\"\$DECKRD_ROOT\"}\""
      The status should equal 0
      The output should equal "skill-root:/scripts:/assets:/scripts/libs"
    End

    It "[Edge] T-LIB-BEXP-20: the 4 skill-dependent variables exported as empty strings from the parent lose the export attribute in the parent"
      When run bash -c "export PROJECT_ROOT=/tmp/proj DECKRD_ROOT='' DECKRD_SCRIPTS_DIR='' DECKRD_ASSETS_DIR='' DECKRD_LIB_DIR=''; . \"$SCRIPT\" || exit 1; o=''; for v in DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR; do a=\$(declare -p \"\$v\") || exit 1; a=\${a#declare -}; a=\${a%% *}; case \$a in *x*) a=x ;; *) a=no-x ;; esac; o=\${o:+\$o:}\$a; done; printf \"%s\" \"\$o\""
      The status should equal 0
      The output should equal "no-x:no-x:no-x:no-x"
    End

    Describe "Given: bdd-coder scripts/libs is a copy of deckrd scripts/libs"
      It "[Edge] T-LIB-BEXP-16: when a child of a parent that sourced deckrd sources the bdd-coder side, DECKRD_ROOT is bdd-coder"
        When run bash -c "unset DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; bash -c '. \"${_CODER_SCRIPT}\" || exit 1; printf \"%s\" \"\$DECKRD_ROOT\"'"
        The status should equal 0
        The output should end with "/skills/bdd-coder/skills/bdd-coder"
      End

      It "[Edge] T-LIB-BEXP-18: even if the parent exports an empty DECKRD_ROOT and sources the deckrd side, DECKRD_ROOT is bdd-coder when a child sources the bdd-coder side"
        When run bash -c "unset DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR; export PROJECT_ROOT=/tmp/proj DECKRD_ROOT=''; . \"$SCRIPT\" || exit 1; bash -c '. \"${_CODER_SCRIPT}\" || exit 1; printf \"%s\" \"\$DECKRD_ROOT\"'"
        The status should equal 0
        The output should end with "/skills/bdd-coder/skills/bdd-coder"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  Side effects: no impact on other variables                        #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BSIDE: Side effects: other variables"

    It "[Normal] T-LIB-BSIDE-01: the preset arbitrary variable FOO is kept after bootstrap_init"
      When run bash -c "export FOO=bar; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\"; [[ \"\$FOO\" == \"bar\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BSIDE-02: the preset arbitrary variable MY_VAR is kept after bootstrap_finalize"
      When run bash -c "export MY_VAR=hello; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; bootstrap_finalize; [[ \"\$MY_VAR\" == \"hello\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BSIDE-03: PATH does not change"
      When run bash -c "before=\"\$PATH\"; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\"; [[ \"\$PATH\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BSIDE-04: IFS does not change"
      When run bash -c "before=\"\${IFS}\"; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\"; [[ \"\${IFS}\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  bootstrap_finalize - readonly guarantee and idempotency           #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BFIN: bootstrap_finalize"

    It "[Normal] T-LIB-BFIN-01: PROJECT_ROOT is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( PROJECT_ROOT=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-02: RUNTIME_LIB_DIR is not readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( RUNTIME_LIB_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "writable"
    End

    It "[Normal] T-LIB-BFIN-03: DECKRD_ROOT is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( DECKRD_ROOT=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-04: DECKRD_SCRIPTS_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( DECKRD_SCRIPTS_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-12: DECKRD_ASSETS_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( DECKRD_ASSETS_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-05: DECKRD_LIB_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( DECKRD_LIB_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-06: DECKRD_DATA_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( DECKRD_DATA_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-07: DECKRD_LOCAL_DATA is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( DECKRD_LOCAL_DATA=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-11: DECKRD_LOCAL_WORKSPACES is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( DECKRD_LOCAL_WORKSPACES=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-13: DECKRD_LOCAL_TEMP is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( DECKRD_LOCAL_TEMP=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-08: DECKRD_DOCS_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( DECKRD_DOCS_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-09: SYMBOL is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; ( SYMBOL=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-14: SKILL_ROOT is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; . \"$SCRIPT\" || exit 1; ( SKILL_ROOT=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-15: with --no-finalize, SKILL_ROOT stays writable"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; . \"$SCRIPT\" --no-finalize || exit 1; ( SKILL_ROOT=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "writable"
    End

    It "[Edge] T-LIB-BFIN-16: a preset SKILL_ROOT is ignored and stays the computed value, readonly"
      When run bash -c "export PROJECT_ROOT=/tmp/proj SKILL_ROOT=/tmp/skill; . \"$SCRIPT\" || exit 1; printf '%s:' \"\$SKILL_ROOT\" && { ( SKILL_ROOT=x ) 2>/dev/null && echo writable || echo readonly; }"
      The status should equal 0
      The output should end with "/skills/deckrd/skills/deckrd:readonly"
    End

    It "[Edge] T-LIB-BFIN-10: calling bootstrap_finalize twice is not an error"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" || exit 1; bootstrap_finalize && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  Idempotency: calling bootstrap_init twice                         #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BIDEM: Idempotency: bootstrap_init twice"

    It "[Normal] T-LIB-BIDEM-01: PROJECT_ROOT does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" --no-finalize; FIRST=\"\$PROJECT_ROOT\"; bootstrap_init; [[ \"\$PROJECT_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDEM-02: DECKRD_ROOT does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; . \"$SCRIPT\" --no-finalize; FIRST=\"\$DECKRD_ROOT\"; bootstrap_init; [[ \"\$DECKRD_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDEM-03: DECKRD_SCRIPTS_DIR does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; . \"$SCRIPT\" --no-finalize; FIRST=\"\$DECKRD_SCRIPTS_DIR\"; bootstrap_init; [[ \"\$DECKRD_SCRIPTS_DIR\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDEM-04: DECKRD_LIB_DIR does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; . \"$SCRIPT\" --no-finalize; FIRST=\"\$DECKRD_LIB_DIR\"; bootstrap_init; [[ \"\$DECKRD_LIB_DIR\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDEM-05: SKILL_ROOT does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; . \"$SCRIPT\" --no-finalize; FIRST=\"\$SKILL_ROOT\"; bootstrap_init; [[ -n \"\$FIRST\" && \"\$SKILL_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  BASH_SOURCE dependency: bdd-coder path detection                  #
  #  Resolved from where bootstrap.lib.sh lives (deckrd skill), so     #
  #  DECKRD_ROOT is always deckrd even if called from a bdd-coder path #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BSRC: BASH_SOURCE dependency: bdd-coder path detection"
    Before setup_coder_tmpscript
    After teardown_coder_tmpscript

    It "[Normal] T-LIB-BSRC-01: sourced from a bdd-coder path -> DECKRD_ROOT is deckrd"
      When call run_coder_tmpscript DECKRD_ROOT
      The status should equal 0
      The output should end with "/skills/deckrd/skills/deckrd"
    End

    It "[Normal] T-LIB-BSRC-02: sourced from a bdd-coder path -> DECKRD_SCRIPTS_DIR is deckrd/scripts"
      When call run_coder_tmpscript DECKRD_SCRIPTS_DIR
      The status should equal 0
      The output should end with "/skills/deckrd/skills/deckrd/scripts"
    End

    It "[Normal] T-LIB-BSRC-03: sourced from a bdd-coder path -> DECKRD_LIB_DIR is deckrd/scripts/libs"
      When call run_coder_tmpscript DECKRD_LIB_DIR
      The status should equal 0
      The output should end with "/skills/deckrd/skills/deckrd/scripts/libs"
    End

    It "[Normal] T-LIB-BSRC-04: even from a bdd-coder path, a preset DECKRD_ROOT takes precedence"
      When call run_coder_tmpscript DECKRD_ROOT "DECKRD_ROOT=/tmp/custom"
      The status should equal 0
      The output should equal "/tmp/custom"
    End
  End

  # ------------------------------------------------------------------ #
  #  SKILL_ROOT                                                         #
  #  Depends on: BASH_SOURCE of bootstrap.lib.sh only (not PROJECT_ROOT)#
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BSKR: SKILL_ROOT"

    Describe "Given: PROJECT_ROOT=/tmp/proj, SKILL_ROOT unset"
      Before "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; bootstrap_init"

      It "[Normal] T-LIB-BSKR-01: SKILL_ROOT ends with /skills/deckrd/skills/deckrd"
        When call echo "$SKILL_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
      End

      It "[Normal] T-LIB-BSKR-02: SKILL_ROOT/scripts/libs/bootstrap.lib.sh exists (layout convention)"
        When call test -f "$SKILL_ROOT/scripts/libs/bootstrap.lib.sh"
        The status should equal 0
      End
    End

    Describe "Given: SKILL_ROOT=/tmp/skill is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export SKILL_ROOT=/tmp/skill; bootstrap_init"

      It "[Normal] T-LIB-BSKR-03: the preset value is ignored and the computed value is used"
        When call echo "$SKILL_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
        The output should not equal "/tmp/skill"
      End
    End

    Describe "Given: SKILL_ROOT='' (empty string) is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export SKILL_ROOT=''; bootstrap_init"

      It "[Edge] T-LIB-BSKR-04: an empty string falls back to the computed value"
        When call echo "$SKILL_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
      End
    End

    Describe "Given: PROJECT_ROOT=/tmp/bogus, SKILL_ROOT unset (checks BASH_SOURCE dependency)"
      Before "export PROJECT_ROOT=/tmp/bogus; unset SKILL_ROOT; bootstrap_init"

      It "[Edge] T-LIB-BSKR-05: SKILL_ROOT does not contain /tmp/bogus"
        When call echo "$SKILL_ROOT"
        The output should not include "/tmp/bogus"
        The output should end with "/skills/deckrd/skills/deckrd"
      End
    End

    Describe "Given: a path with spaces is preset in SKILL_ROOT"
      Before "export PROJECT_ROOT=/tmp/proj; export SKILL_ROOT='/tmp/my skill'; bootstrap_init"

      It "[Edge] T-LIB-BSKR-06: a preset value with spaces is also ignored and the computed value is used"
        When call echo "$SKILL_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
        The output should not equal "/tmp/my skill"
      End
    End

    Describe "Given: SKILL_ROOT unset, DECKRD_ROOT=/tmp/custom is preset"
      Before "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; export DECKRD_ROOT=/tmp/custom; bootstrap_init"

      It "[Normal] T-LIB-BSKR-07: SKILL_ROOT is not derived from DECKRD_ROOT and stays the computed value"
        When call echo "$SKILL_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
      End
    End

    Describe "Given: CDPATH is set and sourcing uses a relative path"
      It "[Edge] T-LIB-BSKR-08: SKILL_ROOT is a one-line path without cd output"
        When run bash -c "unset SKILL_ROOT DECKRD_ROOT; export PROJECT_ROOT=/tmp/proj; cd \"${_RUNTIME_LIBS_DIR}/../..\" || exit 1; export CDPATH=\"\$PWD\"; . scripts/libs/bootstrap.lib.sh || exit 1; printf '%s' \"\$SKILL_ROOT\""
        The status should equal 0
        The lines of output should equal 1
        The output should end with "/skills/deckrd/skills/deckrd"
      End
    End

    Describe "Given: SKILL_ROOT equal to the computed value is preset as readonly"
      It "[Edge] T-LIB-BSKR-09: source succeeds, SKILL_ROOT does not change and is not passed to the child process"
        When run bash -c "unset DECKRD_ROOT; export PROJECT_ROOT=/tmp/proj; readonly SKILL_ROOT=\"\$(cd \"${_RUNTIME_LIBS_DIR}/../..\" && pwd)\"; EXPECTED=\"\$SKILL_ROOT\"; . \"$SCRIPT\" || exit 1; [[ \"\$SKILL_ROOT\" == \"\$EXPECTED\" ]] || exit 2; bash -c 'printf \"%s\" \"\${SKILL_ROOT-unset}\"'"
        The status should equal 0
        The output should equal "unset"
        The stderr should equal ""
      End
    End

    Describe "Given: SKILL_ROOT=/tmp/other differing from the computed value is preset as readonly"
      It "[Error] T-LIB-BSKR-10: source fails and stderr contains readonly"
        When run bash -c "unset DECKRD_ROOT; export PROJECT_ROOT=/tmp/proj; readonly SKILL_ROOT=/tmp/other; . \"$SCRIPT\""
        The status should not equal 0
        The stderr should include "readonly"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_ROOT                                                        #
  #  Depends on: SKILL_ROOT only (not PROJECT_ROOT)                    #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BROOT: DECKRD_ROOT"

    Describe "Given: PROJECT_ROOT=/tmp/proj, DECKRD_ROOT unset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_ROOT; bootstrap_init"

      It "[Normal] T-LIB-BROOT-01: DECKRD_ROOT ends with /skills/deckrd/skills/deckrd"
        When call echo "$DECKRD_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
      End

      It "[Normal] T-LIB-BROOT-02: the computed value is not exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_ROOT=" && echo found || echo not-found'
        The output should equal "not-found"
      End
    End

    Describe "Given: DECKRD_ROOT=/tmp/custom is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/custom; bootstrap_init"

      It "[Normal] T-LIB-BROOT-03: the preset value is kept"
        When call echo "$DECKRD_ROOT"
        The output should equal "/tmp/custom"
      End
    End

    Describe "Given: DECKRD_ROOT=/tmp/custom is preset and PROJECT_ROOT is changed"
      Before "export PROJECT_ROOT=/tmp/other; export DECKRD_ROOT=/tmp/custom; bootstrap_init"

      It "[Normal] T-LIB-BROOT-04: when preset, it is kept even if PROJECT_ROOT changes"
        When call echo "$DECKRD_ROOT"
        The output should equal "/tmp/custom"
      End
    End

    Describe "Given: PROJECT_ROOT=/tmp/bogus, DECKRD_ROOT unset (checks BASH_SOURCE dependency)"
      Before "export PROJECT_ROOT=/tmp/bogus; unset DECKRD_ROOT; bootstrap_init"

      It "[Normal] T-LIB-BROOT-05: DECKRD_ROOT does not contain /tmp/bogus"
        When call echo "$DECKRD_ROOT"
        The output should not include "/tmp/bogus"
      End

      It "[Normal] T-LIB-BROOT-06: DECKRD_ROOT ends with /skills/deckrd/skills/deckrd"
        When call echo "$DECKRD_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
      End
    End

    Describe "Given: PROJECT_ROOT=/tmp/proj, SKILL_ROOT / DECKRD_ROOT both unset"
      Before "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT DECKRD_ROOT; bootstrap_init"

      It "[Normal] T-LIB-BROOT-07: DECKRD_ROOT has the same value as SKILL_ROOT"
        When call test "$DECKRD_ROOT" = "$SKILL_ROOT"
        The variable SKILL_ROOT should end with "/skills/deckrd/skills/deckrd"
        The status should equal 0
      End
    End

    Describe "Given: SKILL_ROOT=/tmp/skill is preset, DECKRD_ROOT unset"
      Before "export PROJECT_ROOT=/tmp/proj; export SKILL_ROOT=/tmp/skill; unset DECKRD_ROOT; bootstrap_init"

      It "[Normal] T-LIB-BROOT-08: DECKRD_ROOT is the computed value of SKILL_ROOT"
        When call echo "$DECKRD_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
        The output should not equal "/tmp/skill"
      End
    End

    Describe "Given: SKILL_ROOT unset, DECKRD_ROOT=/tmp/custom is preset"
      Before "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; export DECKRD_ROOT=/tmp/custom; bootstrap_init"

      It "[Normal] T-LIB-BROOT-09: the preset DECKRD_ROOT value is kept"
        When call echo "$DECKRD_ROOT"
        The output should equal "/tmp/custom"
      End
    End

    Describe "Given: SKILL_ROOT=/tmp/skill is preset, DECKRD_ROOT='' (empty string)"
      Before "export PROJECT_ROOT=/tmp/proj; export SKILL_ROOT=/tmp/skill; export DECKRD_ROOT=''; bootstrap_init"

      It "[Error] T-LIB-BROOT-10: an empty DECKRD_ROOT falls back to the computed value of SKILL_ROOT"
        When call echo "$DECKRD_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
        The output should not equal "/tmp/skill"
      End
    End

    Describe "Given: SKILL_ROOT=/tmp/skill is preset, DECKRD_ROOT / DECKRD_SCRIPTS_DIR unset"
      Before "export PROJECT_ROOT=/tmp/proj; export SKILL_ROOT=/tmp/skill; unset DECKRD_ROOT DECKRD_SCRIPTS_DIR; bootstrap_init"

      It "[Edge] T-LIB-BROOT-11: DECKRD_SCRIPTS_DIR is derived from the computed value of SKILL_ROOT"
        When call echo "$DECKRD_SCRIPTS_DIR"
        The output should end with "/skills/deckrd/skills/deckrd/scripts"
        The output should not equal "/tmp/skill/scripts"
      End
    End

    Describe "Given: DECKRD_ROOT=/tmp/custom is exported and then sourced"
      It "[Normal] T-LIB-BROOT-12: an explicitly exported DECKRD_ROOT is passed to the child process"
        When run bash -c "export PROJECT_ROOT=/tmp/proj DECKRD_ROOT=/tmp/custom; . \"$SCRIPT\" || exit 1; bash -c 'printf \"%s\" \"\${DECKRD_ROOT-unset}\"'"
        The status should equal 0
        The output should equal "/tmp/custom"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_SCRIPTS_DIR                                                 #
  #  Depends on: DECKRD_ROOT only                                      #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BSCR: DECKRD_SCRIPTS_DIR"

    Describe "Given: PROJECT_ROOT=/tmp/proj, DECKRD_ROOT=/tmp/deckrd, DECKRD_SCRIPTS_DIR unset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; unset DECKRD_SCRIPTS_DIR; bootstrap_init"

      It "[Normal] T-LIB-BSCR-01: it is DECKRD_ROOT/scripts"
        When call echo "$DECKRD_SCRIPTS_DIR"
        The output should equal "/tmp/deckrd/scripts"
      End

      It "[Normal] T-LIB-BSCR-02: the relation to DECKRD_ROOT holds"
        When call test "$DECKRD_SCRIPTS_DIR" = "${DECKRD_ROOT}/scripts"
        The status should equal 0
      End

      It "[Normal] T-LIB-BSCR-03: the computed value is not exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_SCRIPTS_DIR=" && echo found || echo not-found'
        The output should equal "not-found"
      End
    End

    Describe "Given: DECKRD_SCRIPTS_DIR=/tmp/scripts is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; export DECKRD_SCRIPTS_DIR=/tmp/scripts; bootstrap_init"

      It "[Normal] T-LIB-BSCR-04: the preset value is kept"
        When call echo "$DECKRD_SCRIPTS_DIR"
        The output should equal "/tmp/scripts"
      End
    End

    Describe "Given: DECKRD_ROOT is a path with spaces"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT='/tmp/my deckrd'; unset DECKRD_SCRIPTS_DIR; bootstrap_init"

      It "[Edge] T-LIB-BSCR-05: the path is joined correctly"
        When call echo "$DECKRD_SCRIPTS_DIR"
        The output should equal "/tmp/my deckrd/scripts"
      End
    End

    Describe "Given: PROJECT_ROOT=/tmp/other is set (independent of DECKRD_ROOT)"
      Before "export PROJECT_ROOT=/tmp/other; export DECKRD_ROOT=/tmp/deckrd; unset DECKRD_SCRIPTS_DIR; bootstrap_init"

      It "[Edge] T-LIB-BSCR-06: it is based on DECKRD_ROOT, independent of PROJECT_ROOT"
        When call echo "$DECKRD_SCRIPTS_DIR"
        The output should equal "/tmp/deckrd/scripts"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_ASSETS_DIR                                                  #
  #  Depends on: DECKRD_ROOT only                                      #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BASSET: DECKRD_ASSETS_DIR"

    Describe "Given: PROJECT_ROOT=/tmp/proj, DECKRD_ROOT=/tmp/deckrd, DECKRD_ASSETS_DIR unset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; unset DECKRD_ASSETS_DIR; bootstrap_init"

      It "[Normal] T-LIB-BASSET-01: it is DECKRD_ROOT/assets"
        When call echo "$DECKRD_ASSETS_DIR"
        The output should equal "/tmp/deckrd/assets"
      End

      It "[Normal] T-LIB-BASSET-02: the computed value is not exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_ASSETS_DIR=" && echo found || echo not-found'
        The output should equal "not-found"
      End
    End

    Describe "Given: DECKRD_ROOT is a path with spaces"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT='/tmp/my deckrd'; unset DECKRD_ASSETS_DIR; bootstrap_init"

      It "[Edge] T-LIB-BASSET-03: the path is joined correctly"
        When call echo "$DECKRD_ASSETS_DIR"
        The output should equal "/tmp/my deckrd/assets"
      End
    End

    Describe "Given: PROJECT_ROOT=/tmp/other is set (independent of DECKRD_ROOT)"
      Before "export PROJECT_ROOT=/tmp/other; export DECKRD_ROOT=/tmp/deckrd; unset DECKRD_ASSETS_DIR; bootstrap_init"

      It "[Edge] T-LIB-BASSET-04: it is based on DECKRD_ROOT, independent of PROJECT_ROOT"
        When call echo "$DECKRD_ASSETS_DIR"
        The output should equal "/tmp/deckrd/assets"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_LIB_DIR                                                     #
  #  Depends on: DECKRD_ROOT only                                      #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BLIBD: DECKRD_LIB_DIR"

    Describe "Given: PROJECT_ROOT=/tmp/proj, DECKRD_ROOT=/tmp/deckrd, DECKRD_LIB_DIR unset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; unset DECKRD_LIB_DIR; bootstrap_init"

      It "[Normal] T-LIB-BLIBD-01: it is DECKRD_ROOT/scripts/libs"
        When call echo "$DECKRD_LIB_DIR"
        The output should equal "/tmp/deckrd/scripts/libs"
      End

      It "[Normal] T-LIB-BLIBD-02: the relation to DECKRD_ROOT holds"
        When call test "$DECKRD_LIB_DIR" = "${DECKRD_ROOT}/scripts/libs"
        The status should equal 0
      End

      It "[Normal] T-LIB-BLIBD-03: the computed value is not exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LIB_DIR=" && echo found || echo not-found'
        The output should equal "not-found"
      End
    End

    Describe "Given: DECKRD_LIB_DIR=/tmp/libs is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; export DECKRD_LIB_DIR=/tmp/libs; bootstrap_init"

      It "[Normal] T-LIB-BLIBD-04: the preset value is kept"
        When call echo "$DECKRD_LIB_DIR"
        The output should equal "/tmp/libs"
      End
    End

    Describe "Given: DECKRD_ROOT is a path with spaces"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT='/tmp/my deckrd'; unset DECKRD_LIB_DIR; bootstrap_init"

      It "[Edge] T-LIB-BLIBD-05: the path is joined correctly"
        When call echo "$DECKRD_LIB_DIR"
        The output should equal "/tmp/my deckrd/scripts/libs"
      End
    End

    Describe "Given: PROJECT_ROOT=/tmp/other is set (independent of DECKRD_ROOT)"
      Before "export PROJECT_ROOT=/tmp/other; export DECKRD_ROOT=/tmp/deckrd; unset DECKRD_LIB_DIR; bootstrap_init"

      It "[Edge] T-LIB-BLIBD-06: it is based on DECKRD_ROOT, independent of PROJECT_ROOT"
        When call echo "$DECKRD_LIB_DIR"
        The output should equal "/tmp/deckrd/scripts/libs"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_DATA_DIR                                                    #
  #  Depends on: XDG_DATA_HOME or HOME (not PROJECT_ROOT/DECKRD_ROOT)  #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BDATA: DECKRD_DATA_DIR"

    Describe "Given: XDG_DATA_HOME=/tmp/xdg"
      Before "export PROJECT_ROOT=/tmp/proj; export XDG_DATA_HOME=/tmp/xdg; unset DECKRD_DATA_DIR; bootstrap_init"

      It "[Normal] T-LIB-BDATA-01: it is XDG_DATA_HOME/deckrd"
        When call echo "$DECKRD_DATA_DIR"
        The output should equal "/tmp/xdg/deckrd"
      End

      It "[Normal] T-LIB-BDATA-02: the relation to XDG_DATA_HOME holds"
        When call test "$DECKRD_DATA_DIR" = "${XDG_DATA_HOME}/deckrd"
        The status should equal 0
      End

      It "[Normal] T-LIB-BDATA-03: it is exported per export -p"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_DATA_DIR=" && echo ok'
        The output should equal "ok"
      End
    End

    Describe "Given: XDG_DATA_HOME unset, HOME=/tmp/home"
      Before "export PROJECT_ROOT=/tmp/proj; unset XDG_DATA_HOME; export HOME=/tmp/home; unset DECKRD_DATA_DIR; bootstrap_init"

      It "[Normal] T-LIB-BDATA-04: it is HOME/.local/share/deckrd"
        When call echo "$DECKRD_DATA_DIR"
        The output should equal "/tmp/home/.local/share/deckrd"
      End

      It "[Normal] T-LIB-BDATA-05: the relation to HOME holds"
        When call test "$DECKRD_DATA_DIR" = "${HOME}/.local/share/deckrd"
        The status should equal 0
      End

      It "[Normal] T-LIB-BDATA-06: XDG_DATA_HOME stays unset (no side effects)"
        # shellcheck disable=SC2016
        When call bash -c '[[ -z "${XDG_DATA_HOME+x}" ]] && echo ok'
        The output should equal "ok"
      End
    End

    Describe "Given: DECKRD_DATA_DIR=/tmp/mydata is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_DATA_DIR=/tmp/mydata; bootstrap_init"

      It "[Normal] T-LIB-BDATA-07: the preset value is kept"
        When call echo "$DECKRD_DATA_DIR"
        The output should equal "/tmp/mydata"
      End
    End

    Describe "Given: XDG_DATA_HOME='' (empty string), HOME=/tmp/home"
      Before "export PROJECT_ROOT=/tmp/proj; export XDG_DATA_HOME=''; export HOME=/tmp/home; unset DECKRD_DATA_DIR; bootstrap_init"

      It "[Edge] T-LIB-BDATA-08: falls back to HOME/.local/share/deckrd"
        When call echo "$DECKRD_DATA_DIR"
        The output should equal "/tmp/home/.local/share/deckrd"
      End
    End

    Describe "Given: XDG_DATA_HOME is a path with spaces"
      Before "export PROJECT_ROOT=/tmp/proj; export XDG_DATA_HOME='/tmp/my xdg'; unset DECKRD_DATA_DIR; bootstrap_init"

      It "[Edge] T-LIB-BDATA-09: the path is joined correctly"
        When call echo "$DECKRD_DATA_DIR"
        The output should equal "/tmp/my xdg/deckrd"
      End
    End

    Describe "Given: HOME is a path with spaces (XDG unset)"
      Before "export PROJECT_ROOT=/tmp/proj; unset XDG_DATA_HOME; export HOME='/tmp/my home'; unset DECKRD_DATA_DIR; bootstrap_init"

      It "[Edge] T-LIB-BDATA-10: the path is joined correctly"
        When call echo "$DECKRD_DATA_DIR"
        The output should equal "/tmp/my home/.local/share/deckrd"
      End
    End

    Describe "Given: PROJECT_ROOT=/tmp/other, DECKRD_ROOT=/tmp/deckrd (checks independence)"
      Before "export PROJECT_ROOT=/tmp/other; export DECKRD_ROOT=/tmp/deckrd; export XDG_DATA_HOME=/tmp/xdg; unset DECKRD_DATA_DIR; bootstrap_init"

      It "[Edge] T-LIB-BDATA-11: it is based on XDG_DATA_HOME, independent of PROJECT_ROOT/DECKRD_ROOT"
        When call echo "$DECKRD_DATA_DIR"
        The output should equal "/tmp/xdg/deckrd"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_LOCAL_DATA                                                  #
  #  Depends on: PROJECT_ROOT only (not DECKRD_ROOT)                   #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BLOCD: DECKRD_LOCAL_DATA"

    Describe "Given: PROJECT_ROOT=/tmp/proj, DECKRD_LOCAL_DATA unset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_LOCAL_DATA; bootstrap_init"

      It "[Normal] T-LIB-BLOCD-01: it is PROJECT_ROOT/.local/deckrd"
        When call echo "$DECKRD_LOCAL_DATA"
        The output should equal "/tmp/proj/.local/deckrd"
      End

      It "[Normal] T-LIB-BLOCD-02: the relation to PROJECT_ROOT holds"
        When call test "$DECKRD_LOCAL_DATA" = "${PROJECT_ROOT}/.local/deckrd"
        The status should equal 0
      End

      It "[Normal] T-LIB-BLOCD-03: it is exported per export -p"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LOCAL_DATA=" && echo ok'
        The output should equal "ok"
      End
    End

    Describe "Given: DECKRD_LOCAL_DATA=/tmp/localdata is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_LOCAL_DATA=/tmp/localdata; bootstrap_init"

      It "[Normal] T-LIB-BLOCD-04: the preset value is kept"
        When call echo "$DECKRD_LOCAL_DATA"
        The output should equal "/tmp/localdata"
      End
    End

    Describe "Given: PROJECT_ROOT is a path with spaces"
      Before "export PROJECT_ROOT='/tmp/my project'; unset DECKRD_LOCAL_DATA; bootstrap_init"

      It "[Edge] T-LIB-BLOCD-05: the path is joined correctly"
        When call echo "$DECKRD_LOCAL_DATA"
        The output should equal "/tmp/my project/.local/deckrd"
      End
    End

    Describe "Given: DECKRD_ROOT=/tmp/other is set (independent of PROJECT_ROOT)"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/other; unset DECKRD_LOCAL_DATA; bootstrap_init"

      It "[Edge] T-LIB-BLOCD-06: it is based on PROJECT_ROOT, independent of DECKRD_ROOT"
        When call echo "$DECKRD_LOCAL_DATA"
        The output should equal "/tmp/proj/.local/deckrd"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_LOCAL_WORKSPACES                                           #
  #  Depends on: DECKRD_LOCAL_DATA only (not DECKRD_ROOT)              #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BLOCW: DECKRD_LOCAL_WORKSPACES"

    Describe "Given: PROJECT_ROOT=/tmp/proj, DECKRD_LOCAL_WORKSPACES unset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_LOCAL_DATA; unset DECKRD_LOCAL_WORKSPACES; bootstrap_init"

      It "[Normal] T-LIB-BLOCW-01: it is DECKRD_LOCAL_DATA/workspaces"
        When call echo "$DECKRD_LOCAL_WORKSPACES"
        The output should equal "/tmp/proj/.local/deckrd/workspaces"
      End

      It "[Normal] T-LIB-BLOCW-02: the relation to DECKRD_LOCAL_DATA holds"
        When call test "$DECKRD_LOCAL_WORKSPACES" = "${DECKRD_LOCAL_DATA}/workspaces"
        The status should equal 0
      End

      It "[Normal] T-LIB-BLOCW-03: it is exported per export -p"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LOCAL_WORKSPACES=" && echo ok'
        The output should equal "ok"
      End
    End

    Describe "Given: DECKRD_LOCAL_WORKSPACES=/tmp/myws is preset (the preset value is ignored)"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_LOCAL_DATA; export DECKRD_LOCAL_WORKSPACES=/tmp/myws; bootstrap_init"

      It "[Normal] T-LIB-BLOCW-04: the preset value is ignored and it is DECKRD_LOCAL_DATA/workspaces"
        When call echo "$DECKRD_LOCAL_WORKSPACES"
        The output should equal "/tmp/proj/.local/deckrd/workspaces"
      End
    End

    Describe "Given: DECKRD_LOCAL_WORKSPACES='' (empty string) is preset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_LOCAL_DATA; export DECKRD_LOCAL_WORKSPACES=''; bootstrap_init"

      It "[Edge] T-LIB-BLOCW-05: an empty preset is also ignored and it is DECKRD_LOCAL_DATA/workspaces"
        When call echo "$DECKRD_LOCAL_WORKSPACES"
        The output should equal "/tmp/proj/.local/deckrd/workspaces"
      End
    End

    Describe "Given: PROJECT_ROOT is a path with spaces"
      Before "export PROJECT_ROOT='/tmp/my project'; unset DECKRD_LOCAL_DATA; unset DECKRD_LOCAL_WORKSPACES; bootstrap_init"

      It "[Edge] T-LIB-BLOCW-06: the path is joined correctly"
        When call echo "$DECKRD_LOCAL_WORKSPACES"
        The output should equal "/tmp/my project/.local/deckrd/workspaces"
      End
    End

    Describe "Given: DECKRD_ROOT=/tmp/other is set (independent of DECKRD_LOCAL_DATA)"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/other; unset DECKRD_LOCAL_DATA; unset DECKRD_LOCAL_WORKSPACES; bootstrap_init"

      It "[Edge] T-LIB-BLOCW-07: it is based on DECKRD_LOCAL_DATA, independent of DECKRD_ROOT"
        When call echo "$DECKRD_LOCAL_WORKSPACES"
        The output should equal "/tmp/proj/.local/deckrd/workspaces"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_LOCAL_TEMP                                                 #
  #  Depends on: DECKRD_LOCAL_DATA only (not DECKRD_ROOT)              #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BLOCT: DECKRD_LOCAL_TEMP"

    Describe "Given: PROJECT_ROOT=/tmp/proj, DECKRD_LOCAL_TEMP unset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_LOCAL_DATA; unset DECKRD_LOCAL_TEMP; bootstrap_init"

      It "[Normal] T-LIB-BLOCT-01: it is DECKRD_LOCAL_DATA/temp"
        When call echo "$DECKRD_LOCAL_TEMP"
        The output should equal "/tmp/proj/.local/deckrd/temp"
      End

      It "[Normal] T-LIB-BLOCT-02: the relation to DECKRD_LOCAL_DATA holds"
        When call test "$DECKRD_LOCAL_TEMP" = "${DECKRD_LOCAL_DATA}/temp"
        The status should equal 0
      End

      It "[Normal] T-LIB-BLOCT-03: it is exported per export -p"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LOCAL_TEMP=" && echo ok'
        The output should equal "ok"
      End
    End

    Describe "Given: DECKRD_LOCAL_TEMP=/tmp/mytmp is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_LOCAL_TEMP=/tmp/mytmp; bootstrap_init"

      It "[Normal] T-LIB-BLOCT-04: the preset value is kept"
        When call echo "$DECKRD_LOCAL_TEMP"
        The output should equal "/tmp/mytmp"
      End
    End

    Describe "Given: DECKRD_LOCAL_TEMP='' (empty string) is preset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_LOCAL_DATA; export DECKRD_LOCAL_TEMP=''; bootstrap_init"

      It "[Edge] T-LIB-BLOCT-05: an empty string falls back to the default value"
        When call echo "$DECKRD_LOCAL_TEMP"
        The output should equal "/tmp/proj/.local/deckrd/temp"
      End
    End

    Describe "Given: PROJECT_ROOT is a path with spaces"
      Before "export PROJECT_ROOT='/tmp/my project'; unset DECKRD_LOCAL_DATA; unset DECKRD_LOCAL_TEMP; bootstrap_init"

      It "[Edge] T-LIB-BLOCT-06: the path is joined correctly"
        When call echo "$DECKRD_LOCAL_TEMP"
        The output should equal "/tmp/my project/.local/deckrd/temp"
      End
    End

    Describe "Given: DECKRD_ROOT=/tmp/other is set (independent of DECKRD_LOCAL_DATA)"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/other; unset DECKRD_LOCAL_DATA; unset DECKRD_LOCAL_TEMP; bootstrap_init"

      It "[Edge] T-LIB-BLOCT-07: it is based on DECKRD_LOCAL_DATA, independent of DECKRD_ROOT"
        When call echo "$DECKRD_LOCAL_TEMP"
        The output should equal "/tmp/proj/.local/deckrd/temp"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  DECKRD_DOCS_DIR                                                    #
  #  Depends on: PROJECT_ROOT only (not DECKRD_ROOT)                   #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BDOCS: DECKRD_DOCS_DIR"

    Describe "Given: PROJECT_ROOT=/tmp/proj, DECKRD_DOCS and DECKRD_DOCS_DIR unset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS DECKRD_DOCS_DIR; bootstrap_init"

      It "[Normal] T-LIB-BDOCS-01: it is PROJECT_ROOT/docs/.deckrd"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/tmp/proj/docs/.deckrd"
      End

      It "[Normal] T-LIB-BDOCS-02: the relation to PROJECT_ROOT holds"
        When call test "$DECKRD_DOCS_DIR" = "${PROJECT_ROOT}/docs/.deckrd"
        The status should equal 0
      End

      It "[Normal] T-LIB-BDOCS-03: it is exported per export -p"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_DOCS_DIR=" && echo ok'
        The output should equal "ok"
      End
    End

    Describe "Given: DECKRD_DOCS_DIR=/tmp/docs is preset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS; export DECKRD_DOCS_DIR=/tmp/docs; bootstrap_init"

      It "[Normal] T-LIB-BDOCS-04: the preset value is kept"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/tmp/docs"
      End
    End

    Describe "Given: DECKRD_DOCS=/tmp/override and DECKRD_DOCS_DIR=/tmp/docs are both preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_DOCS=/tmp/override DECKRD_DOCS_DIR=/tmp/docs; bootstrap_init"

      It "[Normal] T-LIB-BDOCS-07: DECKRD_DOCS takes precedence"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/tmp/override"
      End
    End

    Describe "Given: DECKRD_DOCS is empty and DECKRD_DOCS_DIR=/tmp/docs is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_DOCS='' DECKRD_DOCS_DIR=/tmp/docs; bootstrap_init"

      It "[Edge] T-LIB-BDOCS-08: DECKRD_DOCS_DIR is kept"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/tmp/docs"
      End
    End

    Describe "Given: only DECKRD_DOCS=/tmp/override is preset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS_DIR; export DECKRD_DOCS=/tmp/override; bootstrap_init"

      It "[Normal] T-LIB-BDOCS-09: it is used and DECKRD_DOCS_DIR is exported with it"
        When call bash -c 'export -p | grep "^declare -x DECKRD_DOCS_DIR="'
        The output should equal 'declare -x DECKRD_DOCS_DIR="/tmp/override"'
      End
    End

    Describe "Given: PROJECT_ROOT is a path with spaces"
      Before "export PROJECT_ROOT='/tmp/my project'; unset DECKRD_DOCS DECKRD_DOCS_DIR; bootstrap_init"

      It "[Edge] T-LIB-BDOCS-05: the path is joined correctly"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/tmp/my project/docs/.deckrd"
      End
    End

    Describe "Given: DECKRD_ROOT=/tmp/other is set (independent of PROJECT_ROOT)"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/other; unset DECKRD_DOCS DECKRD_DOCS_DIR; bootstrap_init"

      It "[Edge] T-LIB-BDOCS-06: it is based on PROJECT_ROOT, independent of DECKRD_ROOT"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/tmp/proj/docs/.deckrd"
      End
    End

    Describe "Given: DECKRD_DOCS is a relative path"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS_DIR; export DECKRD_DOCS=my/docs; bootstrap_init"

      It "[Normal] T-LIB-BDOCS-10: it is anchored at PROJECT_ROOT"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/tmp/proj/my/docs"
      End
    End

    Describe "Given: only a relative DECKRD_DOCS_DIR is preset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS; export DECKRD_DOCS_DIR=other/docs; bootstrap_init"

      It "[Normal] T-LIB-BDOCS-11: it is anchored at PROJECT_ROOT"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/tmp/proj/other/docs"
      End
    End

    Describe "Given: DECKRD_DOCS is a POSIX absolute path"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS_DIR; export DECKRD_DOCS=/abs/docs; bootstrap_init"

      It "[Edge] T-LIB-BDOCS-12: it is kept as is"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/abs/docs"
      End
    End

    Describe "Given: DECKRD_DOCS is a Windows path with a forward slash"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS_DIR; export DECKRD_DOCS=C:/abs/docs; bootstrap_init"

      It "[Edge] T-LIB-BDOCS-13: it is kept as is"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "C:/abs/docs"
      End
    End

    Describe "Given: DECKRD_DOCS is a Windows path with a backslash"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS_DIR; export DECKRD_DOCS='C:\abs\docs'; bootstrap_init"

      It "[Edge] T-LIB-BDOCS-14: it is kept as is"
        When call printf '%s' "$DECKRD_DOCS_DIR"
        The output should equal 'C:\abs\docs'
      End
    End

    Describe "Given: DECKRD_DOCS is a UNC path written with backslashes"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS_DIR; export DECKRD_DOCS='\\server\share\docs'; bootstrap_init"

      It "[Edge] T-LIB-BDOCS-15: it is kept as is"
        When call printf '%s' "$DECKRD_DOCS_DIR"
        The output should equal '\server\share\docs'
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  PROJECT_ROOT: relative values                                      #
  # ------------------------------------------------------------------ #

  # bootstrap_init makes a relative PROJECT_ROOT absolute, so callers never prefix it twice.
  Describe "T-LIB-BPRA: relative PROJECT_ROOT"
    # @description sources the library in a new shell and prints the resulting PROJECT_ROOT
    # @arg $1 string PROJECT_ROOT given to the library
    _print_project_root() {
      PROJECT_ROOT="$1" bash -c '. "$1" --no-finalize && printf "%s" "$PROJECT_ROOT"' _ "$SCRIPT"
    }

    # @description _print_project_root run from another directory
    # @arg $1 string Current directory
    # @arg $2 string PROJECT_ROOT given to the library
    _print_project_root_in() {
      (cd "$1" && _print_project_root "$2")
    }

    It "[Edge] T-LIB-BPRA-01: a POSIX absolute path -> kept as is"
      When call _print_project_root '/rdd/proj'
      The output should equal "/rdd/proj"
    End

    It "[Edge] T-LIB-BPRA-02: a Windows path with a forward slash -> kept as is"
      When call _print_project_root 'C:/rdd/proj'
      The output should equal "C:/rdd/proj"
    End

    It "[Edge] T-LIB-BPRA-03: a Windows path with a backslash -> kept as is"
      When call _print_project_root 'C:\rdd\proj'
      The output should equal "C:\rdd\proj"
    End

    It "[Edge] T-LIB-BPRA-04: a value starting with a backslash -> kept as is"
      When call _print_project_root '\\server\share'
      The output should equal '\\server\share'
    End

    It "[Normal] T-LIB-BPRA-05: a relative name -> anchored at the current directory"
      When call _print_project_root 'proj'
      The output should equal "${PWD}/proj"
    End

    It "[Normal] T-LIB-BPRA-06: . -> the current directory"
      When call _print_project_root '.'
      The output should equal "${PWD}"
    End

    It "[Edge] T-LIB-BPRA-07: a leading ./ -> dropped"
      When call _print_project_root './proj'
      The output should equal "${PWD}/proj"
    End

    It "[Edge] T-LIB-BPRA-08: a relative name in the filesystem root -> a single leading slash"
      When call _print_project_root_in / 'proj'
      The output should equal "/proj"
    End

    It "[Error] T-LIB-BPRA-09: a readonly relative name -> source returns 1 with the mismatch on stderr only"
      When run bash -c 'readonly PROJECT_ROOT=proj; . "$1" || echo "status=$?"' _ "$SCRIPT"
      The output should equal "status=1"
      The stderr should equal "bootstrap.lib.sh: PROJECT_ROOT: readonly variable (proj, expected ${PWD}/proj)"
    End

    It "[Error] T-LIB-BPRA-10: a readonly . -> bootstrap_init returns 1 and the value is kept"
      When run bash -c '. "$1" --no-finalize && PROJECT_ROOT=. && readonly PROJECT_ROOT && { bootstrap_init || echo "status=$? root=$PROJECT_ROOT"; }' _ "$SCRIPT"
      The output should equal "status=1 root=."
      The stderr should equal "bootstrap.lib.sh: PROJECT_ROOT: readonly variable (., expected ${PWD})"
    End

    It "[Edge] T-LIB-BPRA-11: a readonly absolute path -> source succeeds and keeps it"
      When run bash -c 'readonly PROJECT_ROOT=/rdd/proj; . "$1" && printf "%s" "$PROJECT_ROOT"' _ "$SCRIPT"
      The status should equal 0
      The output should equal "/rdd/proj"
      The stderr should equal ""
    End

    It "[Error] T-LIB-BPRA-12: a readonly empty value -> source returns 1 with the mismatch on stderr only"
      When run bash -c 'cd / && unset PROJECT_ROOT && readonly PROJECT_ROOT= && { . "$1" || echo "status=$?"; }' _ "$SCRIPT"
      The output should equal "status=1"
      The stderr should equal "bootstrap.lib.sh: PROJECT_ROOT: readonly variable (, expected /)"
    End

    It "[Error] T-LIB-BPRA-13: a readonly declared but unset name -> source returns 1 with the mismatch on stderr only"
      When run bash -c 'cd / && unset PROJECT_ROOT && readonly PROJECT_ROOT && { . "$1" || echo "status=$?"; }' _ "$SCRIPT"
      The output should equal "status=1"
      The stderr should equal "bootstrap.lib.sh: PROJECT_ROOT: readonly variable (, expected /)"
    End
  End

  # ------------------------------------------------------------------ #
  #  resolve_deckrd_docs_dir                                            #
  # ------------------------------------------------------------------ #

  # The single place that holds the docs directory resolution order, callable after sourcing.
  Describe "T-LIB-BRDD: resolve_deckrd_docs_dir"

    Describe "Given: DECKRD_DOCS is changed after bootstrap_init"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS DECKRD_DOCS_DIR; bootstrap_init; export DECKRD_DOCS=late/docs"
      After "unset DECKRD_DOCS"

      It "[Normal] T-LIB-BRDD-01: it prints the anchored DECKRD_DOCS"
        When call resolve_deckrd_docs_dir
        The output should equal "/tmp/proj/late/docs"
      End
    End

    Describe "Given: DECKRD_DOCS starts with an unexpanded ~"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS DECKRD_DOCS_DIR; bootstrap_init; export DECKRD_DOCS='~/notes'"
      After "unset DECKRD_DOCS"

      It "[Error] T-LIB-BRDD-02: status 1, an error on stderr and nothing on stdout"
        When call resolve_deckrd_docs_dir
        The status should equal 1
        The stderr should equal 'Error: the docs directory starts with an unexpanded ~: ~/notes'
        The output should equal ""
      End
    End

    Describe "Given: only DECKRD_DOCS_DIR starts with an unexpanded ~"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS DECKRD_DOCS_DIR; bootstrap_init; export DECKRD_DOCS_DIR='~/notes'"

      It "[Error] T-LIB-BRDD-03: status 1, an error on stderr and nothing on stdout"
        When call resolve_deckrd_docs_dir
        The status should equal 1
        The stderr should equal 'Error: the docs directory starts with an unexpanded ~: ~/notes'
        The output should equal ""
      End
    End

    Describe "Given: DECKRD_DOCS has a ~ after the first character"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS DECKRD_DOCS_DIR; bootstrap_init; export DECKRD_DOCS='my/~notes~'"
      After "unset DECKRD_DOCS"

      It "[Edge] T-LIB-BRDD-04: it is accepted and anchored at PROJECT_ROOT"
        When call resolve_deckrd_docs_dir
        The status should equal 0
        The output should equal "/tmp/proj/my/~notes~"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  SYMBOL - spec: ^[a-z][a-z_-]*$ (lowercase first character)        #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BSYM: SYMBOL"

    Describe "Given: SYMBOL unset"
      Before "export PROJECT_ROOT=/tmp/proj; unset SYMBOL; bootstrap_init"

      It "[Normal] T-LIB-BSYM-01: the default value [a-z][a-z_-]* is set"
        When call echo "$SYMBOL"
        The output should equal '[a-z][a-z_-]*'
      End

      It "[Normal] T-LIB-BSYM-02: contains the regex pattern character ["
        # shellcheck disable=SC2016
        When call bash -c '[[ "$SYMBOL" == *"["* ]] && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BSYM-03: it is exported per export -p"
        When call bash -c 'export -p | grep -q "^declare -x SYMBOL=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BSYM-04: lowercase-only 'abc' matches"
        When call bash -c '[[ "abc" =~ ^'"$SYMBOL"'$ ]] && echo ok'
        The status should equal 0
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BSYM-05: 'abc-def_ghi' matches"
        When call bash -c '[[ "abc-def_ghi" =~ ^'"$SYMBOL"'$ ]] && echo ok'
        The status should equal 0
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BSYM-06: uppercase 'ABC' does not match"
        When call bash -c '[[ ! "ABC" =~ ^'"$SYMBOL"'$ ]] && echo ok'
        The status should equal 0
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BSYM-07: 'abc123' with digits does not match"
        When call bash -c '[[ ! "abc123" =~ ^'"$SYMBOL"'$ ]] && echo ok'
        The status should equal 0
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BSYM-08: mixed uppercase and digits 'Abc-1' does not match"
        When call bash -c '[[ ! "Abc-1" =~ ^'"$SYMBOL"'$ ]] && echo ok'
        The status should equal 0
        The output should equal "ok"
      End

      It "[Edge] T-LIB-BSYM-09: empty string '' does not match"
        When call bash -c '[[ ! "" =~ ^'"$SYMBOL"'$ ]] && echo ok'
        The status should equal 0
        The output should equal "ok"
      End

      It "[Edge] T-LIB-BSYM-10: leading hyphen '-abc' does not match (the first character must be lowercase)"
        When call bash -c '[[ ! "-abc" =~ ^'"$SYMBOL"'$ ]] && echo ok'
        The status should equal 0
        The output should equal "ok"
      End

      It "[Edge] T-LIB-BSYM-11: leading underscore '_abc' does not match (the first character must be lowercase)"
        When call bash -c '[[ ! "_abc" =~ ^'"$SYMBOL"'$ ]] && echo ok'
        The status should equal 0
        The output should equal "ok"
      End

      It "[Edge] T-LIB-BSYM-12: single lowercase character 'a' matches"
        When call bash -c '[[ "a" =~ ^'"$SYMBOL"'$ ]] && echo ok'
        The status should equal 0
        The output should equal "ok"
      End
    End

    Describe "Given: SYMBOL=custom_pattern is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export SYMBOL=custom_pattern; bootstrap_init"

      It "[Normal] T-LIB-BSYM-13: the preset value is kept"
        When call echo "$SYMBOL"
        The output should equal "custom_pattern"
      End
    End
  End

End
