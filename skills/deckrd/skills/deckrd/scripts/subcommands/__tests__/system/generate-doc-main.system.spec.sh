#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/system/generate-doc-main.system.spec.sh
# @(#) : ShellSpec system tests for main in generate-doc.sh
#
# System test design:
#   - Automates the manual system tests TK-G3 / TK-G4 (docs/.deckrd/deckrd/libs/workspaces/205-208-tasks.md).
#     The measured values from the manual runs stay in the Evidence section of that file.
#   - The start path is the same as generate-doc-main.functional.spec.sh, but no AI CLI stub
#     is put in place. The point of this file is to use the real AI CLI and the real jq / jaq as they are,
#     and that is what separates system (the whole, including the runtime environment) from functional.
#   - With the default SKIP_INTEGRATION_TESTS=1 every case is skipped.
#     `pnpm run test:sh system` sets it to 0, and only then do the cases run.
#     When naming the spec file directly, add `--integration`.
#   - All write targets are confined to a tmpdir. The real AI really responds,
#     so without pointing DECKRD_DOCS at the tmpdir the repository's own docs/.deckrd would be polluted.
#   - stdin comes from /dev/null. This keeps the `elif [[ ! -t 0 ]]` branch of main from
#     hanging on `config_set "context_input" "$(cat)"`.
#   - CLAUDECODE is unset before starting. Starting the claude CLI nested inside
#     Claude Code changes its behavior (same handling as ai-runner.system.spec.sh).
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2287

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# The code under test starts ${SUBCOMMANDS_DIR}/generate-doc.sh as a subprocess.
# main is inside the guard, so it is not loaded by source.

# ============================================================================
# Internal helpers
# ============================================================================

# Constants

# _AI_TIMEOUT_SEC - timeout in seconds passed to run_ai
#
# The default of resolve_ai_timeout is 300 seconds, but measured runs of @requirements (sonnet) take
# 150 seconds on success and 255 seconds via jaq, and one run ended with exit 124 at the default
# (205-208-tasks.md, "out of scope of this issue"). The default is too narrow for the measured range
# and would make the test flaky, so this file widens it explicitly.
readonly _AI_TIMEOUT_SEC=600

# _SESSION_ACTIVE - active in session.json. The source of deckrd_base
#
# config_init builds deckrd_base as "${DECKRD_DOCS}/${active}".
# DECKRD_DOCS points at the tmpdir, so this value only expands inside the tmpdir.
readonly _SESSION_ACTIVE='deckrd/skill-runners'

# _SESSION_AI_MODEL - ai_model in session.json. Used to match against the settings dump
readonly _SESSION_AI_MODEL='sonnet'

# _SESSION_JSON - body of the session.json to inject
readonly _SESSION_JSON="{ \"active\": \"${_SESSION_ACTIVE}\", \"ai_model\": \"${_SESSION_AI_MODEL}\", \"lang\": \"en\" }"

# _CONFIG_DUMP_MARKER - mark showing that the settings dump ran
#
# kv_init pushes every schema key, so config_all always prints this key
# regardless of bash hash order. Other stderr output (generate-doc.sh's `Output written to:`)
# does not contain this mark. Do not expect stderr to be empty.
readonly _CONFIG_DUMP_MARKER='prompt_mode='

# _CONTEXT_INPUT - user input passed to @requirements
readonly _CONTEXT_INPUT='system test input'

# _OUTPUT_RELATIVE_PATH - DECKRD_BASE-relative path passed to --output
readonly _OUTPUT_RELATIVE_PATH='requirements/requirements.md'

# _VALIDATE_ENV_ERROR - the only message validate_env prints when neither jq nor jaq exists
readonly _VALIDATE_ENV_ERROR='Error: jq or jaq is required but not installed.'

# _STDERR_MARKER - mark injected into the stderr of the AI CLI. Used to detect leaks into the body
#
# The form is deliberately one the noise counter cannot catch. It does not start with `Error:` and
# is not a digits-only line, so the grep in _count_body_noise_lines never counts it.
# It belongs with the banners and progress output a real CLI prints, and if it shows up in the body
# the regression where "any stderr flows into the body" (issue #205) has come back.
readonly _STDERR_MARKER='deckrd-spec-stderr-marker[7f3c1a9e] injected banner line'

