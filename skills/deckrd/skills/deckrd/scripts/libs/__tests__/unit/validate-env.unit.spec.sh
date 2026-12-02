#!/usr/bin/env bash
# validate-env.spec.sh - ShellSpec tests for validate-env.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/validate-env.lib.sh"
. "$SCRIPT"

Describe "validate-env.sh"
  Describe "T-LIB-VLD: validate-env.sh loading"
    Describe "When: the script is loaded"
      It "Then: [Normal] T-LIB-VLD-01: the validate_env function exists"
        When call type validate_env
        The status should equal 0
        The output should include "validate_env"
      End
    End
  End

  Describe "T-LIB-VENV: validate_env"
    Describe "Given: an environment with jq installed"
      Describe "When: validate_env is called"
        It "Then: [Normal] T-LIB-VENV-01: returns exit 0 and jqexe is set"
          When call validate_env
          The status should equal 0
          The variable jqexe should not be blank
        End
      End
    End

    Describe "Given: an environment with neither jaq nor jq installed (both hidden)"
      Describe "When: validate_env is called"
        It "Then: [Error] T-LIB-VENV-02: returns 1 and stderr contains 'jq or jaq is required'"
          When run /usr/bin/bash -c "command() { [[ \"\$*\" == *jq* || \"\$*\" == *jaq* ]] && return 1; builtin command \"\$@\"; }; export -f command; . '${DECKRD_LIB_DIR}/validate-env.lib.sh'; validate_env"
          The status should equal 1
          The stderr should include "jq or jaq is required"
        End
      End
    End

    Describe "Given: an environment where both jq and jaq are available (both treated as found)"
      Describe "When: validate_env is called"
        It "Then: [Normal] T-LIB-VENV-03-01: jqexe resolves to 'jq'"
          When run /usr/bin/bash -c "command() { [[ \"\$*\" == *jaq* || \"\$*\" == *jq* ]] && return 0; builtin command \"\$@\"; }; export -f command; . '${DECKRD_LIB_DIR}/validate-env.lib.sh'; validate_env; echo \"\$jqexe\""
          The status should equal 0
          The output should equal "jq"
        End
      End
    End

    Describe "Given: an environment with only jaq and no usable jq (jq hidden)"
      Describe "When: validate_env is called"
        It "Then: [Normal] T-LIB-VENV-03-02: jqexe falls back to 'jaq'"
          When run /usr/bin/bash -c "command() { [[ \"\$*\" == *jaq* ]] && return 0; [[ \"\$*\" == *jq* ]] && return 1; builtin command \"\$@\"; }; export -f command; . '${DECKRD_LIB_DIR}/validate-env.lib.sh'; validate_env; echo \"\$jqexe\""
          The status should equal 0
          The output should equal "jaq"
        End
      End
    End

    Describe "Given: an environment where jqexe is preset"
      Describe "When: validate_env is called"
        It "Then: [Normal] T-LIB-VENV-04: the preset value is unconditionally overwritten"
          When run /usr/bin/bash -c "command() { [[ \"\$*\" == *jaq* || \"\$*\" == *jq* ]] && return 0; builtin command \"\$@\"; }; export -f command; export jqexe=PRESET; . '${DECKRD_LIB_DIR}/validate-env.lib.sh'; validate_env; echo \"\$jqexe\""
          The status should equal 0
          The output should equal "jq"
        End
      End
    End
  End
End
