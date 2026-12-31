#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/bootstrap.lib.docs.unit.spec.sh
# @(#) : ShellSpec unit tests for bootstrap.lib.sh - docs directory, PROJECT_ROOT and SYMBOL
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
      Before "export PROJECT_ROOT=/tmp/proj; unset DECKRD_DOCS_DIR; export DECKRD_DOCS='\\\\server\\share\\docs'; bootstrap_init"

      It "[Edge] T-LIB-BDOCS-15: it is kept as is"
        When call printf '%s' "$DECKRD_DOCS_DIR"
        The output should equal '\\server\share\docs'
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

    It "[Edge] T-LIB-BPRA-15: a leading .. -> kept and anchored at the current directory"
      When call _print_project_root '../x'
      The output should equal "${PWD}/../x"
    End

    It "[Edge] T-LIB-BPRA-16: ./ -> the current directory with a trailing slash"
      When call _print_project_root './'
      The output should equal "${PWD}/"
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

    Describe "Given: an exported SYMBOL=custom_pattern is inherited"
      Before "export PROJECT_ROOT=/tmp/proj; export SYMBOL=custom_pattern; bootstrap_init"

      It "[Normal] T-LIB-BSYM-13: the preset value is ignored"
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

  # ------------------------------------------------------------------ #
  #  is_rooted_path                                                     #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BRP: is_rooted_path"

    Describe "Given: a path in an absolute form"
      Parameters
        '01' '/a/b'
        '02' '\a\b'
        '03' 'C:/a'
        '04' 'C:\a'
      End

      It "[Normal] T-LIB-BRP-01-$1: '$2' returns 0 and prints nothing"
        When call is_rooted_path "$2"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End
    End

    Describe "Given: a relative path"
      Parameters
        '01' 'a/b'
        '02' './a'
        '03' '../a'
      End

      It "[Error] T-LIB-BRP-02-$1: '$2' returns non-zero and prints nothing"
        When call is_rooted_path "$2"
        The status should be failure
        The output should equal ""
        The stderr should equal ""
      End
    End

    Describe "Given: a boundary input that is not rooted"
      Parameters
        '01' ''
        '02' 'C:'
        '03' 'C:x'
      End

      It "[Edge] T-LIB-BRP-03-$1: '$2' returns non-zero and prints nothing"
        When call is_rooted_path "$2"
        The status should be failure
        The output should equal ""
        The stderr should equal ""
      End
    End

    Describe "Given: the shortest rooted path"
      Parameters
        '01' '/'
        '02' '\'
      End

      It "[Edge] T-LIB-BRP-04-$1: '$2' returns 0 and prints nothing"
        When call is_rooted_path "$2"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End
    End
  End

  # ------------------------------------------------------------------ #
  #  is_name_format                                                     #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BINF: is_name_format"

    Describe "Given: a name that matches the whole of the pattern"
      Parameters
        '01' 'my-app' 'SYMBOL'
        '02' 'auth2' 'MODULE_SYMBOL'
      End

      Describe "When: is_name_format is called"
        It "Then: [Normal] T-LIB-BINF-01-$1: '$2' matches $3 and prints nothing"
          When call is_name_format "$2" "${!3}"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a malformed name and MODULE_SYMBOL"
      Parameters
        '01' 'Abc'
        '02' '1a'
        '03' '-a'
        '04' '_a'
        '05' 'a/b'
        '06' 'a b'
      End

      Describe "When: is_name_format is called"
        It "Then: [Error] T-LIB-BINF-02-$1: '$2' returns non-zero and prints nothing"
          When call is_name_format "$2" "$MODULE_SYMBOL"
          The status should be failure
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a malformed name and SYMBOL"
      Parameters
        '01' 'Abc'
        '02' '1a'
        '03' '-a'
        '04' '_a'
        '05' 'a/b'
        '06' 'a b'
        '07' 'a1'
      End

      Describe "When: is_name_format is called"
        It "Then: [Error] T-LIB-BINF-03-$1: '$2' returns non-zero and prints nothing"
          When call is_name_format "$2" "$SYMBOL"
          The status should be failure
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: the shortest name"
      Describe "When: is_name_format is called"
        It "Then: [Edge] T-LIB-BINF-04: 'a' matches SYMBOL and prints nothing"
          When call is_name_format "a" "$SYMBOL"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: an empty name"
      Describe "When: is_name_format is called"
        It "Then: [Edge] T-LIB-BINF-05: '' does not match SYMBOL and prints nothing"
          When call is_name_format "" "$SYMBOL"
          The status should be failure
          The output should equal ""
          The stderr should equal ""
        End
      End
    End
  End
End
