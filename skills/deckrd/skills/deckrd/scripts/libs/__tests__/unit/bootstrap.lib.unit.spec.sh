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

# Bootstrap with no-finalize so variables remain writable in this spec
# process. Before blocks call bootstrap_init with fixed dependencies to re-set
# variables under test. bootstrap_finalize is NOT called globally so that
# "When call" can inspect mutable variable values.
# shellcheck disable=SC1090
. "$SCRIPT"
bootstrap --no-finalize

Describe "bootstrap.lib.sh"

  # ------------------------------------------------------------------ #
  #  loading - verify source/init/finalize separately                  #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BLOAD: loading"

    # @description runs a script in a new bash whose environment already has _BOOTSTRAP_LOADED=1
    # @arg $1 string Script for bash -c; the library path is its $1
    # @exitcode The status of the script
    _run_with_inherited_loaded() {
      env _BOOTSTRAP_LOADED=1 bash -c "$1" _ "$SCRIPT"
    }

    # @description sources the library, redefines bootstrap_finalize, sources it a second time,
    #   then prints the status of that second sourcing and runs bootstrap_finalize
    # @arg $1 string Commands to run before the first sourcing (such as "set -a;")
    # @exitcode 3 if the first sourcing defines no bootstrap_finalize, otherwise the status of bootstrap_finalize
    _second_source_after_redefine() {
      _run_with_inherited_loaded "$1"'. "$1" || exit 1; declare -F bootstrap_finalize > /dev/null || exit 3; bootstrap_finalize() { echo redefined; }; . "$1"; rc=$?; echo "rc=$rc"; bootstrap_finalize'
    }

    It "[Normal] T-LIB-BLOAD-02: calling bootstrap_init exits with status=0"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\"; bootstrap_init && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    Describe "Then: [T-01-01] - sourcing only defines functions"
      It "[Normal] T-LIB-BLOAD-05: sourcing prints nothing and sets no runtime variable"
        When run bash -c 'unset PROJECT_ROOT DECKRD_LIB_DIR; . "$1" || exit 1; printf "%s:%s" "${PROJECT_ROOT-unset}" "${DECKRD_LIB_DIR-unset}"' _ "$SCRIPT"
        The status should equal 0
        The output should equal "unset:unset"
        The stderr should equal ""
      End
    End

    Describe "Given: _BOOTSTRAP_LOADED inherited from the environment"
      Describe "When: the library is sourced and bootstrap is called"
        Describe "Then: [T-01-01] - the inherited value does not stop the sourcing"
          It "[Error] T-LIB-BLOAD-06: inherited _BOOTSTRAP_LOADED=1 -> bootstrap is defined and succeeds"
            When call _run_with_inherited_loaded 'export PROJECT_ROOT=/tmp/proj; . "$1" || exit 1; bootstrap --no-finalize'
            The status should equal 0
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: _BOOTSTRAP_LOADED not in the environment"
      Describe "When: the library is sourced"
        Describe "Then: [T-01-02] - _BOOTSTRAP_LOADED is set"
          It "[Normal] T-LIB-BLOAD-07: sourcing sets _BOOTSTRAP_LOADED to a non-empty value"
            When run env -u _BOOTSTRAP_LOADED bash -c '. "$1" || exit 1; printf "%s" "${_BOOTSTRAP_LOADED:-unset}"' _ "$SCRIPT"
            The status should equal 0
            The output should equal "1"
          End
        End
      End
    End

    Describe "Given: the library is already sourced in the shell"
      Describe "When: it is sourced a second time"
        Describe "Then: [T-01-03] - the second sourcing does nothing"
          It "[Edge] T-LIB-BLOAD-08: a function redefined between the sourcings keeps its new body"
            When run env -u _BOOTSTRAP_LOADED bash -c '. "$1" || exit 1; bootstrap_init() { echo redefined; }; . "$1" || exit 1; bootstrap_init' _ "$SCRIPT"
            The status should equal 0
            The output should equal "redefined"
          End

          It "[Normal] T-LIB-BLOAD-11: second sourcing returns 0 and keeps a redefined bootstrap_finalize despite an inherited _BOOTSTRAP_LOADED"
            When call _second_source_after_redefine ""
            The status should equal 0
            The output should equal "rc=0
