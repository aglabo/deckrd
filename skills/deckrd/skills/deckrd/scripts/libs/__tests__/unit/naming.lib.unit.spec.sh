#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/naming.lib.unit.spec.sh
# @(#) : ShellSpec tests for naming.lib.sh
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1091

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/naming.lib.sh"

# --- Internal helpers ---

# Constants

# _NHR_DECKRD_DIC - default dictionary of deckrd itself. Used in default-path resolution cases to check which dictionary the return value belongs to
_NHR_DECKRD_DIC="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/assets/dic/hackers.dic"

# _NHR_SYMLINK_HINT_KEYWORD - hint word that stderr should contain in error cases where the dictionary cannot be used
_NHR_SYMLINK_HINT_KEYWORD="symlink"

# Functions

# _nhr_fresh_hacker_random - source naming.lib.sh in a new bash process and call hacker_random
#
# The double-load guard (_NAMING_LIB_LOADED) and the default path resolved at source time are
# rebuilt for each case, so the library is loaded in a child process, not the current shell.
#
# @arg $1 string pre-step (command run before source; empty if not needed)
# @arg $2 string path of naming.lib.sh to source (relative path allowed)
# @arg $3 string (optional) command run after source and before the call
# @stdout output of hacker_random
# @stderr error output of hacker_random
# @return exit status of hacker_random (1 if source fails)
_nhr_fresh_hacker_random() {
  local pre="${1}"
  local lib="${2}"
  local post="${3:-:}"
  bash -c "${pre:-:}; . '${lib}' || exit 1; ${post}; hacker_random"
}

# _nld_source_and_print - source naming.lib.sh in a new bash process and print one of its variables
#
# @arg $1 string command run before source
# @arg $2 string name of the variable to print
# @stdout value of the variable
# @return 0 on success, 1 if source fails
_nld_source_and_print() {
  bash -c "unset _FILENAME_CACHE_DIR NAMING_MAX_RETRIES; ${1}; . '${_RUNTIME_LIBS_DIR}/naming.lib.sh' || exit 1; printf '%s' \"\$${2}\""
}

# _nhr_symlink_unsupported - check whether the environment cannot create real links (condition for Skip if)
#
# Git Bash on Windows makes ln -s copy unless MSYS=winsymlinks:nativestrict is set.
# Create a link in a separate temp directory and check with [[ -L ]] that it is a real link.
#
# @return 0 real links cannot be created (Skip), 1 they can
_nhr_symlink_unsupported() {
  local probe_dir
  probe_dir="$(make_spec_tmpdir)"
  MSYS=winsymlinks:nativestrict ln -s "$probe_dir" "${probe_dir}/link" 2>/dev/null
  local status=0
  [[ -L "${probe_dir}/link" ]] && status=1
  rm -rf "$probe_dir"
  return "$status"
}

# _nhr_setup_linked_skill - create another skill that has a link to naming.lib.sh and its own dictionary
#
# Precondition: NAMING_TMPDIR has been created (setup_tmpdir)
#
# @arg $1 string directory name of the skill (directly under NAMING_TMPDIR)
# @arg $2 string the only entry written to the dictionary
# @stdout path of naming.lib.sh placed as a link
_nhr_setup_linked_skill() {
  local skill_dir="${NAMING_TMPDIR}/${1}"
  mkdir -p "${skill_dir}/scripts/libs" "${skill_dir}/assets/dic"
  printf '%s\n' "${2}" >"${skill_dir}/assets/dic/hackers.dic"
  MSYS=winsymlinks:nativestrict ln -s "${_RUNTIME_LIBS_DIR}/naming.lib.sh" "${skill_dir}/scripts/libs/naming.lib.sh"
  printf '%s' "${skill_dir}/scripts/libs/naming.lib.sh"
}

# _nhr_write_dic - create a temp dictionary directly under NAMING_TMPDIR
#
# Precondition: NAMING_TMPDIR has been created (setup_tmpdir)
#
# @arg $1   string file name of the dictionary
# @arg $2.. string lines of the dictionary (comment and empty lines too, one line per argument)
# @stdout path of the created dictionary
_nhr_write_dic() {
  local dic="${NAMING_TMPDIR}/${1}"
  shift
  printf '%s\n' "$@" >"$dic"
  printf '%s' "$dic"
}

# _ngh_is_hex - check that a string is exactly N lowercase hex characters
#
# @arg $1 string The string to check
# @arg $2 int    The expected length
# @return 0 when it matches, 1 otherwise
_ngh_is_hex() {
  [[ $1 =~ ^[0-9a-f]{$2}$ ]]
}

# _ngh_hash_ok - call generate_hash and check its status and the length of its hash
#
# @arg $1 string The length argument, or "default" to call with no argument
# @arg $2 int    The expected length of the printed hash
# @return 0 when generate_hash returns 0 and prints $2 lowercase hex characters, 1 otherwise
_ngh_hash_ok() {
  local out
  if [[ $1 == default ]]; then
    out=$(generate_hash) || return 1
  else
    out=$(generate_hash "$1") || return 1
  fi
  _ngh_is_hex "$out" "$2"
}

