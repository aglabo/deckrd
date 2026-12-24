#!/usr/bin/env bash
# utils.unit.spec.sh - ShellSpec tests for utils.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091
# shellcheck disable=SC2034  # jqexe is assigned per example and read by jq_read
# shellcheck disable=SC1003,SC2286,SC2287,SC2288  # Parameters rows are path data, not commands

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/utils.lib.sh"
. "${SCRIPT}"

# ============================================================================
# Internal helpers (spec-local)
# ============================================================================

# Create an isolated directory to hold fake jq engines
_utils_spec_setup() {
  _UTILS_SPEC_TMPDIR="$(make_spec_tmpdir)"
}

_utils_spec_teardown() {
  [[ -n "${_UTILS_SPEC_TMPDIR:-}" && -d "$_UTILS_SPEC_TMPDIR" ]] && rm -rf "$_UTILS_SPEC_TMPDIR"
  unset _UTILS_SPEC_TMPDIR jqexe
}

# _utils_spec_fake_jq <name> <body> - write an executable fake jq and print its path
_utils_spec_fake_jq() {
  local path="${_UTILS_SPEC_TMPDIR}/$1"
  printf '#!/usr/bin/env bash\n%s\n' "$2" >"$path"
  chmod +x "$path"
  printf '%s' "$path"
}

# Report whether pipefail is enabled in the current shell
_utils_spec_pipefail_state() {
  if [[ -o pipefail ]]; then
    printf 'on'
  else
    printf 'off'
  fi
}

# _utils_spec_make_target <content> - set $target to data.json in the spec tmpdir
#   and write <content> plus a newline to it
_utils_spec_make_target() {
  target="${_UTILS_SPEC_TMPDIR}/data.json"
  printf '%s\n' "$1" >"$target"
}

# _utils_spec_make_dir_target - set $target to dir.json in the spec tmpdir
#   and create it as an empty directory
_utils_spec_make_dir_target() {
  target="${_UTILS_SPEC_TMPDIR}/dir.json"
  mkdir "$target"
}

# _utils_spec_tmp_leftovers - list temp files (`*.tmp.*`) left in the spec tmpdir
_utils_spec_tmp_leftovers() {
  find "$_UTILS_SPEC_TMPDIR" -name '*.tmp.*' -print
}

# _utils_spec_make_empty_target - set $target to data.json in the spec tmpdir as a 0-byte file
_utils_spec_make_empty_target() {
  target="${_UTILS_SPEC_TMPDIR}/data.json"
  : >"$target"
}

# _utils_spec_no_output_error - print the error line write_json_file gives for $target
_utils_spec_no_output_error() {
  printf 'Error: write_json_file: jq produced no output: %s' "$target"
}

# _utils_spec_target_bytes - print the byte size of $target
_utils_spec_target_bytes() {
  wc -c <"$target" | tr -d ' '
}

# _utils_spec_dir_entries - list the entries of the directory $target points to
#   (the trailing `/` makes ls follow a symlink to a directory)
_utils_spec_dir_entries() {
  ls -A "${target}/"
}

# _utils_spec_cannot_symlink - succeed if a real symlink cannot be created here
#   (MSYS may silently copy instead of linking, so the result is checked with -L)
_utils_spec_cannot_symlink() {
  local probe rc=0
  probe="$(make_spec_tmpdir)"
  ln -s "$probe" "${probe}/link" 2>/dev/null
  [[ -L "${probe}/link" ]] && rc=1
  rm -rf "$probe"
  return "$rc"
}

# _utils_spec_is_tmp_of <target> - succeed if the subject ($_utils_spec_is_tmp_of)
#   is "<target>.tmp.XXXXXX" as made by mktemp (6 chars of [A-Za-z0-9]);
#   used with `should satisfy`
_utils_spec_is_tmp_of() {
  local subject="${_utils_spec_is_tmp_of:-}"
  [[ "$subject" == "$1".tmp.* && "${subject#"$1".tmp.}" =~ ^[A-Za-z0-9]{6}$ ]]
}

# _utils_spec_jq_empty_stdin - run jq_read with a 0-byte stdin
_utils_spec_jq_empty_stdin() {
  jq_read . </dev/null
}