# _LEAK_VERDICT_CLEAN - the only normal value when the leak check found nothing
readonly _LEAK_VERDICT_CLEAN='clean'

# Functions

# _write_session - write session.json into the tmpdir and return its path
#
# The location is under DECKRD_LOCAL prepared by setup_deckrd_tmpdir.
#
# @return 0 always
# @stdout absolute path of the written session.json
_write_session() {
  local _path="${DECKRD_LOCAL}/session.json"
  printf '%s\n' "$_SESSION_JSON" >"$_path"
  printf '%s' "$_path"
}

# _mirror_dir_hiding - re-create one directory in the tmpdir, leaving out the given names
#
# Do not pass a relative path. `ln -s` would create relative links that
# cannot be resolved from inside the mirror (the link target is read as relative to the mirror).
# The caller passes a path resolved with readlink -f.
#
# @arg $1 string original directory (absolute path)
# @arg $@ string names of executables to leave out
# @return 0 on success, 1 if the mirror could not be built
# @stdout absolute path of the mirror directory created
_mirror_dir_hiding() {
  local _src="$1"
  shift

  local _dst
  _dst="$(TMPDIR="$DECKRD_TMPDIR" make_spec_tmpdir path-mirror)" || return 1

  local _file _name _hide _skip
  for _file in "$_src"/*; do
    [[ -f "$_file" && -x "$_file" ]] || continue
    _name="${_file##*/}"

    _skip=0
    for _hide in "$@"; do
      if [[ "$_name" == "$_hide" ]]; then
        _skip=1
        break
      fi
    done
    [[ $_skip -eq 1 ]] && continue

    ln -s "$_file" "${_dst}/${_name}" || return 1
  done

  printf '%s' "$_dst"
}

# _path_hiding - build and return a PATH in which the given executables cannot be found
#
# The naive approach of "dropping the directory that holds the executable from PATH" does not work.
# On Debian-like systems jq lives in /usr/bin together with dirname and git, so dropping
# the whole directory makes generate-doc.sh fail for another reason before validate_env.
# Also /bin is a symlink to /usr/bin, so removing one from PATH
# still reaches the same files through the other name.
#
# So only the directories that actually hold the hidden target are replaced with a mirror. Directories
# without the target are left as they are, so commands that depend on their own location
# (claude, like a volta shim) pass through. The mirror is shared by resolved path,
# which keeps /bin and /usr/bin from being mirrored twice.
#
# @arg $@ string names of executables to hide (one or more)
# @return 0 always
# @stdout the PATH built
_path_hiding() {
  local -a _hidden=("$@")
  local -a _entries=()
  local -a _result=()
  local -A _mirrors=()

  # `IFS=':' read -ra` drops a trailing empty field. A trailing `:` in PATH is a valid element
  # meaning "also search the current directory", so split by hand.
  local _rest="$PATH"
  while true; do
    _entries+=("${_rest%%:*}")
    [[ "$_rest" == *:* ]] || break
    _rest="${_rest#*:}"
  done

  local _entry _probe _resolved _hide _found
  for _entry in "${_entries[@]}"; do
    # An empty element means the current directory. If the target is there, it must not be missed
    _probe="${_entry:-.}"
    if [[ ! -d "$_probe" ]]; then
      _result+=("$_entry")
      continue
    fi

    _found=0
    for _hide in "${_hidden[@]}"; do
      if [[ -x "${_probe}/${_hide}" ]]; then
        _found=1
        break
      fi
    done
    if [[ $_found -eq 0 ]]; then
      _result+=("$_entry")
      continue
    fi

    # Use resolved paths for both the mirror's share key and the path passed to the mirror.
    # Passing an unresolved path would create relative links that cannot be resolved from inside the mirror
    _resolved="$(readlink -f "$_probe")" || return 1
    if [[ -z "${_mirrors[$_resolved]:-}" ]]; then
      _mirrors[$_resolved]="$(_mirror_dir_hiding "$_resolved" "${_hidden[@]}")" || return 1
    fi
    _result+=("${_mirrors[$_resolved]}")
  done

  local _joined
  _joined="$(printf '%s:' "${_result[@]}")"
  printf '%s' "${_joined%:}"
}