# _ngh_value - map a Parameters row name to the length value it stands for
#
# A Parameters row cannot carry a raw newline, so the name "newline" stands for 4<LF>5.
#
# @arg $1 string The row name or value
# @stdout The value to pass to generate_hash (no trailing newline is added)
_ngh_value() {
  if [[ $1 == newline ]]; then
    printf '4\n5'
  else
    printf '%s' "$1"
  fi
}

Describe "naming.lib.sh"

  Describe "T-LIB-NLD: loading naming.lib.sh"
    Describe "Given: a new shell without the naming variables"
      Describe "When: naming.lib.sh is sourced"
        It "Then: [Normal] T-LIB-NLD-01: puts the cache directory under DECKRD_LOCAL_DATA"
          When call _nld_source_and_print "export DECKRD_LOCAL_DATA=/deckrd-data" _FILENAME_CACHE_DIR
          The status should equal 0
          The output should equal "/deckrd-data/cache/filenames"
        End

        It "Then: [Normal] T-LIB-NLD-02: keeps a preset _FILENAME_CACHE_DIR"
          When call _nld_source_and_print "_FILENAME_CACHE_DIR=/deckrd-preset" _FILENAME_CACHE_DIR
          The status should equal 0
          The output should equal "/deckrd-preset"
        End

        It "Then: [Normal] T-LIB-NLD-03: the retry limit defaults to 5"
          When call _nld_source_and_print ":" NAMING_MAX_RETRIES
          The status should equal 0
          The output should equal "5"
        End
      End
    End
  End

  Describe "T-LIB-NHR: hacker_random"
    Describe "Given: the default hackers.dic exists"
      Describe "When: hacker_random is called with no arguments"
        It "Then: [Normal] T-LIB-NHR-02: the return value is an entry in hackers.dic"
          result=$(hacker_random)
          When call grep -qx "$result" "$_NHR_DECKRD_DIC"
          The status should equal 0
        End
      End
    End

    Describe "Given: a nonexistent file path is given"
      Describe "When: hacker_random is given a nonexistent path"
        It "Then: [Error] T-LIB-NHR-03: returns status=1 and prints an error message to stderr"
          When call hacker_random "/no/such/file.dic"
          The status should equal 1
          The error should include "file not found"
        End
      End
    End

    Describe "Given: a custom .dic file is prepared"
      Before "setup_tmpdir"
      After "teardown_tmpdir"

      Describe "When: hacker_random is given the custom file"
        It "Then: [Normal] T-LIB-NHR-04: returns an entry in the file"
          custom_dic=$(_nhr_write_dic "custom.dic" "# comment" "alice" "bob")
          result=$(hacker_random "$custom_dic")
          When call grep -qx "$result" "$custom_dic"
          The status should equal 0
          The value "$result" should not start with "#"
        End
      End
    End

    Describe "Given: the environment variables, current directory and load path differ"
      Before "setup_tmpdir"
      After "teardown_tmpdir"

      Describe "When: called with no arguments after setting a nonexistent PROJECT_ROOT"
        It "Then: [Normal] T-LIB-NHR-05: returns status=0 and a non-empty name"
          export PROJECT_ROOT=/no/such/project
          When call hacker_random
          The status should equal 0
          The output should not equal ""
        End
      End

      Describe "When: sourced after exporting SKILL_ROOT of another skill without a dictionary"
        It "Then: [Normal] T-LIB-NHR-06: returns an entry of the hackers.dic of deckrd"
          mkdir -p "${NAMING_TMPDIR}/other-skill"
          result=$(_nhr_fresh_hacker_random "export SKILL_ROOT='${NAMING_TMPDIR}/other-skill'" "${_RUNTIME_LIBS_DIR}/naming.lib.sh")
          When call grep -qx "$result" "$_NHR_DECKRD_DIC"
          The status should equal 0
        End
      End

      Describe "When: sourced by a relative path, then called after cd to another directory"
        It "Then: [Normal] T-LIB-NHR-07: returns an entry of the hackers.dic of deckrd"
          result=$(_nhr_fresh_hacker_random "cd '${_RUNTIME_LIBS_DIR}'" "./naming.lib.sh" "cd '${NAMING_TMPDIR}'")
          When call grep -qx "$result" "$_NHR_DECKRD_DIC"
          The status should equal 0
        End
      End

      Describe "When: sourced through a link placed in another skill"
        It "Then: [Normal] T-LIB-NHR-08: returns an entry of the dictionary of the skill where the link is placed"
          Skip if "real links cannot be created" _nhr_symlink_unsupported
          linked_lib=$(_nhr_setup_linked_skill "skillB" "zeta")
          When call _nhr_fresh_hacker_random "" "$linked_lib"
          The status should equal 0
          The output should equal "zeta"
        End
      End
    End

    Describe "Given: the dictionary cannot be used as name candidates"
      Before "setup_tmpdir"
      After "teardown_tmpdir"

      Describe "When: naming.lib.sh copied to a place without assets is sourced and called with no arguments"
        It "Then: [Error] T-LIB-NHR-09: returns status=1 and prints the resolved path and a symlink hint to stderr"
          mkdir -p "${NAMING_TMPDIR}/skillC/scripts/libs"
          cp "${_RUNTIME_LIBS_DIR}/naming.lib.sh" "${NAMING_TMPDIR}/skillC/scripts/libs/naming.lib.sh"
          When call _nhr_fresh_hacker_random "" "${NAMING_TMPDIR}/skillC/scripts/libs/naming.lib.sh"
          The status should equal 1
          The output should equal ""
          The error should include "file not found"
          The error should include "skillC/scripts/libs/../../assets/dic/hackers.dic"
          The error should include "$_NHR_SYMLINK_HINT_KEYWORD"
        End
      End

      Describe "When: given a dictionary that became a text file with one link-target path line"
        It "Then: [Error] T-LIB-NHR-10: returns status=1, prints no name, and prints a symlink hint to stderr"
          linktext_dic=$(_nhr_write_dic "linktext.dic" "../../../../deckrd/skills/deckrd/assets/dic/hackers.dic")
          When call hacker_random "$linktext_dic"
          The status should equal 1
          The output should equal ""
          The error should include "$_NHR_SYMLINK_HINT_KEYWORD"
        End
      End
    End

    Describe "Given: a dictionary with only one valid entry excluding comments and empty lines"
      Before "setup_tmpdir"
      After "teardown_tmpdir"

      Describe "When: given a dictionary with only one path after comments and empty lines"
        It "Then: [Edge] T-LIB-NHR-11: returns status=1, prints no name, and prints a symlink hint to stderr"
          commented_dic=$(_nhr_write_dic "commented.dic" "# header" "" "../dic/hackers.dic")
          When call hacker_random "$commented_dic"
          The status should equal 1
          The output should equal ""
          The error should include "$_NHR_SYMLINK_HINT_KEYWORD"
        End
      End

      Describe "When: given a dictionary with only one entry that has no /"
        It "Then: [Edge] T-LIB-NHR-12: that entry is returned as the name"
          solo_dic=$(_nhr_write_dic "solo.dic" "# c" "solo")
          When call hacker_random "$solo_dic"
          The status should equal 0
          The output should equal "solo"
        End
      End

      Describe "When: given a dictionary with only one entry starting with -"
        It "Then: [Edge] T-LIB-NHR-13: is not treated as an option of shuf and that entry is returned as the name"
          dash_dic=$(_nhr_write_dic "dash.dic" "--help")
          When call hacker_random "$dash_dic"
          The status should equal 0
          The output should equal "--help"
        End
      End
    End

    Describe "Given: an environment that prevents drawing a name or resolving the dictionary path"
      Before "setup_tmpdir"
      After "teardown_tmpdir"

      Describe "When: called with no arguments while shuf fails"
        It "Then: [Error] T-LIB-NHR-14: returns status=1 and prints no name"
          When call _nhr_fresh_hacker_random "" "${_RUNTIME_LIBS_DIR}/naming.lib.sh" "shuf() { return 1; }"
          The status should equal 1
          The output should equal ""
        End
      End

      Describe "When: CDPATH is set, then sourced by a relative path and called with no arguments"
        It "Then: [Edge] T-LIB-NHR-15: returns an entry of the hackers.dic of deckrd"
          skill_dir="${_RUNTIME_LIBS_DIR}/../.."
          result=$(_nhr_fresh_hacker_random "cd '${skill_dir}'; export CDPATH='${skill_dir}'" "scripts/libs/naming.lib.sh")
          When call grep -qx "$result" "$_NHR_DECKRD_DIC"
          The status should equal 0
        End
      End
    End

    Describe "Given: boundary dictionary inputs"
      Before "setup_tmpdir"
      After "teardown_tmpdir"

      It "Then: [Edge] T-LIB-NHR-16: an empty path argument falls back to the default dictionary"
        result=$(hacker_random "")
        When call grep -qx "$result" "$_NHR_DECKRD_DIC"
        The status should equal 0
      End

      It "Then: [Error] T-LIB-NHR-17: a 0-byte dictionary returns 1 with 'no entries'"
        : >"${NAMING_TMPDIR}/empty.dic"
        When call hacker_random "${NAMING_TMPDIR}/empty.dic"
        The status should equal 1
        The output should equal ""
        The error should include "no entries found"
      End

      It "Then: [Error] T-LIB-NHR-18: a dictionary of only comments and whitespace lines returns 1"
        blank_dic=$(_nhr_write_dic "blank.dic" "# c" "" "   " "  # indented")
        When call hacker_random "$blank_dic"
        The status should equal 1
        The error should include "no entries found"
      End

      It "Then: [Error] T-LIB-NHR-19: a directory given as the dictionary returns 1"
        When call hacker_random "$NAMING_TMPDIR"
        The status should equal 1
        The error should include "file not found"
      End

      It "Then: [Edge] T-LIB-NHR-21: two entries are accepted even when one holds a /"
        path_dic=$(_nhr_write_dic "two.dic" "a/b" "c")
        When call hacker_random "$path_dic"
        The status should equal 0
        The output should match pattern "a/b|c"
      End

      It "Then: [Edge] T-LIB-NHR-20: an entry without a trailing newline is read"
        printf 'solo' >"${NAMING_TMPDIR}/no_newline.dic"
        When call hacker_random "${NAMING_TMPDIR}/no_newline.dic"
        The status should equal 0
        The output should equal "solo"
      End
    End
  End

  Describe "T-LIB-NAR: adjective_random"
    Describe "Given: the _ADJECTIVES array is defined"
      Describe "When: adjective_random is called with no arguments"
        It "Then: [Normal] T-LIB-NAR-03: the return value is a word in the _ADJECTIVES array"
          _check_in_adjectives() {
            local word
            for word in "${_ADJECTIVES[@]}"; do
              [[ "$word" == "$1" ]] && return 0
            done
            return 1
          }
          result=$(adjective_random)
          When call _check_in_adjectives "$result"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-NAR-04: calling 30 times returns 2 or more distinct values (randomness)"
          result=$(for _ in $(seq 1 30); do adjective_random; done | sort -u | wc -l | tr -d ' ')
          When call test "$result" -gt 1
          The status should equal 0
        End
      End
    End

    Describe "Given: the _ADJECTIVES array is empty"
      Describe "When: adjective_random is called"
        It "Then: [Error] T-LIB-NAR-05: returns status=1 with an error and no output"
          _ADJECTIVES=()
          When call adjective_random
          The status should equal 1
          The output should equal ""
          The error should equal "Error: adjective_random: _ADJECTIVES array is empty"
        End
      End
    End
  End

  Describe "T-LIB-NGH: generate_hash"
    Describe "Given: generate_hash is sourced"
      Describe "When: generate_hash is called with a valid length"
        Describe "Then: [T-01-01-01] - prints a hash of that length and returns 0"
          Parameters
            default 4
            1 1
            64 64
          End

          It "[Normal] T-LIB-NGH-01: length argument $1 prints $2 hex characters and returns 0"
            When call _ngh_hash_ok "$1" "$2"
            The status should equal 0
          End
        End
      End

      Describe "When: generate_hash 16 is called twice"
        Describe "Then: [T-01-01-04] - the two outputs differ"
          It "[Normal] T-LIB-NGH-04: the second output differs from the first"
            first=$(generate_hash 16)
            second=$(generate_hash 16)
            When call test "$first" != "$second"
            The status should equal 0
          End
        End
      End
    End

    Describe "Given: an invalid length is given"
      Describe "When: generate_hash is called with a rejected length"
        Describe "Then: [T-01-02-01] - prints one error line with the length in %q form and returns 1"
          Parameters
            0 0
            abc abc
            65 65
            "" "''"
            9223372036854775809 9223372036854775809
            18446744073709551617 18446744073709551617
            newline "\$'4\\n5'"
            "4 5" '4\ 5'
            04 04
            +4 +4
            -1 -1
            100 100
          End

          It "[Error] T-LIB-NGH-05: length $1 is rejected with 'length must be an integer from 1 to 64: $2'"
            When call generate_hash "$(_ngh_value "$1")"
            The status should equal 1
            The output should equal ""
            The lines of error should equal 1
            The error should include "generate_hash"
            The error should include "length must be an integer from 1 to 64: $2"
          End
        End
      End
    End

    Describe "Given: sha256sum fails and the caller has pipefail off"
      Describe "When: generate_hash is called with no argument"
        Describe "Then: [T-01-05-01] - prints one error line and returns 1"
          It "[Error] T-LIB-NGH-12: a sha256sum failure returns 1 with one error line and no output"
            set +o pipefail
            # shellcheck disable=SC2329
            sha256sum() {
              echo "sha256sum: stub failure" >&2
              return 1
            }
            When call generate_hash
            The status should equal 1
            The output should equal ""
            The lines of error should equal 1
            The error should equal "Error: generate_hash: sha256sum failed"
          End
        End
      End
    End

    Describe "Given: sha256sum fails without reading stdin and the caller ignores SIGPIPE"
      _ngh_setup_marker() { _NGH_MARKER_DIR=$(make_spec_tmpdir deckrd-ngh); }
      _ngh_teardown_marker() { rm -rf "${_NGH_MARKER_DIR}"; }
      Before "_ngh_setup_marker"
      After "_ngh_teardown_marker"

      Describe "When: generate_hash is called with no argument"
        Describe "Then: [T-01-07-01] - prints one error line and returns 1"
          Parameters
            off +o
            on -o
          End

          It "[Error] T-LIB-NGH-16: with pipefail $1, returns 1 with one error line and no output"
            trap '' PIPE
            set "$2" pipefail
            # shellcheck disable=SC2329
            sha256sum() {
              exec 0<&-
              : >"${_NGH_MARKER_DIR}/stdin-closed"
              return 1
            }
            # Holds the writer back until stdin is closed (bounded to about 5 s)
            # shellcheck disable=SC2329
            date() {
              local i
              for ((i = 0; i < 100; i++)); do
                [[ -e "${_NGH_MARKER_DIR}/stdin-closed" ]] && break
                sleep 0.05
              done
              printf '%s' '000000000'
            }
            When call generate_hash
            The status should equal 1
            The output should equal ""
            The lines of error should equal 1
            The error should equal "Error: generate_hash: sha256sum failed"
          End
        End
      End
    End

    Describe "Given: sha256sum succeeds but prints no sha256"
      Describe "When: generate_hash is called with no argument"
        Describe "Then: [T-01-06-01] - prints one error line and returns 1"
          It "[Error] T-LIB-NGH-15: an empty sha256sum output returns 1 with one error line and no output"
            # shellcheck disable=SC2329
            sha256sum() { cat > /dev/null; }
            When call generate_hash
            The status should equal 1
            The output should equal ""
            The lines of error should equal 1
            The error should equal "Error: generate_hash: sha256sum failed"
          End
        End
      End
    End

    Describe "Given: _generate_filename builds its hash part"
      Describe "When: generate_hash is replaced by a stub that prints its argument count"
        Describe "Then: [T-01-04-01] - _generate_filename uses the stub output, called with no argument"
          It "[Normal] T-LIB-NGH-11: the hash part of the name is the stub output h0"
            # shellcheck disable=SC2329
            generate_hash() { printf 'h%d' "$#"; }
            When call _generate_filename myfile doc
            The status should equal 0
            The output should match pattern "myfile-*-??????-??????-h0-doc"
          End
        End
      End

      Describe "When: only the date +%N call of generate_hash fails"
        Describe "Then: [T-01-02-01] - still prints a full name and returns 0"
          It "[Edge] T-LIB-NGH-14: a date +%N failure returns 0 with a full name and no error"
            # shellcheck disable=SC2329
            date() {
              case "${1}" in
                +%N) return 1 ;;
                *) printf '%s' '260101-000000' ;;
              esac
            }
            When call _generate_filename myfile doc
            The status should equal 0
            The output should match pattern "myfile-*-260101-000000-????-doc"
            The error should equal ""
          End
        End
      End

      Describe "When: generate_hash fails"
        Describe "Then: [T-01-01-01] - _generate_filename returns 1 and prints no name"
          It "[Error] T-LIB-NGH-13: a generate_hash failure returns 1 with no output"
            # shellcheck disable=SC2329
            generate_hash() { return 1; }
            When call _generate_filename myfile doc
            The status should equal 1
            The output should equal ""
          End
        End
      End
    End
  End

  Describe "T-LIB-NGF: generate_filename"
    Describe "Given: PROJECT_ROOT is set and hackers.dic exists"
      Before "PROJECT_ROOT=${SHELLSPEC_PROJECT_ROOT}"

      Describe "When: generate_filename is given a slug and a postfix"
        It "Then: [Normal] T-LIB-NGF-03: the output matches the <slug>-<token>-<timestamp>-<hash>-<postfix> format"
          When call generate_filename "myfile" "doc"
          The status should equal 0
          The output should match pattern "myfile-[a-z0-9-][a-z0-9-]*-[0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-doc"
        End
      End
    End

    Describe "Given: the default hackers.dic cannot be found"
      Before "_NAMING_DIC_DEFAULT=/no/such/assets/dic/hackers.dic"

      Describe "When: generate_filename is called"
        It "Then: [Error] T-LIB-NGF-05: returns status=1"
          When call generate_filename "myfile" "doc"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: the cache directory is set and PROJECT_ROOT is valid"
      Before "setup_naming_cache"
      Before "PROJECT_ROOT=${SHELLSPEC_PROJECT_ROOT}"
      After "teardown_naming_cache"

      Describe "When: generate_filename is called"
        It "Then: [Normal] T-LIB-NGF-06: the cache directory is created"
          When call generate_filename "myfile" "doc"
          The status should equal 0
          The output should not equal ""
          The path "${_FILENAME_CACHE_DIR}" should be directory
        End

        It "Then: [Normal] T-LIB-NGF-07: the generated file name exists in the cache"
          result=$(generate_filename "myfile" "doc")
          The path "${_FILENAME_CACHE_DIR}/${result}" should be exist
        End
      End
    End

    Describe "Given: a name already registered by generate_filename exists (collision avoidance)"
      Before "setup_naming_cache"
      Before "PROJECT_ROOT=${SHELLSPEC_PROJECT_ROOT}"
      After "teardown_naming_cache"

      # Mock: override _generate_filename with a fixed-value sequence
      # The first generate_filename call caches "myfile-fixed-...-doc"
      # On the second generate_filename call the same fixed value is the first candidate and collides ->
      # the second candidate "myfile-other-...-doc" is returned, after 3 candidates in total
      setup_collision_mock() {
        _MOCK_SEQ_FILE="${_FILENAME_CACHE_DIR}/.mock_seq"
        mkdir -p "${_FILENAME_CACHE_DIR}"
        printf '0' >"${_MOCK_SEQ_FILE}"
        # shellcheck disable=SC2329
        _generate_filename() {
          local seq
          seq=$(cat "${_MOCK_SEQ_FILE}")
          printf '%d' $(( seq + 1 )) >"${_MOCK_SEQ_FILE}"
          if [[ "$seq" -le 1 ]]; then
            printf '%s' "myfile-fixed-260101-000000-abcd-doc"
          else
            printf '%s' "myfile-other-260101-000001-1234-doc"
          fi
        }
      }

      # Call generate_filename once to cache "myfile-fixed-...-doc"
      register_first_filename() {
        generate_filename "myfile" "doc" >/dev/null
      }

      Describe "When: registered with generate_filename, then called again while the same candidate is returned"
        Before "setup_collision_mock"
        Before "register_first_filename"

        It "Then: [Normal] T-LIB-NGF-09: retries after a collision and returns the next candidate"
          When call generate_filename "myfile" "doc"
          The status should equal 0
          The output should equal "myfile-other-260101-000001-1234-doc"
          The contents of file "${_MOCK_SEQ_FILE}" should equal "3"
        End

        It "Then: [Normal] T-LIB-NGF-10: the returned file name is registered in the cache"
          result=$(generate_filename "myfile" "doc")
          The path "${_FILENAME_CACHE_DIR}/${result}" should be exist
        End
      End
    End

    Describe "Given: all candidates are registered and the retry limit is exceeded"
      Before "setup_naming_cache"
      After "teardown_naming_cache"

      # Mock: _generate_filename always returns the same fixed value
      # One generate_filename call caches "myfile-fixed-...-doc"
      # Every later call collides on the same value and fails once max_retries is reached
      setup_always_same_mock() {
        mkdir -p "${_FILENAME_CACHE_DIR}"
        # shellcheck disable=SC2329
        _generate_filename() {
          printf '%s' "myfile-fixed-260101-000000-abcd-doc"
        }
        export NAMING_MAX_RETRIES=3
      }

      teardown_always_same_mock() {
        unset NAMING_MAX_RETRIES
      }

      register_fixed_filename() {
        generate_filename "myfile" "doc" >/dev/null
      }

      Describe "When: all candidates are registered until the retry limit is exceeded"
        Before "setup_always_same_mock"
        Before "register_fixed_filename"
        After "teardown_always_same_mock"

        It "Then: [Error] T-LIB-NGF-11: returns status=1 and prints an error to stderr"
          When call generate_filename "myfile" "doc"
          The status should equal 1
          The error should include "max retries"
          The error should include 'slug "myfile"'
        End
      End
    End

    Describe "Given: boundary retry limits and arguments"
      Before "setup_naming_cache"
      After "teardown_naming_cache"

      It "Then: [Edge] T-LIB-NGF-14: a retry limit of 1 is enough when nothing collides"
        NAMING_MAX_RETRIES=1
        When call generate_filename "myfile" "doc"
        The status should equal 0
        The output should start with "myfile-"
      End

      It "Then: [Edge] T-LIB-NGF-15: a retry limit of 1 fails on the first collision"
        NAMING_MAX_RETRIES=1
        _generate_filename() { printf '%s' "same-name"; }
        _try_create_cache_file "same-name"
        When call generate_filename "myfile" "doc"
        The status should equal 1
        The error should include "max retries (1)"
      End

      It "Then: [Error] T-LIB-NGF-19: a cache directory that is a regular file returns status=1"
        : >"${NAMING_TMPDIR}/deckrd-not-a-dir"
        _FILENAME_CACHE_DIR="${NAMING_TMPDIR}/deckrd-not-a-dir"
        When call generate_filename "myfile" "doc"
        The status should equal 1
        The output should equal ""
        The error should be present
      End

      It "Then: [Edge] T-LIB-NGF-16: empty slug and postfix still give the separated format"
        When call generate_filename "" ""
        The status should equal 0
        The output should match pattern "-*-??????-??????-????-"
      End
    End

    Describe "Given: the timestamp date call fails"
      Describe "When: _generate_filename is called"
        Describe "Then: [T-01-01-01] - prints one error line and returns 1"
          It "[Error] T-LIB-NGF-18: a timestamp date failure returns 1 with one error line and no output"
            # shellcheck disable=SC2329
            date() {
              case "${1}" in
                +%N) command date +%N ;;
                *)
                  echo "date: stub failure" >&2
                  return 1
                  ;;
              esac
            }
            When call _generate_filename myfile doc
            The status should equal 1
            The output should equal ""
            The lines of error should equal 1
            The error should equal "Error: _generate_filename: date failed"
          End
        End
      End
    End

    Describe "Given: generate_hash fails"
      Before "setup_naming_cache"
      After "teardown_naming_cache"

      Describe "When: generate_filename is called"
        Describe "Then: [T-02-01-01] - returns 1 and prints no name"
          It "[Error] T-LIB-NGF-17: a generate_hash failure returns 1 with no output and no retry"
            # shellcheck disable=SC2329
            generate_hash() { return 1; }
            When call generate_filename "myfile" "doc"
            The status should equal 1
            The output should equal ""
            The error should equal ""
          End
        End
      End
    End
  End

  Describe "T-LIB-NGFR: generate_filename parallel execution (race condition)"
    Before "setup_naming_cache"
    Before "PROJECT_ROOT=${SHELLSPEC_PROJECT_ROOT}"
    After "teardown_naming_cache"

    # Mock: fix only token and timestamp; $(date +%N) still uses the real clock.
    # With slug/token/timestamp fixed, $base is identical on both calls,
    # so only $RANDOM and $(date +%N) mixed into the hash can make the outputs differ.
    # Freezing +%N as well would leave $RANDOM as the only source of difference, so drawing
    # the same value twice would make the outputs match and fail intermittently. It also avoids relying on bash subshell reseeding.
    # The only remaining uncertainty is a 1/65536 match from folding the hash into 4 hex digits,
    # which the test cannot eliminate because the name format is fixed by the spec.
    setup_fixed_entropy_mock() {
      # shellcheck disable=SC2329
      hacker_random() { printf '%s' 'knuth'; }
      # shellcheck disable=SC2329
      date() {
        case "${1}" in
          +%N) command date +%N ;;
          *) printf '%s' '260101-000000' ;;
        esac
      }
    }

    # Run generate_filename in parallel and write each generated name to the result file, one per line.
    # The implementation's printf '%s' emits no newline, so the worker appends it.
    # A worker exits 1 immediately when generate_filename fails, reporting the failure to xargs.
    #
    # @arg $1 int    Parallelism (xargs -P)
    # @arg $2 int    Number of runs
    # @arg $3 int    (optional) NAMING_MAX_RETRIES passed to workers; defaults to the library value
    # @set _PARALLEL_RESULTS string Path of the result file (kept outside the cache)
    # @set _PARALLEL_STATUS  int    Exit code of xargs (123 if any worker fails)
    # @set _PARALLEL_STDERR  string Path of the file collecting worker stderr.
    #                           Kept because the exit code alone cannot tell failure causes
    #                           apart (a wrong path or missing command also yields 123)
    run_parallel_generate() {
      local jobs="${1}"
      local count="${2}"
      local max_retries="${3:-}"
      local retries_export=""
      [[ -n "$max_retries" ]] && retries_export="export NAMING_MAX_RETRIES='${max_retries}'"

      _PARALLEL_RESULTS="${NAMING_TMPDIR}/parallel-results"
      _PARALLEL_STDERR="${NAMING_TMPDIR}/parallel-stderr"
      mkdir -p "${_FILENAME_CACHE_DIR}"
      seq 1 "$count" | xargs -P "$jobs" -I{} bash -c "
        export _FILENAME_CACHE_DIR='${_FILENAME_CACHE_DIR}'
        export PROJECT_ROOT='${SHELLSPEC_PROJECT_ROOT}'
        ${retries_export}
        source '${_RUNTIME_LIBS_DIR}/naming.lib.sh'
        name=\$(generate_filename 'parallel' 'doc') || exit 1
        printf '%s\n' \"\$name\"
      " >"${_PARALLEL_RESULTS}" 2>"${_PARALLEL_STDERR}"
      _PARALLEL_STATUS=$?
    }

    Describe "When: _generate_filename is called twice with token and timestamp fixed"
      Before "setup_fixed_entropy_mock"

      It "Then: [Normal] T-LIB-NGFR-03: returns a different candidate name per call even with the same token/timestamp"
        # $() runs in a subshell, making $RANDOM progression hard to follow, so capture output via a file
        _generate_filename 'parallel' 'doc' >"${NAMING_TMPDIR}/ngfr03-first"
        _generate_filename 'parallel' 'doc' >"${NAMING_TMPDIR}/ngfr03-second"
        first=$(cat "${NAMING_TMPDIR}/ngfr03-first")
        second=$(cat "${NAMING_TMPDIR}/ngfr03-second")
        When call test "$first" != "$second"
        The status should equal 0
      End
    End

    Describe "When: generate_filename is run concurrently with 10 workers x 20 calls"
      Before "run_parallel_generate 10 20"

      # T-LIB-NGFR-04 / -05 are symptom canaries, not guards against the race.
      # Reproducing parallel collisions is probabilistic; both may PASS even with the entropy terms removed from the hash.
      # Only T-LIB-NGFR-03 guards this defect deterministically.
      # This covers the only user-visible symptom, a worker exiting non-zero,
      # at the cost of just one extra parallel run.
      It "Then: [Normal] T-LIB-NGFR-04: all workers succeed and the exit code of xargs is 0"
        When call test "$_PARALLEL_STATUS" -eq 0
        The status should equal 0
      End

      It "Then: [Normal] T-LIB-NGFR-05: 20 file names are generated"
        generated=$(grep -c '^parallel-' "${_PARALLEL_RESULTS}")
        When call test "$generated" -eq 20
        The status should equal 0
      End

      It "Then: [Normal] T-LIB-NGFR-01: the generated file names have no duplicates"
        duplicated=$(sort "${_PARALLEL_RESULTS}" | uniq -d)
        When call test -z "$duplicated"
        The status should equal 0
      End

      It "Then: [Normal] T-LIB-NGFR-02: all generated file names exist in the cache"
        missing=0
        while IFS= read -r name; do
          [[ -f "${_FILENAME_CACHE_DIR}/${name}" ]] || missing=1
        done <"${_PARALLEL_RESULTS}"
        When call test "$missing" -eq 0
        The status should equal 0
      End
    End

    # Pass NAMING_MAX_RETRIES=0 to the workers only. The library default of 5 is left unchanged
    Describe "When: run with 10 workers x 20 calls whose retry limit is 0"
      Before "run_parallel_generate 10 20 0"

      # Example showing the T-LIB-NGFR-04 status check is not vacuous.
      # The exit code alone is 123 even for a wrong source path or a missing command,
      # so check the stderr message to confirm the cause is retry exhaustion
      It "Then: [Error] T-LIB-NGFR-06: retry exhaustion shows up as xargs exit code 123 and on stderr"
        When call test "$_PARALLEL_STATUS" -eq 123
        The status should equal 0
        The contents of file "${_PARALLEL_STDERR}" should include "max retries"
      End
    End

    Describe "When: generate_filename is run with 1 worker x 1 call (minimum parallelism)"
      Before "run_parallel_generate 1 1"

      It "Then: [Edge] T-LIB-NGFR-07: succeeds with 1 result line and 1 cache entry"
        lines=$(wc -l <"${_PARALLEL_RESULTS}" | tr -d ' ')
        cached=$(find "${_FILENAME_CACHE_DIR}" -type f | wc -l | tr -d ' ')
        When call printf '%s %s %s' "$_PARALLEL_STATUS" "$lines" "$cached"
        The output should equal "0 1 1"
      End
    End
  End

  Describe "T-LIB-NTCC: _try_create_cache_file"
    Before "setup_naming_cache"
    After "teardown_naming_cache"

    Describe "Given: the cache directory is set"

      Describe "When: called with a nonexistent file name (new creation)"
        It "Then: [Normal] T-LIB-NTCC-01: returns status=0"
          When call _try_create_cache_file "newfile-test-260101-000000-abcd-doc"
          The status should equal 0
        End

        It "Then: [Normal] T-LIB-NTCC-02: the cache file is created"
          _try_create_cache_file "newfile-test-260101-000000-abcd-doc"
          The path "${_FILENAME_CACHE_DIR}/newfile-test-260101-000000-abcd-doc" should be exist
        End
      End

      Describe "When: called a second time with the same file name (existing file)"
        Before "_try_create_cache_file 'existing-test-260101-000000-abcd-doc'"

        It "Then: [Error] T-LIB-NTCC-03: returns status=1"
          When call _try_create_cache_file "existing-test-260101-000000-abcd-doc"
          The status should equal 1
        End
      End

    End

    Describe "Given: an empty cache directory or file name"
      It "Then: [Error] T-LIB-NTCC-04: an empty cache directory returns 1 with an error"
        _FILENAME_CACHE_DIR=""
        When call _try_create_cache_file "name"
        The status should equal 1
        The error should include "_FILENAME_CACHE_DIR is not set"
      End

      It "Then: [Error] T-LIB-NTCC-06: a cache directory that is a regular file returns 1"
        : >"${NAMING_TMPDIR}/deckrd-not-a-dir"
        _FILENAME_CACHE_DIR="${NAMING_TMPDIR}/deckrd-not-a-dir"
        When call _try_create_cache_file "name"
        The status should equal 1
        The error should be present
      End

      It "Then: [Error] T-LIB-NTCC-05: an empty file name returns 1"
        When call _try_create_cache_file ""
        The status should equal 1
      End
    End
  End

End