# _utils_spec_write_empty_target - call write_json_file with an empty target inside the spec tmpdir
_utils_spec_write_empty_target() {
  (cd "$_UTILS_SPEC_TMPDIR" && write_json_file "" -n '{}')
}

Describe "utils.lib.sh"

  Before "_utils_spec_setup"
  After "_utils_spec_teardown"

  Describe "T-LIB-UJR: jq_read"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-UJR-01-01: output with CR is normalized to LF only"
        jqexe="$(_utils_spec_fake_jq crlf "printf 'a\r\nb\r\n'")"
        When call jq_read .
        The status should equal 0
        The output should equal "a
b"
      End

      It "Then: [Normal] T-LIB-UJR-01-02: output without CR passes through as is"
        jqexe="$(_utils_spec_fake_jq lf "printf 'a\nb\n'")"
        When call jq_read .
        The status should equal 0
        The output should equal "a
b"
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-UJR-02-01: when jq exits non-zero, the same exit code is returned"
        jqexe="$(_utils_spec_fake_jq fail3 'exit 3')"
        When call jq_read .
        The status should equal 3
      End

      It "Then: [Error] T-LIB-UJR-02-02: returns non-zero even if the caller has not set pipefail"
        set +o pipefail
        jqexe="$(_utils_spec_fake_jq fail5 'exit 5')"
        When call jq_read .
        The status should equal 5
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-UJR-03-01: does not change the caller's pipefail setting"
        set +o pipefail
        jqexe="$(_utils_spec_fake_jq ok "printf 'ok\n'")"
        jq_read . >/dev/null
        When call _utils_spec_pipefail_state
        The status should equal 0
        The output should equal "off"
      End
    End


    Describe "When: edge cases (empty input)"
      It "Then: [Edge] T-LIB-UJR-03-02: empty stdin gives empty output and status 0"
        jqexe=jq
        When call _utils_spec_jq_empty_stdin
        The status should equal 0
        The entire output should equal ""
      End
    End
  End

  # Target: normalize_dir_path
  # Responsibility: unify directory path separators to `/`, collapse repeated `/`
  # and strip a trailing `/` (the root `/` is kept).
  Describe "T-LIB-NDP: normalize_dir_path"

    Describe "When: normal cases"
      Parameters
        'a\b\c' 'a/b/c'
        '/tmp/x/' '/tmp/x'
        'C:\Users\x\' 'C:/Users/x'
        '/a//b///c' '/a/b/c'
        '//server/share/project' '//server/share/project'
        '\\server\share\project\' '//server/share/project'
        '//server//share///x/' '//server/share/x'
      End

      It "Then: [Normal] T-LIB-NDP-01-01: $1 is normalized to $2"
        When call normalize_dir_path "$1"
        The status should equal 0
        The output should equal "$2"
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-NDP-02-01: prints an empty line and exits with status 0 even without arguments"
        # nounset makes a bare `$1` reference fail, so the missing-argument guard is exercised
        Set 'nounset:on'
        When call normalize_dir_path
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End
    End

    Describe "When: edge cases"
      Parameters
        '/' '/'
        '//' '/'
        '///a//b' '/a/b'
        'C:\' 'C:'
        '' ''
        '   ' '   '
        '  a\b  ' '  a/b  '
        'a//' 'a'
      End

      It "Then: [Edge] T-LIB-NDP-03-01: $1 is normalized to $2"
        When call normalize_dir_path "$1"
        The status should equal 0
        The output should equal "$2"
      End
    End

  End

  # Target: strip_suffix
  # Responsibility: remove one trailing occurrence of a literal suffix from the
  # whole string with pure parameter expansion.
  Describe "T-LIB-SSF: strip_suffix"

    Describe "When: normal cases"
      Parameters
        'rules/.gitignore.org' '.org' 'rules/.gitignore'
        'a.md' '.org' 'a.md'
      End

      It "Then: [Normal] T-LIB-SSF-01-01: removing $2 from $1 gives $3"
        When call strip_suffix "$1" "$2"
        The status should equal 0
        The output should equal "$3"
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-SSF-02-01: an empty suffix removes nothing and exits with status 0"
        When call strip_suffix 'a.md' ''
        The status should equal 0
        The output should equal "a.md"
        The stderr should equal ""
      End
    End

    Describe "When: edge cases"
      Parameters
        'rules.org/a.md' '.org' 'rules.org/a.md'
        'a.org.org' '.org' 'a.org'
        'a.md' '*' 'a.md'
        'a.md' '.m?' 'a.md'
        '' '.org' ''
        '.org' '.org' ''
        'org' '.org' 'org'
        ' a.org ' '.org' ' a.org '
      End

      It "Then: [Edge] T-LIB-SSF-03-01: removing $2 from $1 gives $3"
        When call strip_suffix "$1" "$2"
        The status should equal 0
        The output should equal "$3"
      End
    End

  End

  # Target: write_json_file
  # Responsibility: write jq_read output to a temp file next to the target and
  # replace the target with mv -f, leaving the target intact on failure.
  Describe "T-LIB-WJF: write_json_file"

    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-WJF-01-01: the existing target content is replaced by the output of a separate input (-n)"
        _utils_spec_make_target '{"a":1}'
        When call write_json_file "$target" -c -n '{"b":2}'
        The status should equal 0
        The contents of file "$target" should equal '{"b":2}'
        The result of function _utils_spec_tmp_leftovers should equal ""
      End

      It "Then: [Normal] T-LIB-WJF-01-02: even when target itself is the input, it is replaced after reading"
        _utils_spec_make_target '{"a":1}'
        # shellcheck disable=SC2016  # $x is a jq variable
        When call write_json_file "$target" -c --arg x 1 '.x = $x' "$target"
        The status should equal 0
        The contents of file "$target" should equal '{"a":1,"x":"1"}'
        The result of function _utils_spec_tmp_leftovers should equal ""
      End

      It "Then: [Normal] T-LIB-WJF-01-03: a tmp made in the same directory by mktemp \"\${target}.tmp.XXXXXX\" replaces target via mv -f"
        _utils_spec_make_target '{"a":1}'
        mktemp_args="${_UTILS_SPEC_TMPDIR}/mktemp.args"
        mktemp_out="${_UTILS_SPEC_TMPDIR}/mktemp.out"
        mv_args="${_UTILS_SPEC_TMPDIR}/mv.args"
        # shellcheck disable=SC2329  # shadows the external mktemp for this example
        mktemp() {
          local out
          printf '%s\n' "$@" >"$mktemp_args"
          out="$(command mktemp "$@")" || return
          printf '%s\n' "$out" >"$mktemp_out"
          printf '%s\n' "$out"
        }
        # shellcheck disable=SC2329  # shadows the external mv for this example
        mv() {
          printf '%s\n' "$@" >"$mv_args"
          command mv "$@"
        }
        When call write_json_file "$target" -c -n '{"b":2}'
        The status should equal 0
        The lines of contents of file "$mktemp_args" should equal 1
        The line 1 of contents of file "$mktemp_args" should equal "${target}.tmp.XXXXXX"
        The line 1 of contents of file "$mv_args" should equal "-f"
        The line 2 of contents of file "$mv_args" should equal "$(cat "$mktemp_out" 2>/dev/null)"
        The line 2 of contents of file "$mv_args" should satisfy _utils_spec_is_tmp_of "$target"
        The line 3 of contents of file "$mv_args" should equal "$target"
        The contents of file "$target" should equal '{"b":2}'
      End

      It "Then: [Normal] T-LIB-WJF-01-04: the temp printed by make_temp_beside for target replaces target"
        _utils_spec_make_target '{"a":1}'
        beside_arg="${_UTILS_SPEC_TMPDIR}/beside.arg"
        # shellcheck disable=SC2329  # shadows make_temp_beside for this example
        make_temp_beside() {
          printf '%s\n' "$1" >"$beside_arg"
          : >"$1.spy"
          printf '%s\n' "$1.spy"
        }
        When call write_json_file "$target" -c -n '{"b":2}'
        The status should equal 0
        The contents of file "$beside_arg" should equal "$target"
        The contents of file "$target" should equal '{"b":2}'
        The path "${target}.spy" should not be exist
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-WJF-02-01: when jq_read fails on an invalid filter, returns 1, keeps target, and leaves no tmp"
        _utils_spec_make_target '{"a":1}'
        When call write_json_file "$target" -c '.[' "$target"
        The status should equal 1
        The contents of file "$target" should equal '{"a":1}'
        The result of function _utils_spec_tmp_leftovers should equal ""
        The stderr should be present
      End

      It "Then: [Error] T-LIB-WJF-02-02: when mv fails, returns 1, keeps target, leaves no tmp, and prints nothing itself"
        _utils_spec_make_target '{"a":1}'
        # shellcheck disable=SC2329  # shadows the external mv for this example
        mv() { return 1; }
        When call write_json_file "$target" -c -n '{"b":2}'
        The status should equal 1
        The contents of file "$target" should equal '{"a":1}'
        The result of function _utils_spec_tmp_leftovers should equal ""
        The stderr should equal ""
      End

      It "Then: [Error] T-LIB-WJF-02-03: when target is an existing directory, returns 1, leaves the directory content unchanged, and leaves no tmp"
        _utils_spec_make_dir_target
        printf 'x\n' >"$target/keep.txt"
        When call write_json_file "$target" -c -n '{"b":2}'
        The status should equal 1
        The result of function _utils_spec_dir_entries should equal "keep.txt"
        The contents of file "$target/keep.txt" should equal "x"
        The result of function _utils_spec_tmp_leftovers should equal ""
        The stderr should equal ""
      End

      It "Then: [Error] T-LIB-WJF-02-04: when target is an existing directory, does not call jq_read and creates no tmp"
        _utils_spec_make_dir_target
        called="${_UTILS_SPEC_TMPDIR}/jq.called"
        # spy jq: records the call, then runs the real jq
        jqexe="$(_utils_spec_fake_jq spy ": >'${called}'; exec jq \"\$@\"")"
        When call write_json_file "$target" -c -n '{"b":2}'
        The status should equal 1
        The path "$called" should not be exist
        The result of function _utils_spec_tmp_leftovers should equal ""
      End

      It "Then: [Error] T-LIB-WJF-02-05: when make_temp_beside fails, returns 1, does not call jq_read, keeps target, and leaves no tmp"
        _utils_spec_make_target '{"a":1}'
        called="${_UTILS_SPEC_TMPDIR}/jq.called"
        # spy jq: records the call, then runs the real jq
        jqexe="$(_utils_spec_fake_jq spy ": >'${called}'; exec jq \"\$@\"")"
        # shellcheck disable=SC2329  # shadows make_temp_beside for this example
        make_temp_beside() { return 1; }
        When call write_json_file "$target" -c -n '{"b":2}'
        The status should equal 1
        The contents of file "$target" should equal '{"a":1}'
        The path "$called" should not be exist
        The result of function _utils_spec_tmp_leftovers should equal ""
        The stderr should equal ""
      End

      It "Then: [Error] T-LIB-WJF-02-07: when the target is 0 bytes and is the input, returns 1 with the no-output error, keeps 0 bytes, and leaves no tmp"
        _utils_spec_make_empty_target

        When call write_json_file "$target" -c '.a=1' "$target"
        The status should equal 1
        The stderr should equal "$(_utils_spec_no_output_error)"
        The result of function _utils_spec_target_bytes should equal "0"
        The result of function _utils_spec_tmp_leftovers should equal ""
      End

      It "Then: [Error] T-LIB-WJF-02-08: when the target is only a newline and is the input, returns 1 with the no-output error, keeps the newline, and leaves no tmp"
        _utils_spec_make_target ''

        When call write_json_file "$target" -c '.a=1' "$target"
        The status should equal 1
        The stderr should equal "$(_utils_spec_no_output_error)"
        The result of function _utils_spec_target_bytes should equal "1"
        The result of function _utils_spec_tmp_leftovers should equal ""
      End

      It "Then: [Error] T-LIB-WJF-02-09: when a valid target is the input and the filter yields nothing, returns 1 with the no-output error, keeps the target, and leaves no tmp"
        _utils_spec_make_target '{"a":1}'
        When call write_json_file "$target" -c 'empty' "$target"
        The status should equal 1
        The stderr should equal "$(_utils_spec_no_output_error)"
        The contents of file "$target" should equal '{"a":1}'
        The result of function _utils_spec_tmp_leftovers should equal ""
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-WJF-03-01: when target itself is invalid JSON and is the input, returns 1 and does not truncate target"
        _utils_spec_make_target 'not json'
        When call write_json_file "$target" -c '.x = 1' "$target"
        The status should equal 1
        The contents of file "$target" should equal 'not json'
        The result of function _utils_spec_tmp_leftovers should equal ""
        The stderr should be present
      End

      It "Then: [Edge] T-LIB-WJF-03-02: when target does not exist, it is created"
        target="${_UTILS_SPEC_TMPDIR}/new.json"
        When call write_json_file "$target" -c -n '{"k":"v"}'
        The status should equal 0
        The contents of file "$target" should equal '{"k":"v"}'
        The result of function _utils_spec_tmp_leftovers should equal ""
      End

      It "Then: [Edge] T-LIB-WJF-03-05: when the target is 0 bytes and -n produces output, it is replaced, returns 0, and leaves no tmp"
        _utils_spec_make_empty_target

        When call write_json_file "$target" -c -n '{"b":2}'
        The status should equal 0
        The contents of file "$target" should equal '{"b":2}'
        The result of function _utils_spec_tmp_leftovers should equal ""
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-WJF-03-03: when target is a symlink to a directory, returns 1, leaves the link destination content unchanged, and leaves no tmp"
        Skip if "symlinks cannot be created" _utils_spec_cannot_symlink
        realdir="${_UTILS_SPEC_TMPDIR}/realdir"
        target="${_UTILS_SPEC_TMPDIR}/link.json"
        mkdir "$realdir"
        printf 'x\n' >"$realdir/keep.txt"
        ln -s "$realdir" "$target"
        When call write_json_file "$target" -c -n '{"b":2}'
        The status should equal 1
        The path "$target" should be symlink
        The result of function _utils_spec_dir_entries should equal "keep.txt"
        The contents of file "$realdir/keep.txt" should equal "x"
        The result of function _utils_spec_tmp_leftovers should equal ""
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-WJF-03-04: when the parent directory of target does not exist, mktemp fails, returns 1, and creates nothing"
        target="${_UTILS_SPEC_TMPDIR}/missing/new.json"
        When call write_json_file "$target" -c -n '{"k":"v"}'
        The status should equal 1
        The path "${_UTILS_SPEC_TMPDIR}/missing" should not be exist
        The result of function _utils_spec_tmp_leftovers should equal ""
        The stderr should be present
      End
    End


    Describe "When: error cases (empty target)"
      It "Then: [Error] T-LIB-WJF-02-06: an empty target path returns 1 and leaves no tmp"
        When call _utils_spec_write_empty_target
        The status should equal 1
        The stderr should be present
        The result of function _utils_spec_tmp_leftovers should equal ""
      End
    End
  End

  Describe "T-LIB-UDI: drain_input"
    # _utils_spec_drain_rest - Read one line, drain the rest, then report what is left
    _utils_spec_drain_rest() {
      local first rest=''
      {
        IFS= read -r first
        drain_input || return 1
        IFS= read -r rest || true
      } < <(printf "$1")
      printf '%s|%s' "$first" "$rest"
    }

    Describe "Given: input remains after the first line"
      Parameters
        '01' 'newline-terminated lines' 'a\nb\nc\n'
        '02' 'NUL-delimited fields' 'a\nb\0c\0'
        '03' 'no final delimiter' 'a\nb'
        '04' 'nothing more' 'a\n'
      End

      Describe "When: drain_input is called"
        It "Then: [Normal] T-LIB-UDI-01-$1: $2 are consumed and it returns 0"
          When call _utils_spec_drain_rest "$3"
          The status should equal 0
          The output should equal "a|"
          The stderr should equal ""
        End
      End
    End
  End

End
