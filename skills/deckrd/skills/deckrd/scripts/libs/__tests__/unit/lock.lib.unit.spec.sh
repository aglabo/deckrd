#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/lock.lib.unit.spec.sh
# @(#) : ShellSpec tests for lock.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# --- test foundation ---

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/__tests__/spec_helper.sh"

# --- test target ---

# The caller's DECKRD_LOCK_WAIT must not reach the library: an invalid value makes the load fail
unset DECKRD_LOCK_WAIT

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
# The cases assign DECKRD_LOCAL_TEMP, so keep the runtime variables writable
bootstrap_finalize() { :; }
Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/lock.lib.sh"

# --- internal helpers ---

# _lk_setup - point DECKRD_LOCAL_TEMP at a directory that does not exist yet
#
# @set _LK_ROOT the temporary root
# @set DECKRD_LOCAL_TEMP a non-existent subdirectory of the root
# @return 0 on success
_lk_setup() {
  _LK_ROOT="$(make_spec_tmpdir)"
  DECKRD_LOCAL_TEMP="${_LK_ROOT}/temp"
}

# _lk_cleanup - remove the temporary root
#
# @return 0 on success
_lk_cleanup() { rm -rf "$_LK_ROOT"; }

# _lk_list_root - list everything under the temporary root
#
# @stdout path of each entry
# @return 0 on success
_lk_list_root() { find "$_LK_ROOT" -mindepth 1; }

# _lk_get_path_and_list - call _lock_get_path, then list the temporary root
#
# @arg $@ string Arguments of _lock_get_path
# @stdout the path, then the entries found under the root
# @return 0 on success
_lk_get_path_and_list() {
  _lock_get_path "$@" && _lk_list_root
}

# _lk_get_path_rejected - call _lock_get_path and check that it rejects the arguments
#
# Passes only if the status is 1, stdout is empty and nothing is created under the root.
# The reason stays on stderr for the caller to assert.
#
# @arg $@ string Arguments of _lock_get_path
# @stdout "rejected" when all of the above hold, otherwise what was found
# @return 0 when rejected as described, 1 otherwise
_lk_get_path_rejected() {
  local out rc found
  out="$(_lock_get_path "$@")"
  rc=$?
  found="$(_lk_list_root)"
  if [[ "$rc" -eq 1 && -z "$out" && -z "$found" ]]; then
    echo "rejected"
    return 0
  fi
  printf 'status=%s stdout=[%s] found=[%s]\n' "$rc" "$out" "$found"
  return 1
}

# _lk_get_path_pair - call _lock_get_path twice and print both paths
#
# @arg $1-$3 string Arguments of the first call
# @arg $4-$6 string Arguments of the second call
# @stdout the first path, then the second path
# @return 0 on success
_lk_get_path_pair() {
  _lock_get_path "$1" "$2" "$3" && _lock_get_path "$4" "$5" "$6"
}

# --- tests ---

