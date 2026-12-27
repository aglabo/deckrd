#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/functional/bootstrap.lib.functional.spec.sh
# @(#) : ShellSpec functional tests for bootstrap.lib.sh
#        Preset and real asset tree, side effects on the shell environment.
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
  #  DECKRD_ASSETS_DIR: preserve preset value and real asset tree      #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BASSETF: DECKRD_ASSETS_DIR: preset value kept and real asset tree"

    It "[Normal] T-LIB-BASSETF-01: the preset value is kept"
      When run bash -c "export DECKRD_ASSETS_DIR=/tmp/custom-assets; . \"$SCRIPT\" && bootstrap && echo \"\$DECKRD_ASSETS_DIR\""
      The status should equal 0
      The output should equal "/tmp/custom-assets"
    End

    It "[Normal] T-LIB-BASSETF-02: the real default directory has prompts/ and templates/"
      When run bash -c "unset DECKRD_ASSETS_DIR; . \"$SCRIPT\" && bootstrap && [[ -d \"\$DECKRD_ASSETS_DIR\" && -d \"\${DECKRD_ASSETS_DIR}/prompts\" && -d \"\${DECKRD_ASSETS_DIR}/templates\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  Side effects: shell environment variables                         #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BENVF: Side effects: shell environment variables"

    It "[Normal] T-LIB-BENVF-01: PATH does not change"
      When run bash -c "before=\"\$PATH\"; . \"$SCRIPT\" && bootstrap; [[ \"\$PATH\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BENVF-02: IFS does not change"
      When run bash -c "before=\"\${IFS}\"; . \"$SCRIPT\" && bootstrap; [[ \"\${IFS}\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BENVF-03: PWD does not change"
      When run bash -c "before=\"\$PWD\"; . \"$SCRIPT\" && bootstrap; [[ \"\$PWD\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

End
