#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/init-validate.unit.spec.sh
# @(#) : BDD unit tests for init.sh - validate_args + validate_language functions
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_SCRIPTS_DIR}/init.sh"

# ============================================================================
# init.sh: validate_args + validate_language
# ============================================================================

Describe "T-CLI-VA: init.sh: validate_args"
  # shellcheck disable=SC2329
  load_script_with_mocks() {
    # shellcheck disable=SC2329
    validate_env() { return 0; }
    export -f validate_env

    # shellcheck disable=SC2329
    validate_ai_model() { return 0; }
    export -f validate_ai_model

    # shellcheck disable=SC1090
    . "$SCRIPT"
  }
  Before "load_script_with_mocks"
  Before "init_vars"
  Before "args_init"

  Describe "Given: valid OPTIONS[project] and OPTIONS[project_type]"
    It "[Normal] T-CLI-VA-01: Should: return 0"
      OPTIONS["project"]="myapp"
      OPTIONS["project_type"]="webapp"
      When call validate_args
      The status should equal 0
    End
  End

  Describe "Given: OPTIONS[project] is empty"
    It "[Error] T-CLI-VA-02: Should: return 1 and set VALIDATE_ARGS_ERROR"
      OPTIONS["project"]=""
      OPTIONS["project_type"]="webapp"
      When call validate_args
      The status should equal 1
      The variable VALIDATE_ARGS_ERROR should include "required"
    End
  End

  Describe "Given: OPTIONS[project_type] is empty"
    It "[Error] T-CLI-VA-03: Should: return 1 and set VALIDATE_ARGS_ERROR"
      OPTIONS["project"]="myapp"
      OPTIONS["project_type"]=""
      When call validate_args
      The status should equal 1
      The variable VALIDATE_ARGS_ERROR should include "required"
    End
  End

  Describe "Given: OPTIONS[project] has uppercase"
    It "[Error] T-CLI-VA-04: Should: return 1 and set VALIDATE_ARGS_ERROR with 'invalid characters'"
      OPTIONS["project"]="MyApp"
      OPTIONS["project_type"]="webapp"
      When call validate_args
      The status should equal 1
      The variable VALIDATE_ARGS_ERROR should include "invalid characters"
    End
  End

  Describe "Given: OPTIONS[project_type] has uppercase"
    It "[Error] T-CLI-VA-05: Should: return 1 and set VALIDATE_ARGS_ERROR with 'invalid characters'"
      OPTIONS["project"]="myapp"
      OPTIONS["project_type"]="WebApp"
      When call validate_args
      The status should equal 1
      The variable VALIDATE_ARGS_ERROR should include "invalid characters"
    End
  End

  Describe "Given: OPTIONS[project] has space"
    It "[Edge] T-CLI-VA-06: Should: return 1 and set VALIDATE_ARGS_ERROR with 'invalid characters'"
      # shellcheck disable=SC2034
      OPTIONS["project"]="my app"
      # shellcheck disable=SC2034
      OPTIONS["project_type"]="webapp"
      When call validate_args
      The status should equal 1
      The variable VALIDATE_ARGS_ERROR should include "invalid characters"
    End
  End

End

Describe "T-CLI-VAB: init.sh: validate_args boundaries"
  # shellcheck disable=SC2329
  load_script_for_boundaries() {
    # shellcheck disable=SC2329
    validate_env() { return 0; }
    # shellcheck disable=SC1090
    . "$SCRIPT"
  }
  Before "load_script_for_boundaries" "init_vars" "args_init"

  Describe "Given: one-character names (shortest valid)"
    It "[Edge] T-CLI-VAB-01: Should: return 0"
      OPTIONS["project"]="a"
      OPTIONS["project_type"]="b"
      When call validate_args
      The status should equal 0
    End
  End

  Describe "Given: OPTIONS[project] outside the name pattern"
    Parameters
      "01" " myapp"
      "02" "myapp "
      "03" " "
      "04" "-app"
      "05" "_app"
      "06" "app1"
    End

    It "[Edge] T-CLI-VAB-02-$1: project '$2' -> return 1 naming the project"
      OPTIONS["project"]="$2"
      OPTIONS["project_type"]="webapp"
      When call validate_args
      The status should equal 1
      The variable VALIDATE_ARGS_ERROR should include "project name"
    End
  End

  Describe "Given: OPTIONS[project_type] padded with whitespace"
    Parameters
      "01" " webapp"
      "02" "webapp "
      "03" "$(printf '\twebapp')"
    End

    It "[Edge] T-CLI-VAB-03-$1: padded project type -> return 1 naming the project type"
      OPTIONS["project"]="myapp"
      OPTIONS["project_type"]="$2"
      When call validate_args
      The status should equal 1
      The variable VALIDATE_ARGS_ERROR should include "project type"
    End
  End

  Describe "Given: the positional keys are unset"
    It "[Edge] T-CLI-VAB-04: Should: return 1 and report <project> as required"
      unset 'OPTIONS[project]' 'OPTIONS[project_type]'
      When call validate_args
      The status should equal 1
      The variable VALIDATE_ARGS_ERROR should equal "<project> is required"
    End
  End

  Describe "Given: OPTIONS[project] with a digit"
    It "[Error] T-CLI-VAB-05: Should: return 1 and report the whole error message"
      OPTIONS["project"]="abc1"
      OPTIONS["project_type"]="webapp"
      When call validate_args
      The status should equal 1
      The variable VALIDATE_ARGS_ERROR should equal "project name 'abc1' contains invalid characters. Allowed: a-z, hyphen (-), underscore (_)"
    End
  End

End

Describe "T-CLI-VL: init.sh: validate_language"
  load_script_with_mocks() {
    # shellcheck disable=SC2329
    validate_env() { return 0; }
    export -f validate_env

    # shellcheck disable=SC2329
    validate_ai_model() { return 0; }
    export -f validate_ai_model

    # shellcheck disable=SC1090
    . "$SCRIPT"
  }
  Before "load_script_with_mocks"
  Before "init_vars"

  Describe "Given: supported languages"
    It "[Normal] T-CLI-VL-01: typescript is valid"
      When call validate_language typescript
      The status should equal 0
    End
    It "[Normal] T-CLI-VL-02: go is valid"
      When call validate_language go
      The status should equal 0
    End
    It "[Normal] T-CLI-VL-03: python is valid"
      When call validate_language python
      The status should equal 0
    End
    It "[Normal] T-CLI-VL-04: rust is valid"
      When call validate_language rust
      The status should equal 0
    End
  End

  Describe "Given: unsupported language"
    It "[Error] T-CLI-VL-05: cobol returns 1"
      When call validate_language cobol
      The status should equal 1
    End
    It "[Error] T-CLI-VL-06: empty string returns 1"
      When call validate_language ""
      The status should equal 1
    End
  End

  Describe "Given: a supported name with padding or another case"
    Parameters
      "01" " go"
      "02" "go "
      "03" "GO"
      "04" " "
    End

    It "[Edge] T-CLI-VL-07-$1: '$2' returns 1"
      When call validate_language "$2"
      The status should equal 1
    End
  End

End