redefined"
            The stderr should equal ""
          End

          It "[Edge] T-LIB-BLOAD-12: under set -a, second source returns 0 and keeps a redefined bootstrap_finalize despite an inherited _BOOTSTRAP_LOADED"
            When call _second_source_after_redefine "set -a;"
            The status should equal 0
            The output should equal "rc=0
redefined"
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: exported functions and _BOOTSTRAP_LOADED inherited from the environment"
      Describe "When: the library is sourced"
        Describe "Then: [T-01-04] - the library's own functions replace the inherited ones"
          It "[Edge] T-LIB-BLOAD-09: exported resolve_deckrd_docs_dir is replaced by the library's own"
            When run bash -c 'resolve_deckrd_docs_dir() { printf inherited; }; export -f resolve_deckrd_docs_dir
              _BOOTSTRAP_LOADED=1 DECKRD_DOCS=/docs bash -c "resolve_deckrd_docs_dir; echo; . \"\$1\" || exit 1; resolve_deckrd_docs_dir" _ "$1"' _ "$SCRIPT"
            The status should equal 0
            The output should equal "inherited
/docs"
          End

          It "[Edge] T-LIB-BLOAD-10: exported bootstrap does not stop the library from defining its functions"
            When run bash -c 'bootstrap() { printf inherited; }; export -f bootstrap
              _BOOTSTRAP_LOADED=1 bash -c "bootstrap; echo; . \"\$1\" || exit 1; declare -F bootstrap_init; declare -f bootstrap | head -n 1" _ "$1"' _ "$SCRIPT"
            The status should equal 0
            The output should equal "inherited
