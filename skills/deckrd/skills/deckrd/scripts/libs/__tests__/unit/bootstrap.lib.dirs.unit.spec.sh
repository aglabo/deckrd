#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/bootstrap.lib.dirs.unit.spec.sh
# @(#) : ShellSpec unit tests for bootstrap.lib.sh - directory variables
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

    Describe "Given: SKILL_ROOT unset, DECKRD_ROOT=/tmp/custom is preset"
      Before "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; export DECKRD_ROOT=/tmp/custom; bootstrap_init"

      It "[Normal] T-LIB-BSKR-07: SKILL_ROOT is not derived from DECKRD_ROOT and stays the computed value"
        When call echo "$SKILL_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
      End
    End

    Describe "Given: CDPATH is set and sourcing uses a relative path"
      It "[Edge] T-LIB-BSKR-08: SKILL_ROOT is a one-line path without cd output"
        When run bash -c "unset SKILL_ROOT DECKRD_ROOT; export PROJECT_ROOT=/tmp/proj; cd \"${_RUNTIME_LIBS_DIR}/../..\" || exit 1; export CDPATH=\"\$PWD\"; . scripts/libs/bootstrap.lib.sh && bootstrap || exit 1; printf '%s' \"\$SKILL_ROOT\""
        The status should equal 0
        The lines of output should equal 1
        The output should end with "/skills/deckrd/skills/deckrd"
      End
    End

    Describe "Given: SKILL_ROOT equal to the computed value is preset as readonly"
      It "[Edge] T-LIB-BSKR-09: bootstrap succeeds, SKILL_ROOT does not change and is not passed to the child process"
        When run bash -c "unset DECKRD_ROOT; export PROJECT_ROOT=/tmp/proj; readonly SKILL_ROOT=\"\$(cd \"${_RUNTIME_LIBS_DIR}/../..\" && pwd)\"; EXPECTED=\"\$SKILL_ROOT\"; . \"$SCRIPT\" && bootstrap || exit 1; [[ \"\$SKILL_ROOT\" == \"\$EXPECTED\" ]] || exit 2; bash -c 'printf \"%s\" \"\${SKILL_ROOT-unset}\"'"
        The status should equal 0
        The output should equal "unset"
        The stderr should equal ""
      End
    End

    Describe "Given: SKILL_ROOT=/tmp/other differing from the computed value is preset as readonly"
      It "[Error] T-LIB-BSKR-10: bootstrap fails and stderr contains readonly"
        When run bash -c "unset DECKRD_ROOT; export PROJECT_ROOT=/tmp/proj; readonly SKILL_ROOT=/tmp/other; . \"$SCRIPT\" && bootstrap"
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

    Describe "Given: DECKRD_ROOT=/tmp/custom is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/custom; bootstrap_init"

      It "[Normal] T-LIB-BROOT-03: the preset value is kept"
        When call echo "$DECKRD_ROOT"
        The output should equal "/tmp/custom"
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
        When run bash -c "export PROJECT_ROOT=/tmp/proj DECKRD_ROOT=/tmp/custom; . \"$SCRIPT\" && bootstrap || exit 1; bash -c 'printf \"%s\" \"\${DECKRD_ROOT-unset}\"'"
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
    End

    Describe "Given: DECKRD_ROOT is a path with spaces"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT='/tmp/my deckrd'; unset DECKRD_ASSETS_DIR; bootstrap_init"

      It "[Edge] T-LIB-BASSET-03: the path is joined correctly"
        When call echo "$DECKRD_ASSETS_DIR"
        The output should equal "/tmp/my deckrd/assets"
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
    End

    Describe "Given: XDG_DATA_HOME unset, HOME=/tmp/home"
      Before "export PROJECT_ROOT=/tmp/proj; unset XDG_DATA_HOME; export HOME=/tmp/home; unset DECKRD_DATA_DIR; bootstrap_init"

      It "[Normal] T-LIB-BDATA-04: it is HOME/.local/share/deckrd"
        When call echo "$DECKRD_DATA_DIR"
        The output should equal "/tmp/home/.local/share/deckrd"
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

    Describe "Given: DECKRD_DATA_DIR='' (empty string) is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export XDG_DATA_HOME=/tmp/xdg; export DECKRD_DATA_DIR=''; bootstrap_init"

      It "[Edge] T-LIB-BDATA-12: an empty string falls back to the default value"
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

    Describe "Given: DECKRD_LOCAL_DATA='' (empty string) is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_LOCAL_DATA=''; bootstrap_init"

      It "[Edge] T-LIB-BLOCD-07: an empty string falls back to the default value"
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
    End

    Describe "Given: DECKRD_LOCAL_WORKSPACES=/tmp/myws is preset (the preset value is ignored)"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_LOCAL_DATA; export DECKRD_LOCAL_WORKSPACES=/tmp/myws; bootstrap_init"

      It "[Normal] T-LIB-BLOCW-04: the preset value is ignored and it is DECKRD_LOCAL_DATA/workspaces"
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
  End
End
