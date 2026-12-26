#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/bootstrap.lib.finalize.unit.spec.sh
# @(#) : ShellSpec unit tests for bootstrap.lib.sh - exports, side effects, finalize and idempotency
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

# Bootstrap with no-finalize so variables remain writable in this spec
# process. Before blocks call bootstrap_init with fixed dependencies to re-set
# variables under test. bootstrap_finalize is NOT called globally so that
# "When call" can inspect mutable variable values.
# shellcheck disable=SC1090
. "$SCRIPT"
bootstrap --no-finalize

Describe "bootstrap.lib.sh"
  # ------------------------------------------------------------------ #
  #  export check - confirm actual export via export -p                #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BEXP: export checks"

    Describe "Given: an exported SYMBOL is inherited"
      Before "export PROJECT_ROOT=/tmp/proj; export SYMBOL=custom_pattern; bootstrap_init"

      It "[Normal] T-LIB-BEXP-09: SYMBOL is not exported"
        When call bash -c 'export -p | grep -q "^declare -x SYMBOL=" && echo found || echo not-found'
        The output should equal "not-found"
      End
    End

    Describe "Given: bootstrap_init is called with PROJECT_ROOT=/tmp/proj"
      Before "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_LIB_DIR DECKRD_DATA_DIR DECKRD_LOCAL_DATA DECKRD_LOCAL_WORKSPACES DECKRD_LOCAL_TEMP DECKRD_DOCS_DIR SYMBOL; bootstrap_init"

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

      It "[Normal] T-LIB-BEXP-10: DECKRD_LOCAL_WORKSPACES is exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LOCAL_WORKSPACES=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BEXP-11: DECKRD_LOCAL_TEMP is exported"
        When call bash -c 'export -p | grep -q "^declare -x DECKRD_LOCAL_TEMP=" && echo ok'
        The output should equal "ok"
      End

      It "[Normal] T-LIB-BEXP-21: MODULE_SYMBOL is exported"
        When call bash -c 'export -p | grep -q "^declare -x MODULE_SYMBOL=" && echo ok'
        The output should equal "ok"
      End
    End

    It "[Normal] T-LIB-BEXP-01: a PROJECT_ROOT the caller did not export is exported"
      When run env -u PROJECT_ROOT bash -c 'PROJECT_ROOT=/tmp/proj; . "$1" && bootstrap || exit 1; bash -c '\''printf "%s" "${PROJECT_ROOT-unset}"'\' _ "$SCRIPT"
      The status should equal 0
      The output should equal "/tmp/proj"
    End

    It "[Normal] T-LIB-BEXP-22: exported SCRIPTS, ASSETS and LIB overrides are passed to the child process"
      When run env PROJECT_ROOT=/tmp/proj DECKRD_SCRIPTS_DIR=/tmp/s DECKRD_ASSETS_DIR=/tmp/a DECKRD_LIB_DIR=/tmp/l bash -c '. "$1" && bootstrap || exit 1; bash -c '\''printf "%s:%s:%s" "${DECKRD_SCRIPTS_DIR-unset}" "${DECKRD_ASSETS_DIR-unset}" "${DECKRD_LIB_DIR-unset}"'\' _ "$SCRIPT"
      The status should equal 0
      The output should equal "/tmp/s:/tmp/a:/tmp/l"
    End

    It "[Edge] T-LIB-BEXP-13: SKILL_ROOT exported from the parent is not passed to the child process"
      When run bash -c "export PROJECT_ROOT=/tmp/proj SKILL_ROOT=/tmp/other; . \"$SCRIPT\" && bootstrap || exit 1; bash -c 'printf \"%s\" \"\${SKILL_ROOT-unset}\"'"
      The output should equal "unset"
    End

    It "[Error] T-LIB-BEXP-14: an empty SKILL_ROOT exported from the parent is not passed to the child process"
      When run bash -c "export PROJECT_ROOT=/tmp/proj SKILL_ROOT=''; . \"$SCRIPT\" && bootstrap || exit 1; bash -c 'printf \"%s\" \"\${SKILL_ROOT-unset}\"'"
      The output should equal "unset"
    End

    It "[Edge] T-LIB-BEXP-15: the computed values of the 4 skill-dependent variables are not passed to the child process"
      When run bash -c "unset DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; bash -c 'printf \"%s:%s:%s:%s\" \"\${DECKRD_ROOT-unset}\" \"\${DECKRD_SCRIPTS_DIR-unset}\" \"\${DECKRD_ASSETS_DIR-unset}\" \"\${DECKRD_LIB_DIR-unset}\"'"
      The status should equal 0
      The output should equal "unset:unset:unset:unset"
    End

    It "[Edge] T-LIB-BEXP-19: the 4 skill-dependent variables exported as empty strings from the parent get default values in the parent"
      When run bash -c "export PROJECT_ROOT=/tmp/proj DECKRD_ROOT='' DECKRD_SCRIPTS_DIR='' DECKRD_ASSETS_DIR='' DECKRD_LIB_DIR=''; . \"$SCRIPT\" && bootstrap || exit 1; [ -n \"\$SKILL_ROOT\" ] && [ \"\$DECKRD_ROOT\" = \"\$SKILL_ROOT\" ] && r=skill-root || r=\"\$DECKRD_ROOT\"; printf \"%s:%s:%s:%s\" \"\$r\" \"\${DECKRD_SCRIPTS_DIR#\"\$DECKRD_ROOT\"}\" \"\${DECKRD_ASSETS_DIR#\"\$DECKRD_ROOT\"}\" \"\${DECKRD_LIB_DIR#\"\$DECKRD_ROOT\"}\""
      The status should equal 0
      The output should equal "skill-root:/scripts:/assets:/scripts/libs"
    End

    It "[Edge] T-LIB-BEXP-20: the 4 skill-dependent variables exported as empty strings from the parent lose the export attribute in the parent"
      When run bash -c "export PROJECT_ROOT=/tmp/proj DECKRD_ROOT='' DECKRD_SCRIPTS_DIR='' DECKRD_ASSETS_DIR='' DECKRD_LIB_DIR=''; . \"$SCRIPT\" && bootstrap || exit 1; o=''; for v in DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR; do a=\$(declare -p \"\$v\") || exit 1; a=\${a#declare -}; a=\${a%% *}; case \$a in *x*) a=x ;; *) a=no-x ;; esac; o=\${o:+\$o:}\$a; done; printf \"%s\" \"\$o\""
      The status should equal 0
      The output should equal "no-x:no-x:no-x:no-x"
    End

    Describe "Given: bdd-coder scripts/libs is a copy of deckrd scripts/libs"
      It "[Edge] T-LIB-BEXP-16: when a child of a parent that sourced deckrd sources the bdd-coder side, DECKRD_ROOT is bdd-coder"
        When run bash -c "unset DECKRD_ROOT DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; bash -c '. \"${_CODER_SCRIPT}\" && bootstrap || exit 1; printf \"%s\" \"\$DECKRD_ROOT\"'"
        The status should equal 0
        The output should end with "/skills/bdd-coder/skills/bdd-coder"
      End

      It "[Edge] T-LIB-BEXP-18: even if the parent exports an empty DECKRD_ROOT and sources the deckrd side, DECKRD_ROOT is bdd-coder when a child sources the bdd-coder side"
        When run bash -c "unset DECKRD_SCRIPTS_DIR DECKRD_ASSETS_DIR DECKRD_LIB_DIR; export PROJECT_ROOT=/tmp/proj DECKRD_ROOT=''; . \"$SCRIPT\" && bootstrap || exit 1; bash -c '. \"${_CODER_SCRIPT}\" && bootstrap || exit 1; printf \"%s\" \"\$DECKRD_ROOT\"'"
        The status should equal 0
        The output should end with "/skills/bdd-coder/skills/bdd-coder"
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  bootstrap_finalize - readonly guarantee and idempotency           #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BFIN: bootstrap_finalize"

    It "[Normal] T-LIB-BFIN-01: PROJECT_ROOT is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( PROJECT_ROOT=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-03: DECKRD_ROOT is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( DECKRD_ROOT=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-04: DECKRD_SCRIPTS_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( DECKRD_SCRIPTS_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-12: DECKRD_ASSETS_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( DECKRD_ASSETS_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-05: DECKRD_LIB_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( DECKRD_LIB_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-06: DECKRD_DATA_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( DECKRD_DATA_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-07: DECKRD_LOCAL_DATA is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( DECKRD_LOCAL_DATA=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-11: DECKRD_LOCAL_WORKSPACES is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( DECKRD_LOCAL_WORKSPACES=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-13: DECKRD_LOCAL_TEMP is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( DECKRD_LOCAL_TEMP=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-08: DECKRD_DOCS_DIR is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( DECKRD_DOCS_DIR=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-09: SYMBOL is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( SYMBOL=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-14: SKILL_ROOT is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; . \"$SCRIPT\" && bootstrap || exit 1; ( SKILL_ROOT=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Normal] T-LIB-BFIN-17: MODULE_SYMBOL is readonly after finalize"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; ( MODULE_SYMBOL=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "readonly"
    End

    It "[Edge] T-LIB-BFIN-10: calling bootstrap_finalize twice is not an error"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; bootstrap_finalize && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  Idempotency: calling bootstrap_init twice                         #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BIDEM: Idempotency: bootstrap_init twice"

    It "[Normal] T-LIB-BIDEM-01: PROJECT_ROOT does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap --no-finalize; FIRST=\"\$PROJECT_ROOT\"; bootstrap_init; [[ \"\$PROJECT_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDEM-05: SKILL_ROOT does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; . \"$SCRIPT\" && bootstrap --no-finalize; FIRST=\"\$SKILL_ROOT\"; bootstrap_init; [[ -n \"\$FIRST\" && \"\$SKILL_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End
End