# _run_generate_doc_with_path - start main as a subprocess with the given PATH
#
# Precondition: setup_deckrd_tmpdir has run (DECKRD_TMPDIR / DECKRD_LOCAL /
#       DECKRD_DOCS_DIR point at the tmpdir).
#
# @arg $1 string PATH to use at start
# @arg $@ string extra arguments passed to generate-doc.sh (optional)
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc_with_path() {
  local _path="$1"
  shift

  local _session
  _session="$(_write_session)"

  env -u CLAUDECODE \
    SESSION_FILE="$_session" \
    DECKRD_DOCS="${DECKRD_DOCS_DIR}" \
    DECKRD_AI_TIMEOUT="$_AI_TIMEOUT_SEC" \
    PATH="$_path" \
    bash "${SUBCOMMANDS_DIR}/generate-doc.sh" @requirements "$_CONTEXT_INPUT" \
    --output "$_OUTPUT_RELATIVE_PATH" "$@" </dev/null
}

# _run_generate_doc - start main as a subprocess with the runtime PATH as is
#
# @arg $@ string extra arguments passed to generate-doc.sh (optional)
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
#
# SC2120 suppressed: calls that pass arguments exist only in the form `When run _run_generate_doc --verbose`,
# and ShellSpec DSL lines do not look like function calls to static analysis, so it is not detected.
# shellcheck disable=SC2120
_run_generate_doc() {
  _run_generate_doc_with_path "$PATH" "$@"
}

# _expected_deckrd_base - the deckrd_base line expected in the settings dump
#
# @return 0 always
# @stdout "deckrd_base=<resolved path>"
_expected_deckrd_base() {
  printf 'deckrd_base=%s/%s' "$DECKRD_DOCS_DIR" "$_SESSION_ACTIVE"
}

# _count_body_noise_lines - count lines that must not be mixed into the generated body
#
# The core of issue #205 was that "AI CLI output and exit codes flow into the body".
# Counts lines starting with `Error:` and digits-only lines (an exit code dropped in as is).
# "0 noise lines" is only meaningful once the body was actually written. Returning 0 when the run failed or
# the body is empty would make a test that passes "without anything written",
# so each of those returns a non-numeric string and the caller fails on it. The string returned
# names the cause of the failure, so the failure message alone is enough to tell them apart.
#
# @return 0 always
# @stdout number of lines found, or a string naming the cause of failure
_count_body_noise_lines() {
  if ! _run_generate_doc >/dev/null 2>&1; then
    printf 'run-failed'
    return 0
  fi

  local _path="${DECKRD_DOCS_DIR}/${_SESSION_ACTIVE}/${_OUTPUT_RELATIVE_PATH}"
  if [[ ! -f "$_path" ]]; then
    printf 'no-output-file'
    return 0
  fi
  if [[ ! -s "$_path" ]]; then
    printf 'empty-output-file'
    return 0
  fi

  grep -cE '^(Error:|[0-9]+$)' "$_path" || true
}

# _shim_dir_injecting_stderr - create a shim that wraps the AI CLI and return its location
#
# The shim execs the real CLI as is. The response body is the real one, and
# only one _STDERR_MARKER line is added to stderr. Unlike a stub it does not change CLI behavior,
# so the system-layer premise of "using the real AI CLI" holds.
#
# Resolve the real CLI path before touching PATH. If the shim looked up the CLI through PATH itself,
# it would call itself again and nest forever.
# mise / volta shims pick the target by the basename of argv[0], so even
# exec through an absolute path passes as long as the basename is `claude`.
#
# Precondition: setup_deckrd_tmpdir has run (DECKRD_TMPDIR points at the tmpdir).
#
# @arg $1 string name of the CLI to wrap
# @return 0 on success, 1 if the CLI is absent or the shim could not be built
# @stdout absolute path of the shim directory created
_shim_dir_injecting_stderr() {
  local _name="$1"

  local _real
  _real="$(command -v "$_name")" || return 1

  local _dst
  _dst="$(TMPDIR="$DECKRD_TMPDIR" make_spec_tmpdir ai-shim)" || return 1

  # The marker and the real path are baked into the shim with printf %q. This function is
  # called from `$(...)`, so exported env vars vanish with the subshell
  # and never reach the shim (`exec "" "$@"` would exit 127).
  # %q turns the value into a shell-safe form, so characters like `[` `]` in the marker
  # cannot break the expansion either.
  {
    printf '#!/usr/bin/env bash\n'
    printf '_marker=%q\n' "$_STDERR_MARKER"
    printf '_real=%q\n' "$_real"
    cat <<'SHIM'
printf '%s\n' "$_marker" >&2
exec "$_real" "$@"
SHIM
  } >"${_dst}/${_name}" || return 1
  chmod +x "${_dst}/${_name}" || return 1

  printf '%s' "$_dst"
}