bootstrap_init
bootstrap () "
          End
        End
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  bootstrap - initialize and finalize in one call                    #
  # ------------------------------------------------------------------ #

  # Runs bootstrap_init, validate_environment and bootstrap_finalize, stops at a failure, and runs only once.
  Describe "T-LIB-BRUN: bootstrap"
    # @description sources the library in a new shell with PROJECT_ROOT=/tmp/proj, runs the
    #   commands, then prints DECKRD_LOCAL_DATA and whether it is writable
    # @arg $1 string Commands to run after sourcing
    # @exitcode The status of the commands when they fail, 0 otherwise
    _state_after() {
      env -u DECKRD_LOCAL_DATA PROJECT_ROOT=/tmp/proj bash -c '. "$1" || exit 1; eval "$2" || exit
        printf "%s:" "$DECKRD_LOCAL_DATA"
        (DECKRD_LOCAL_DATA=x) 2> /dev/null && echo writable || echo readonly' _ "$SCRIPT" "$1"
    }

    # @description runs the commands in a new shell with PROJECT_ROOT=/tmp/proj and no docs
    #   directory variable set; the commands get the library path as $1
    # @arg $1 string Commands to run
    # @exitcode The status of the commands
    _run_with_default_docs() {
      env -u DECKRD_DOCS -u DECKRD_DOCS_DIR PROJECT_ROOT=/tmp/proj bash -c "$1" _ "$SCRIPT"
    }

    Describe "Given: a valid PROJECT_ROOT"
      Describe "When: bootstrap is called"
        Describe "Then: [T-01-02] - sets the variables, and locks them unless --no-finalize is given"
          It "[Normal] T-LIB-BRUN-01: without arguments -> the variables are set and readonly"
            When run _state_after 'bootstrap'
            The status should equal 0
            The output should equal "/tmp/proj/.local/deckrd:readonly"
            The stderr should equal ""
          End

          It "[Normal] T-LIB-BRUN-02: with --no-finalize -> the variables are set and writable"
            When run _state_after 'bootstrap --no-finalize'
            The status should equal 0
            The output should equal "/tmp/proj/.local/deckrd:writable"
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: the docs directory value is rejected"
      Describe "When: bootstrap is called"
        Describe "Then: [T-01-03] - stops at the first failure"
          It "[Error] T-LIB-BRUN-03: status 1, the error on stderr, and PROJECT_ROOT stays writable"
            When run bash -c 'export PROJECT_ROOT=/tmp/proj DECKRD_DOCS="~/notes"; . "$1" || exit 2; bootstrap; status=$?
              (PROJECT_ROOT=x) 2> /dev/null && echo writable || echo readonly
              exit "$status"' _ "$SCRIPT"
            The status should equal 1
            The output should equal "writable"
            The stderr should equal 'Error: the docs directory starts with an unexpanded ~: ~/notes'
          End
        End
      End
    End

    Describe "Given: bootstrap has already succeeded"
      Describe "When: bootstrap is called again"
        Describe "Then: [T-01-04] - does nothing"
          It "[Edge] T-LIB-BRUN-04: after a finalized call -> status 0 without stderr"
            When run _state_after 'bootstrap; bootstrap'
            The status should equal 0
            The output should equal "/tmp/proj/.local/deckrd:readonly"
            The stderr should equal ""
          End

          It "[Edge] T-LIB-BRUN-06: a completion flag inherited from the environment does not count"
            When run env _BOOTSTRAP_DONE=1 PROJECT_ROOT=/tmp/proj bash -c '. "$1" && bootstrap --no-finalize && printf "%s" "$SKILL_ROOT"' _ "$SCRIPT"
            The status should equal 0
            The output should end with "/skills/deckrd/skills/deckrd"
          End

          It "[Edge] T-LIB-BRUN-05: after a --no-finalize call -> the variables are not locked"
            When run _state_after 'bootstrap --no-finalize; bootstrap'
            The status should equal 0
            The output should equal "/tmp/proj/.local/deckrd:writable"
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: resolve_deckrd_docs_dir is redefined after sourcing"
      Describe "When: bootstrap is called"
        Describe "Then: [T-01-01] - runs the redefined function"
          It "[Normal] T-LIB-BRUN-07: DECKRD_DOCS_DIR takes the value of the redefined function"
            When run _run_with_default_docs '. "$1" || exit 2
              resolve_deckrd_docs_dir() { printf /tmp/redefined; }
              bootstrap && printf "%s" "$DECKRD_DOCS_DIR"'
            The status should equal 0
            The output should equal "/tmp/redefined"
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: resolve_deckrd_docs_dir is exported from the environment"
      Describe "When: the library is sourced and bootstrap is called"
        Describe "Then: [T-01-02] - runs the library's own function"
          # The child exits 3 unless it inherited the function, so the case cannot pass vacuously
          It "[Edge] T-LIB-BRUN-08: DECKRD_DOCS_DIR takes the value of the library function"
            When run _run_with_default_docs '
              resolve_deckrd_docs_dir() { printf /tmp/from-env; }
              export -f resolve_deckrd_docs_dir
              bash -c '\''declare -F resolve_deckrd_docs_dir > /dev/null || exit 3
                . "$1" || exit 2
                bootstrap && printf "%s" "$DECKRD_DOCS_DIR"'\'' _ "$1"'
            The status should equal 0
            The output should equal "/tmp/proj/docs/.deckrd"
            The stderr should equal ""
          End
        End
      End
    End

    # @description runs the commands in a new shell with DECKRD_LOCK_WAIT set,
    #   PROJECT_ROOT=/tmp/proj and no docs directory variable set
    # @arg $1 string Value of DECKRD_LOCK_WAIT
    # @arg $2 string Commands to run after sourcing
    # @exitcode The status of the commands, 2 if sourcing fails
    _run_with_wait() {
      DECKRD_LOCK_WAIT="$1" _run_with_default_docs '. "$1" || exit 2; '"$2"
    }
    # Commands that print whether PROJECT_ROOT is writable
    _REPORT_ROOT='(PROJECT_ROOT=x) 2> /dev/null && echo writable || echo readonly'

    Describe "Given: DECKRD_LOCK_WAIT is valid"
      Describe "When: bootstrap is called"
        Describe "Then: [T-02-01] - succeeds and locks the variables"
          It "[Normal] T-LIB-BRUN-09: 30 -> status 0 without stderr and PROJECT_ROOT is readonly"
            When run _run_with_wait 30 "bootstrap || exit; $_REPORT_ROOT"
            The status should equal 0
            The output should equal "readonly"
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: DECKRD_LOCK_WAIT is invalid"
      Describe "When: bootstrap is called"
        Describe "Then: [T-02-02] - stops with an error"
          It "[Error] T-LIB-BRUN-10: abc -> status 1, the variable named on stderr, no stdout"
            When run _run_with_wait abc 'bootstrap'
            The status should equal 1
            The output should equal ""
            The stderr should include "DECKRD_LOCK_WAIT"
          End
        End
      End
    End

    Describe "Given: DECKRD_LOCK_WAIT is invalid and finalize is skipped"
      Describe "When: bootstrap is called with --no-finalize"
        Describe "Then: [T-02-03] - still validates"
          It "[Edge] T-LIB-BRUN-11: --no-finalize with abc -> status 1, the variable named on stderr"
            When run _run_with_wait abc 'bootstrap --no-finalize'
            The status should equal 1
            The stderr should include "DECKRD_LOCK_WAIT"
          End
        End
      End
    End

    Describe "Given: DECKRD_LOCK_WAIT is invalid and the variables are checked after the call"
      Describe "When: bootstrap is called"
        Describe "Then: [T-02-04] - fails between init and finalize"
          It "[Edge] T-LIB-BRUN-12: abc -> status 1, DECKRD_DOCS_DIR is set and PROJECT_ROOT stays writable"
            When run _run_with_wait abc 'bootstrap; status=$?; printf "%s:" "$DECKRD_DOCS_DIR"
              '"$_REPORT_ROOT"'; exit "$status"'
            The status should equal 1
            The output should equal "/tmp/proj/docs/.deckrd:writable"
            The stderr should include "DECKRD_LOCK_WAIT"
          End
        End
      End
    End

    Describe "Given: bootstrap has failed on an invalid DECKRD_LOCK_WAIT"
      Describe "When: bootstrap is called again with a valid value"
        Describe "Then: [T-02-04] - can be retried"
          It "[Edge] T-LIB-BRUN-13: abc then 30 -> first status 1, second status 0 and PROJECT_ROOT is readonly"
            When run _run_with_wait abc 'bootstrap; printf "%s:" "$?"; DECKRD_LOCK_WAIT=30
              bootstrap || exit; '"$_REPORT_ROOT"
            The status should equal 0
            The output should equal "1:readonly"
            The stderr should include "DECKRD_LOCK_WAIT"
          End
        End
      End
    End

    # @description runs the commands in a new shell where bootstrap_finalize is redefined
    #   after sourcing
    # @arg $1 string Body of the new bootstrap_finalize
    # @arg $2 string Commands to run after the redefinition
    # @exitcode The status of the commands, 2 if sourcing fails
    _run_with_finalize() {
      _run_with_default_docs '. "$1" || exit 2
        bootstrap_finalize() { '"$1"'; }
        '"$2"
    }

    Describe "Given: bootstrap_finalize is redefined after sourcing to fail"
      Describe "When: bootstrap is called"
        Describe "Then: [T-03-01] - returns 1"
          It "[Error] T-LIB-BRUN-14: bootstrap_finalize returns 3 -> status 1"
            When run _run_with_finalize "return 3" bootstrap
            The status should equal 1
          End

          It "[Error] T-LIB-BRUN-15: bootstrap_finalize returns 1 -> status 1"
            When run _run_with_finalize "return 1" bootstrap
            The status should equal 1
          End
        End
      End
    End

    Describe "Given: bootstrap_finalize fails and the caller guards bootstrap with exit 1"
      Describe "When: bootstrap is called as bootstrap || exit 1"
        Describe "Then: [T-03-02] - the caller exits 1 and runs nothing later"
          It "[Error] T-LIB-BRUN-16: bootstrap_finalize returns 3 -> status 1 and no later output"
            When run _run_with_finalize "return 3" 'bootstrap || exit 1; echo reached'
            The status should equal 1
            The output should equal ""
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: bootstrap_finalize failed once and is then redefined to succeed"
      Describe "When: bootstrap is called again in the same shell"
        Describe "Then: [T-03-03] - the failed call was not recorded as done, so it runs again"
          It "[Edge] T-LIB-BRUN-17: bootstrap_finalize fails then succeeds -> first status 1, second status 0 and it runs again"
            When run _run_with_default_docs '. "$1" || exit 2
              bootstrap_finalize() { printf "first,"; return 1; }
              bootstrap; printf "%s," "$?"
              bootstrap_finalize() { printf "second,"; return 0; }
              bootstrap; printf "%s" "$?"'
            The status should equal 0
            The output should equal "first,1,second,0"
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: bootstrap_finalize is redefined after sourcing to succeed"
      Describe "When: bootstrap is called twice in the same shell"
        Describe "Then: [T-04-01] - both calls return 0 and finalize runs only once"
          It "[Normal] T-LIB-BRUN-18: bootstrap_finalize returns 0 -> both statuses 0 and finalize runs once"
            When run _run_with_finalize 'printf "run,"; return 0' 'bootstrap; printf "%s," "$?"; bootstrap; printf "%s" "$?"'
            The status should equal 0
            The output should equal "run,0,0"
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: bootstrap_finalize is redefined after sourcing to fail"
      Describe "When: bootstrap is called with --no-finalize"
        Describe "Then: [T-04-02] - returns 0 and bootstrap_finalize does not run"
          It "[Edge] T-LIB-BRUN-19: --no-finalize with a failing bootstrap_finalize -> status 0 and it does not run"
            When run _run_with_finalize 'printf "finalize-ran"; return 3' 'bootstrap --no-finalize'
            The status should equal 0
            The output should equal ""
            The stderr should equal ""
          End
        End
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  validate_environment - check the settings read from the caller     #
  # ------------------------------------------------------------------ #

  # Rejects an invalid DECKRD_LOCK_WAIT without evaluating it.
  Describe "T-LIB-BVAL: validate_environment"
    # @description calls validate_environment in a new shell with DECKRD_LOCK_WAIT set
    # @arg $1 string Value of DECKRD_LOCK_WAIT
    # @exitcode The status of validate_environment, 2 if sourcing fails
    _validate_with() {
      env DECKRD_LOCK_WAIT="$1" bash -c '. "$1" || exit 2; validate_environment' _ "$SCRIPT"
    }

    Describe "Given: DECKRD_LOCK_WAIT is a positive integer"
      Describe "When: validate_environment is called"
        Describe "Then: [T-01-01] - accepts the value"
          It "[Normal] T-LIB-BVAL-01: 30 -> status 0 without output"
            When run _validate_with 30
            The status should equal 0
            The output should equal ""
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: DECKRD_LOCK_WAIT is invalid"
      Describe "When: validate_environment is called"
        Describe "Then: [T-01-02] - rejects the value"
          Parameters
            "01" "abc"
            "02" "08"
            "03" "-1"
            "04" "1.5"
            "05" "1+1"
            "06" "30 "
          End

          It "[Error] T-LIB-BVAL-02-$1: '$2' -> status 1, the variable named on stderr"
            When run _validate_with "$2"
            The status should equal 1
            The output should equal ""
            The stderr should include "DECKRD_LOCK_WAIT"
          End
        End
      End
    End

    Describe "Given: DECKRD_LOCK_WAIT is unset"
      Describe "When: validate_environment is called"
        Describe "Then: [T-01-03] - accepts the unset variable"
          It "[Edge] T-LIB-BVAL-03: unset -> status 0 without output"
            When run env -u DECKRD_LOCK_WAIT bash -c '. "$1" || exit 2; validate_environment' _ "$SCRIPT"
            The status should equal 0
            The output should equal ""
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: DECKRD_LOCK_WAIT is a boundary value"
      Describe "When: validate_environment is called"
        Describe "Then: [T-01-03] - accepts the value"
          Parameters
            "01" ""
            "02" "0"
            "03" "600"
          End

          It "[Edge] T-LIB-BVAL-04-$1: '$2' -> status 0 without output"
            When run _validate_with "$2"
            The status should equal 0
            The output should equal ""
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: DECKRD_LOCK_WAIT holds a command substitution in an array index"
      Describe "When: validate_environment is called"
        Describe "Then: [T-01-04] - never evaluates the value"
          # @description passes the literal value and reports whether its command ran
          # @exitcode The status of validate_environment
          _validate_with_payload() {
            local _marker="${SHELLSPEC_TMPBASE}/bval-marker.$$" _status=0
            rm -f "$_marker"
            MARKER="$_marker" _validate_with 'a[$(touch "$MARKER")]' || _status=$?
            [ ! -e "$_marker" ] || echo "evaluated"
            return "$_status"
          }

          It "[Error] T-LIB-BVAL-05: status 1, the variable named on stderr, and the command is not run"
            When run _validate_with_payload
            The status should equal 1
            The output should equal ""
            The stderr should include "DECKRD_LOCK_WAIT"
          End
        End
      End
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

      It "[Normal] T-LIB-BEXP-21: MODULE_SYMBOL is exported"
        When call bash -c 'export -p | grep -q "^declare -x MODULE_SYMBOL=" && echo ok'
        The output should equal "ok"
      End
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

    It "[Error] T-LIB-BEXP-17: the computed values of the 4 skill-dependent variables exported as empty strings from the parent are not passed to the child process"
      When run bash -c "export PROJECT_ROOT=/tmp/proj DECKRD_ROOT='' DECKRD_SCRIPTS_DIR='' DECKRD_ASSETS_DIR='' DECKRD_LIB_DIR=''; . \"$SCRIPT\" && bootstrap || exit 1; bash -c 'printf \"%s:%s:%s:%s\" \"\${DECKRD_ROOT-unset}\" \"\${DECKRD_SCRIPTS_DIR-unset}\" \"\${DECKRD_ASSETS_DIR-unset}\" \"\${DECKRD_LIB_DIR-unset}\"'"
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
  #  Side effects: no impact on other variables                        #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BSIDE: Side effects: other variables"

    It "[Normal] T-LIB-BSIDE-01: the preset arbitrary variable FOO is kept after bootstrap_init"
      When run bash -c "export FOO=bar; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap; [[ \"\$FOO\" == \"bar\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BSIDE-02: the preset arbitrary variable MY_VAR is kept after bootstrap_finalize"
      When run bash -c "export MY_VAR=hello; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap || exit 1; bootstrap_finalize; [[ \"\$MY_VAR\" == \"hello\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BSIDE-03: PATH does not change"
      When run bash -c "before=\"\$PATH\"; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap; [[ \"\$PATH\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BSIDE-04: IFS does not change"
      When run bash -c "before=\"\${IFS}\"; export PROJECT_ROOT=/tmp/proj; . \"$SCRIPT\" && bootstrap; [[ \"\${IFS}\" == \"\$before\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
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

    It "[Normal] T-LIB-BFIN-15: with --no-finalize, SKILL_ROOT stays writable"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; . \"$SCRIPT\" && bootstrap --no-finalize || exit 1; ( SKILL_ROOT=x ) 2>/dev/null && echo writable || echo readonly"
      The status should equal 0
      The output should equal "writable"
    End

    It "[Edge] T-LIB-BFIN-16: a preset SKILL_ROOT is ignored and stays the computed value, readonly"
      When run bash -c "export PROJECT_ROOT=/tmp/proj SKILL_ROOT=/tmp/skill; . \"$SCRIPT\" && bootstrap || exit 1; printf '%s:' \"\$SKILL_ROOT\" && { ( SKILL_ROOT=x ) 2>/dev/null && echo writable || echo readonly; }"
      The status should equal 0
      The output should end with "/skills/deckrd/skills/deckrd:readonly"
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

    It "[Normal] T-LIB-BIDEM-02: DECKRD_ROOT does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; . \"$SCRIPT\" && bootstrap --no-finalize; FIRST=\"\$DECKRD_ROOT\"; bootstrap_init; [[ \"\$DECKRD_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDEM-03: DECKRD_SCRIPTS_DIR does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; . \"$SCRIPT\" && bootstrap --no-finalize; FIRST=\"\$DECKRD_SCRIPTS_DIR\"; bootstrap_init; [[ \"\$DECKRD_SCRIPTS_DIR\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDEM-04: DECKRD_LIB_DIR does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; export DECKRD_ROOT=/tmp/deckrd; . \"$SCRIPT\" && bootstrap --no-finalize; FIRST=\"\$DECKRD_LIB_DIR\"; bootstrap_init; [[ \"\$DECKRD_LIB_DIR\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDEM-05: SKILL_ROOT does not change"
      When run bash -c "export PROJECT_ROOT=/tmp/proj; unset SKILL_ROOT; . \"$SCRIPT\" && bootstrap --no-finalize; FIRST=\"\$SKILL_ROOT\"; bootstrap_init; [[ -n \"\$FIRST\" && \"\$SKILL_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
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

    Describe "Given: PROJECT_ROOT=/tmp/proj, DECKRD_ROOT unset"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_ROOT; bootstrap_init"

      It "[Normal] T-LIB-BROOT-01: DECKRD_ROOT ends with /skills/deckrd/skills/deckrd"
        When call echo "$DECKRD_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
      End
    End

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

    Describe "Given: SKILL_ROOT=/tmp/skill is preset, DECKRD_ROOT unset"
      Before "export PROJECT_ROOT=/tmp/proj; export SKILL_ROOT=/tmp/skill; unset DECKRD_ROOT; bootstrap_init"

      It "[Normal] T-LIB-BROOT-08: DECKRD_ROOT is the computed value of SKILL_ROOT"
        When call echo "$DECKRD_ROOT"
        The output should end with "/skills/deckrd/skills/deckrd"
        The output should not equal "/tmp/skill"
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

    Describe "Given: DECKRD_DOCS and DECKRD_DOCS_DIR are both empty strings"
      Before "export PROJECT_ROOT=/tmp/proj; export DECKRD_DOCS='' DECKRD_DOCS_DIR=''; bootstrap_init"
      After "unset DECKRD_DOCS"

      It "[Edge] T-LIB-BDOCS-16: it falls back to PROJECT_ROOT/docs/.deckrd"
        When call echo "$DECKRD_DOCS_DIR"
        The output should equal "/tmp/proj/docs/.deckrd"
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
      PROJECT_ROOT="$1" bash -c '. "$1" && bootstrap --no-finalize && printf "%s" "$PROJECT_ROOT"' _ "$SCRIPT"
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

    It "[Error] T-LIB-BPRA-09: a readonly relative name -> bootstrap returns 1 with the mismatch on stderr only"
      When run bash -c 'readonly PROJECT_ROOT=proj; . "$1" && bootstrap || echo "status=$?"' _ "$SCRIPT"
      The output should equal "status=1"
      The stderr should equal "bootstrap.lib.sh: PROJECT_ROOT: readonly variable (proj, expected ${PWD}/proj)"
    End

    It "[Error] T-LIB-BPRA-10: a readonly . -> bootstrap_init returns 1 and the value is kept"
      When run bash -c '. "$1" && bootstrap --no-finalize && PROJECT_ROOT=. && readonly PROJECT_ROOT && { bootstrap_init || echo "status=$? root=$PROJECT_ROOT"; }' _ "$SCRIPT"
      The output should equal "status=1 root=."
      The stderr should equal "bootstrap.lib.sh: PROJECT_ROOT: readonly variable (., expected ${PWD})"
    End

    It "[Edge] T-LIB-BPRA-11: a readonly absolute path -> bootstrap succeeds and keeps it"
      When run bash -c 'readonly PROJECT_ROOT=/rdd/proj; . "$1" && bootstrap && printf "%s" "$PROJECT_ROOT"' _ "$SCRIPT"
      The status should equal 0
      The output should equal "/rdd/proj"
      The stderr should equal ""
    End

    It "[Error] T-LIB-BPRA-12: a readonly empty value -> bootstrap returns 1 with the mismatch on stderr only"
      When run bash -c 'cd / && unset PROJECT_ROOT && readonly PROJECT_ROOT= && { . "$1" && bootstrap || echo "status=$?"; }' _ "$SCRIPT"
      The output should equal "status=1"
      The stderr should equal "bootstrap.lib.sh: PROJECT_ROOT: readonly variable (, expected /)"
    End

    It "[Error] T-LIB-BPRA-13: a readonly declared but unset name -> bootstrap returns 1 with the mismatch on stderr only"
      When run bash -c 'cd / && unset PROJECT_ROOT && readonly PROJECT_ROOT && { . "$1" && bootstrap || echo "status=$?"; }' _ "$SCRIPT"
      The output should equal "status=1"
      The stderr should equal "bootstrap.lib.sh: PROJECT_ROOT: readonly variable (, expected /)"
    End

    It "[Edge] T-LIB-BPRA-14: trailing whitespace of an absolute path is kept"
      When call _print_project_root '/rdd/proj '
      The output should equal "/rdd/proj "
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

    Describe "Given: DECKRD_DOCS is a lone ~"
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS DECKRD_DOCS_DIR; bootstrap_init; export DECKRD_DOCS='~'"
      After "unset DECKRD_DOCS"

      It "[Error] T-LIB-BRDD-05: status 1 and an error on stderr"
        When call resolve_deckrd_docs_dir
        The status should equal 1
        The stderr should equal 'Error: the docs directory starts with an unexpanded ~: ~'
        The output should equal ""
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

    Describe "Given: SYMBOL='' (empty string) is preset"
      Before "export PROJECT_ROOT=/tmp/proj; export SYMBOL=''; bootstrap_init"

      It "[Edge] T-LIB-BSYM-14: an empty string falls back to the default value"
        When call echo "$SYMBOL"
        The output should equal '[a-z][a-z_-]*'
      End
    End

    Describe "Given: MODULE_SYMBOL unset"
      Describe "When: bootstrap_init is called"
        Describe "Then: [T-01-01] - defines the module name pattern"
          Before "export PROJECT_ROOT=/tmp/proj; unset MODULE_SYMBOL; bootstrap_init"

          It "[Normal] T-LIB-BSYM-15: the pattern [a-z][a-z0-9_-]* is set"
            When call echo "${MODULE_SYMBOL:-}"
            The output should equal '[a-z][a-z0-9_-]*'
          End
        End
      End
    End

    Describe "Given: MODULE_SYMBOL=custom_pattern is exported before bootstrap_init"
      Describe "When: bootstrap_init is called"
        Describe "Then: [T-01-02] - replaces the preset value"
          Before "export PROJECT_ROOT=/tmp/proj; export MODULE_SYMBOL=custom_pattern; bootstrap_init"

          It "[Edge] T-LIB-BSYM-16: the pattern [a-z][a-z0-9_-]* is set"
            When call echo "$MODULE_SYMBOL"
            The output should equal '[a-z][a-z0-9_-]*'
          End
        End
      End
    End
  End

End
