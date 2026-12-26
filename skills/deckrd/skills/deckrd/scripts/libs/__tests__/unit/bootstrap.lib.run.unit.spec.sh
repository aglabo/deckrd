#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/bootstrap.lib.run.unit.spec.sh
# @(#) : ShellSpec unit tests for bootstrap.lib.sh - loading, bootstrap and validate_environment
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
          It "[Edge] T-LIB-BLOAD-08: a function redefined between two source calls keeps its new body"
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
            "07" "00"
            "08" " 30"
            "09" "+1"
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
            "04" "10"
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
End