# _body_stderr_leak_verdict - decide whether the CLI's stderr leaked into the body
#
# _count_body_noise_lines counts only `Error:` lines and digits-only lines. A real CLI prints
# banners, progress, and warnings in other forms, so even if a regression restores `2>&1`
# the noise count can stay at 0 and green. So the baseline is the actual stderr, not the body side.
#
# The decision has two parts. The injected marker is not in the body (it always appears if there is a regression), and
# no line of the stderr actually observed appears in the body as a whole-line match. A partial match
# would give false positives when a word in the body happens to contain it, so match whole lines.
#
# First confirm that the marker reached stderr. Without this, if the shim did not work
# "nothing leaked" and "nothing was injected" cannot be told apart, and the test stays green while checking nothing.
#
# When the start fails, return the exit status and the captured stderr. `run-failed` alone
# gives no cause if the shim itself is broken, and finding it would require reproducing the run.
# `|| _status=$?` is used to get the status so the caller's errexit is not triggered.
#
# Precondition: setup_deckrd_tmpdir has run.
#
# @return 0 always
# @stdout _LEAK_VERDICT_CLEAN, or a string naming the cause of failure
_body_stderr_leak_verdict() {
  local _shim
  _shim="$(_shim_dir_injecting_stderr claude)" || {
    printf 'shim-build-failed'
    return 0
  }

  local _stderr="${DECKRD_TMPDIR}/captured-stderr.txt"
  local _status=0
  _run_generate_doc_with_path "${_shim}:${PATH}" >/dev/null 2>"$_stderr" || _status=$?
  if [[ $_status -ne 0 ]]; then
    printf 'run-failed(%s): %s' "$_status" "$(tr '\n' '|' <"$_stderr")"
    return 0
  fi

  local _path="${DECKRD_DOCS_DIR}/${_SESSION_ACTIVE}/${_OUTPUT_RELATIVE_PATH}"
  if [[ ! -s "$_path" ]]; then
    printf 'no-body-written'
    return 0
  fi

  # Confirm that the shim actually worked. Without this the later checks would pass while checking nothing
  if ! grep -Fqx -- "$_STDERR_MARKER" "$_stderr"; then
    printf 'marker-missing-from-stderr'
    return 0
  fi

  if grep -Fqx -- "$_STDERR_MARKER" "$_path"; then
    printf 'marker-leaked-into-body'
    return 0
  fi

  # Match the observed stderr as is. Empty lines are dropped because they always match an empty line in the body
  local _line
  while IFS= read -r _line; do
    [[ -n "$_line" ]] || continue
    if grep -Fqx -- "$_line" "$_path"; then
      printf 'stderr-line-leaked-into-body: %s' "$_line"
      return 0
    fi
  done <"$_stderr"

  printf '%s' "$_LEAK_VERDICT_CLEAN"
}

# _run_generate_doc_jaq_only - start main with a PATH that hides jq and leaves only jaq
#
# First confirm the PATH built is what was intended. Without this check,
# a case that "passed because jq was not hidden" cannot be told apart from a real success.
# If the precondition is broken, do not run; print the cause to stderr and fail.
#
# @arg $@ string extra arguments passed to generate-doc.sh (optional)
# @return exit status of generate-doc.sh, or 1 if the precondition is broken
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh, or the reason the precondition is broken
_run_generate_doc_jaq_only() {
  local _path
  _path="$(_path_hiding jq)" || return 1

  if PATH="$_path" command -v jq >/dev/null 2>&1; then
    echo "precondition failed: jq is still reachable on the constructed PATH" >&2
    return 1
  fi
  if ! PATH="$_path" command -v jaq >/dev/null 2>&1; then
    echo "precondition failed: jaq is not reachable on the constructed PATH" >&2
    return 1
  fi

  _run_generate_doc_with_path "$_path" "$@"
}