Describe "T-LK-GP: _lock_get_path"
  BeforeEach "_lk_setup"
  AfterEach "_lk_cleanup"

  Describe "Given: DECKRD_LOCAL_TEMP is a directory that does not exist"
    Describe "When: the path of ns1 mod1 tasks is requested"
      Describe "Then: [T-01-01-01] - prints the directory-form path and creates nothing"
        It "[Normal] T-LK-GP-02: creates no file or directory"
          When call _lk_get_path_and_list ns1 mod1 tasks
          The output should equal "${DECKRD_LOCAL_TEMP}/deckrd/ns1/mod1/tasks.lock"
          The status should be success
        End
      End
    End

    Describe "When: names are valid under the whitelist"
      Describe "Then: [T-01-04] - prints the exact path with status 0 and creates nothing"
        Parameters
          "an underscore after the first letter" a_b mod1 tasks
          "a one-letter name" a mod1 tasks
          "a trailing hyphen, underscore and digit" a- b_ c9
        End

        It "[Normal] T-LK-GP-27: accepts $1 and creates nothing"
          When call _lk_get_path_and_list "$2" "$3" "$4"
          The output should equal "${DECKRD_LOCAL_TEMP}/deckrd/$2/$3/$4.lock"
          The status should be success
        End
      End
    End

    Describe "When: an argument is empty or missing"
      Describe "Then: [T-01-01] - fails with a reason on stderr and creates nothing"
        Parameters
          "an empty first argument" "" mod1 tasks
          "an empty second argument" ns1 "" tasks
          "an empty third argument" ns1 mod1 ""
          "a missing third argument" ns1 mod1
        End

        It "[Error] T-LK-GP-03: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: arguments are not given"
      Describe "Then: [T-01-01] - the reason names the first missing argument"
        It "[Error] T-LK-GP-40: reports an empty namespace when no argument is given"
          When call _lk_get_path_rejected
          The output should equal "rejected"
          The status should be success
          The error should equal "invalid namespace: ''"
        End

        It "[Error] T-LK-GP-41: reports an empty module when only the namespace is given"
          When call _lk_get_path_rejected ns1
          The output should equal "rejected"
          The status should be success
          The error should equal "invalid module: ''"
        End
      End
    End

    Describe "When: two arguments are rejected"
      Describe "Then: [T-01-05] - only the first one is reported"
        It "[Edge] T-LK-GP-42: reports the namespace and not the module"
          When call _lk_get_path_rejected a/b c/d tasks
          The output should equal "rejected"
          The status should be success
          The error should equal "invalid namespace: a/b"
        End
      End
    End

    Describe "When: a non-ASCII letter is given in the en_US.UTF-8 locale"
      _lk_no_en_us_locale() { ! locale -a 2> /dev/null | grep -qiE '^en_US\.utf-?8$'; }

      # The subshell body keeps the locale from leaking into other examples
      _lk_rejected_in_en_us() (
        export LC_ALL=en_US.UTF-8
        _lk_get_path_rejected "$@"
      )

      Describe "Then: [T-01-05] - the match is made in the C locale"
        It "[Edge] T-LK-GP-43: rejects the non-ASCII letter"
          Skip if "the en_US.UTF-8 locale is not installed" _lk_no_en_us_locale
          When call _lk_rejected_in_en_us ns1 $'caf\xc3\xa9' tasks
          The output should equal "rejected"
          The status should be success
          The error should include "invalid module"
        End
      End
    End

    Describe "When: an argument could leave the lock directory"
      Describe "Then: [T-01-02] - fails with a reason on stderr and creates nothing"
        Parameters
          "a slash in the first argument" a/b mod1 tasks
          "a backslash in the second argument" ns1 'a\b' tasks
          ". as the first argument" . mod1 tasks
          ".. as the second argument" ns1 .. tasks
        End

        It "[Edge] T-LK-GP-07: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: an argument does not start with a character of a-z"
      Describe "Then: [T-01-07] - fails with a reason on stderr and creates nothing"
        Parameters
          "a leading hyphen in the first argument" -x mod1 tasks
          "a leading space in the third argument" ns1 mod1 ' x'
          "a leading digit in the second argument" ns1 1x tasks
          "a leading underscore in the third argument" ns1 mod1 _x
          "a leading uppercase letter in the first argument" Ax mod1 tasks
          "an asterisk as the first argument" '*' mod1 tasks
        End

        It "[Error] T-LK-GP-14: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: a later character is outside a-z, 0-9, _ and -"
      Describe "Then: [T-01-03] - fails with a reason on stderr and creates nothing"
        Parameters
          "a space inside the first argument" 'a b' mod1 tasks
          "a CR inside the second argument" ns1 $'a\rb' tasks
          "a colon inside the third argument" ns1 mod1 a:b
          "a dot inside the first argument" k.lock mod1 tasks
          "an uppercase letter inside the second argument" ns1 aB tasks
        End

        It "[Edge] T-LK-GP-22: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: a name is valid except for one character that the whitelist rejects"
      Describe "Then: [T-01-05] - fails with a reason on stderr and creates nothing"
        Parameters
          "a trailing newline in the first argument" $'ns1\n' mod1 tasks
          "a non-ASCII letter inside the second argument" ns1 $'caf\xc3\xa9' tasks
        End

        It "[Edge] T-LK-GP-32: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: an argument is rejected"
      Describe "Then: [T-01-05-01] - the reason names the argument and quotes the value"
        It "[Error] T-LK-GP-36: reports invalid namespace and the value for a bad first argument"
          When call _lk_get_path_rejected a/b mod1 tasks
          The output should equal "rejected"
          The status should be success
          The error should include "invalid namespace"
          The error should include "a/b"
        End
      End
    End

    Describe "When: the second argument is rejected"
      Describe "Then: [T-01-02-01] - the reason names the module and quotes the value"
        It "[Error] T-LK-GP-37: reports invalid module and the quoted value for a bad second argument"
          When call _lk_get_path_rejected ns1 'a b' tasks
          The output should equal "rejected"
          The status should be success
          The error should include "invalid module"
          The error should include 'a\ b'
        End
      End
    End

    Describe "When: the third argument holds a newline"
      Describe "Then: [T-01-03-01] - the reason names the lock-type and stays on one line"
        It "[Edge] T-LK-GP-38: reports invalid lock-type with the newline quoted by %q"
          When call _lk_get_path_rejected ns1 mod1 $'a\nb'
          The output should equal "rejected"
          The status should be success
          The error should include "invalid lock-type"
          The error should include "\$'a\\nb'"
        End
      End
    End

    Describe "When: the library is sourced with an invalid DECKRD_LOCK_WAIT"
      Describe "Then: [T-01-01] - the load fails and defines no function"
        It "[Error] T-LK-GP-44: returns 1 and leaves _lock_get_path undefined"
          When run env DECKRD_LOCK_WAIT=abc bash -c '. "$1"; rc=$?; declare -F _lock_get_path; exit "$rc"' _ \
            "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/lock.lib.sh"
          The status should eq 1
          The output should eq ""
          The error should include "DECKRD_LOCK_WAIT"
        End
      End
    End

    Describe "When: the library is sourced twice"
      Describe "Then: [T-01-01] - the second load does nothing"
        It "[Edge] T-LK-GP-45: returns 0 and prints nothing"
          When run bash -c '. "$1" && . "$1"' _ \
            "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/lock.lib.sh"
          The status should be success
          The output should eq ""
          The error should eq ""
        End
      End
    End

    Describe "When: names contain hyphens"
      Describe "Then: [T-01-06] - paths of hyphenated names do not collide"
        It "[Edge] T-LK-GP-12: keeps a-b c and a b-c apart"
          When call _lk_get_path_pair a-b c tasks a b-c tasks
          The line 1 of output should equal "${DECKRD_LOCAL_TEMP}/deckrd/a-b/c/tasks.lock"
          The line 2 of output should equal "${DECKRD_LOCAL_TEMP}/deckrd/a/b-c/tasks.lock"
          The status should be success
        End
      End

      Describe "Then: [T-01-01-02] - a hyphenated kind stays one path element"
        It "[Edge] T-LK-GP-13: prints task-file.lock as one element"
          When call _lock_get_path ns1 mod1 task-file
          The output should equal "${DECKRD_LOCAL_TEMP}/deckrd/ns1/mod1/task-file.lock"
          The status should be success
        End
      End
    End
  End
End