# ============================================================================
# Tests
# ============================================================================

# The directory helpers below need no real AI CLI, so they run without --integration.
Describe "T-SUB-MSHD: generate-doc-main spec helpers that make directories"

  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  Describe "Given: an empty source directory"
    Describe "When: _mirror_dir_hiding mirrors it"
      Describe "Then: [T-03-01] - makes the mirror under DECKRD_TMPDIR"
        It "[Normal] T-SUB-MSHD-01: the PATH mirror is path-mirror-temp.XXXXXX in DECKRD_TMPDIR"
          mkdir "${DECKRD_TMPDIR}/empty-src"
          When call _mirror_dir_hiding "${DECKRD_TMPDIR}/empty-src" jq
          The status should be success
          The output should start with "${DECKRD_TMPDIR}/path-mirror-temp."
          The result of function output_kind should equal directory
        End
      End
    End
  End

  Describe "Given: a command to wrap that needs no AI CLI"
    Describe "When: _shim_dir_injecting_stderr wraps it"
      Describe "Then: [T-04-01] - makes the shim under DECKRD_TMPDIR"
        It "[Normal] T-SUB-MSHD-02: the AI shim is ai-shim-temp.XXXXXX in DECKRD_TMPDIR"
          When call _shim_dir_injecting_stderr bash
          The status should be success
          The output should start with "${DECKRD_TMPDIR}/ai-shim-temp."
          The result of function output_kind should equal directory
        End
      End
    End
  End
End

Describe "T-SUB-MAINS: generate-doc.sh main"

  Skip if "integration tests are disabled" [ "${SKIP_INTEGRATION_TESTS:-1}" = "1" ]

  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  Describe "Given: a subprocess run with the real AI CLI and the real jq"
    Skip if "claude is not installed" command_missing claude

    Describe "When: normal case"
      It "Then: [Normal] T-SUB-MAINS-01: with --verbose -> the settings dump reflects the session active and ai_model"
        When run _run_generate_doc --verbose
        The status should equal 0
        The stderr should include "$(_expected_deckrd_base)"
        The stderr should include "ai_model=${_SESSION_AI_MODEL}"
      End

      It "Then: [Normal] T-SUB-MAINS-02: without --verbose -> no settings dump on stderr"
        When run _run_generate_doc
        The status should equal 0
        The stderr should not include "$_CONFIG_DUMP_MARKER"
      End

      It "Then: [Normal] T-SUB-MAINS-03: the generated body has no AI CLI output or exit code mixed in"
        When call _count_body_noise_lines
        The output should equal "0"
      End

      It "Then: [Normal] T-SUB-MAINS-06: the generated body has no line of the AI CLI stderr mixed in"
        # The noise counter of T-SUB-MAINS-03 sees only `Error:` lines and digits-only lines,
        # so it would miss a regression where banner-like stderr flows into the body. Here the baseline is
        # the actual stderr observed
        When call _body_stderr_leak_verdict
        The output should equal "$_LEAK_VERDICT_CLEAN"
      End
    End
  End

  Describe "Given: a subprocess run with a PATH that hides jq and leaves only jaq"
    Skip if "claude is not installed" command_missing claude
    Skip if "jaq is not installed" command_missing jaq

    Describe "When: normal case"
      It "Then: [Normal] T-SUB-MAINS-04: without jq, reads the session through jaq and runs to completion"
        When run _run_generate_doc_jaq_only --verbose
        The status should equal 0
        # deckrd_base in the settings dump is built from active in session.json.
        # This line appearing is the proof that "jaq actually read the session"
        The stderr should include "$(_expected_deckrd_base)"
      End
    End
  End

  Describe "Given: a subprocess run with a PATH that hides both jq and jaq"
    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINS-05: validate_env stops with only the cause on stderr"
        When run _run_generate_doc_with_path "$(_path_hiding jq jaq)"
        The status should equal 1
        The stderr should equal "$_VALIDATE_ENV_ERROR"
        The output should equal ""
      End
    End
  End
End
