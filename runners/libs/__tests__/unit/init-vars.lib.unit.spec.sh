#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/init-vars.lib.unit.spec.sh
# @(#) : BDD unit tests for the init-vars.lib.sh runner variable initialization library
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- helpers ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- internal helpers ---
# constants
# @description Script line printing "readonly" or "writable" for SCRIPT_ROOT.
PRINT_ATTRIBUTE='if [[ ${SCRIPT_ROOT@a} == *r* ]]; then echo readonly; else echo writable; fi'

# @description Script line sourcing init-vars.lib.sh; the script itself expands LIBS.
SOURCE_INIT_VARS='. "$LIBS/init-vars.lib.sh"'

# @description Script line sourcing tempfile.lib.sh; the script itself expands LIBS.
SOURCE_TEMPFILE='. "$LIBS/tempfile.lib.sh"'

# @description Script line printing the names of the defined temp functions on one line.
PRINT_TEMP_FUNCTIONS='echo "defined:$(declare -F _temp_dir _check_prefix temp_name make_temp | tr "\n" " ")"'

# functions
# @description Make the fixture directory and export LIBS. Each example runs a script file in a fresh
#              bash, so that source guards, readonly variables and inherited values do not leak.
# @noargs
# @set FIXTURE_DIR string Fixture directory
# @set LIBS string Directory of the runners libraries
setup_fixture() {
  make_fixture_dir || return
  export LIBS="${SHELLSPEC_PROJECT_ROOT}/runners/libs"
}

# @description Write the arguments as the lines of a script and run it without arguments.
# @arg $@ string Lines of the script
# @stdout Output of the script
# @exitcode * Exit status of the script
run_fixture() {
  printf '%s\n' "$@" > "${FIXTURE_DIR}/fixture.sh"
  env -u SCRIPT_ROOT -u PROJECT_ROOT bash "${FIXTURE_DIR}/fixture.sh"
}

# @description Write the arguments as the lines of s/s.sh in the fixture directory, and run it by
#              that relative path.
# @arg $@ string Lines of the script
# @stdout Output of the script
# @exitcode * Exit status of the script
run_relative_fixture() {
  mkdir -p "${FIXTURE_DIR}/s"
  printf '%s\n' "$@" > "${FIXTURE_DIR}/s/s.sh"
  (cd "$FIXTURE_DIR" && env -u SCRIPT_ROOT -u PROJECT_ROOT bash s/s.sh)
}

# @description Make the repository <fixture>/real/proj holding the libraries, and the link
#              <fixture>/link -> real.
# @noargs
# @exitcode 0 The project is made
setup_linked_project() {
  mkdir -p "${FIXTURE_DIR}/real/proj/runners/libs"
  cp "${LIBS}/init-vars.lib.sh" "${LIBS}/path.lib.sh" "${FIXTURE_DIR}/real/proj/runners/libs/"
  git -C "${FIXTURE_DIR}/real/proj" init -q
  make_link "${FIXTURE_DIR}/real" "${FIXTURE_DIR}/link"
}

# --- test body ---
# @description init-vars.lib.sh initializes the variables of a runner script: SCRIPT_ROOT, PROJECT_ROOT and
#              the registered directories. Scenarios: preset, late and repeated sources, loads that cannot
#              complete, projects reached through a link, and unusable environment variables.
Describe "T-RUN-INI: init-vars.lib.sh"
  BeforeEach 'setup_fixture'
  AfterEach 'cleanup_fixture_dir'

  Describe "Given: a script that sets SCRIPT_ROOT itself"
    Describe "When: init-vars.lib.sh is sourced"
      Describe "Then: [T-01-01] - init_vars keeps the value"
        It "[Normal] T-RUN-INI-01: keeps a preset SCRIPT_ROOT"
          When call run_fixture 'SCRIPT_ROOT=/mine' "$SOURCE_INIT_VARS" 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "/mine"
        End

        It "[Normal] T-RUN-INI-02: readonly SCRIPT_ROOT is not an error"
          When call run_fixture 'readonly SCRIPT_ROOT=/mine' "$SOURCE_INIT_VARS" 'init_vars' 'echo "$?:$SCRIPT_ROOT"'
          The status should be success
          The output should eq "0:/mine"
          The error should eq ""
        End
      End
    End
  End

  Describe "Given: a script that runs with no SCRIPT_ROOT"
    Describe "When: init-vars.lib.sh is sourced"
      Describe "Then: [T-01-02] - SCRIPT_ROOT is made readonly"
        It "[Normal] T-RUN-INI-03: plain source finalizes"
          When call run_fixture "$SOURCE_INIT_VARS" "$PRINT_ATTRIBUTE"
          The status should be success
          The output should eq "readonly"
        End

        It "[Normal] T-RUN-INI-04: init_vars_finalize locks after --no-finalize"
          When call run_fixture "$SOURCE_INIT_VARS --no-finalize" 'init_vars_finalize' "$PRINT_ATTRIBUTE"
          The status should be success
          The output should eq "readonly"
          The error should eq ""
        End
      End
    End
  End

  Describe "Given: a script that loads a library of the libs directory"
    Describe "When: tempfile.lib.sh sources init-vars.lib.sh"
      Describe "Then: [T-01-03] - SCRIPT_ROOT is neither set nor locked"
        It "[Normal] T-RUN-INI-05: tempfile.lib.sh leaves SCRIPT_ROOT undeclared"
          When call run_fixture "$SOURCE_TEMPFILE" 'declare -p SCRIPT_ROOT 2> /dev/null || echo undeclared'
          The status should be success
          The output should eq "undeclared"
        End

        It "[Normal] T-RUN-INI-06: ScriptRoot is not registered"
          When call run_fixture "$SOURCE_TEMPFILE" "normalize_path '\${ScriptRoot}/x'"
          The status should be failure
          The output should eq ""
          The error should eq "Error: invalid environ: ScriptRoot"
        End

        It "[Normal] T-RUN-INI-07: preset SCRIPT_ROOT survives tempfile.lib.sh"
          When call run_fixture 'SCRIPT_ROOT=/mine' "$SOURCE_TEMPFILE" 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "/mine"
        End
      End
    End
  End

  Describe "Given: a script that loaded tempfile.lib.sh first"
    Describe "When: the script sources init-vars.lib.sh"
      Describe "Then: [T-01-04] - the script gets its own SCRIPT_ROOT"
        It "[Normal] T-RUN-INI-08: late source sets the script directory"
          When call run_fixture "$SOURCE_TEMPFILE" "$SOURCE_INIT_VARS" 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "$FIXTURE_DIR"
        End

        It "[Normal] T-RUN-INI-09: late source finalizes"
          When call run_fixture "$SOURCE_TEMPFILE" "$SOURCE_INIT_VARS" "$PRINT_ATTRIBUTE"
          The status should be success
          The output should eq "readonly"
        End

        It "[Normal] T-RUN-INI-10: late source with --no-finalize"
          When call run_fixture "$SOURCE_TEMPFILE" "$SOURCE_INIT_VARS --no-finalize" \
            "echo \"\$SCRIPT_ROOT \$(${PRINT_ATTRIBUTE})\""
          The status should be success
          The output should eq "$FIXTURE_DIR writable"
        End

        It "[Normal] T-RUN-INI-11: late source registers ScriptRoot"
          When call run_fixture "$SOURCE_TEMPFILE" "$SOURCE_INIT_VARS" "normalize_path '\${ScriptRoot}/x'"
          The status should be success
          The output should eq "${FIXTURE_DIR}/x"
        End
      End
    End
  End

  Describe "Given: a script run without arguments or with an empty SCRIPT_ROOT"
    Describe "When: init-vars.lib.sh is sourced"
      Describe "Then: [T-01-05] - existing behavior is unchanged"
        It "[Edge] T-RUN-INI-12: --no-finalize leaves SCRIPT_ROOT writable"
          When call run_fixture "$SOURCE_INIT_VARS --no-finalize" 'SCRIPT_ROOT=/changed' 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "/changed"
          The error should eq ""
        End

        It "[Edge] T-RUN-INI-13: unset SCRIPT_ROOT takes the script directory"
          When call run_fixture "$SOURCE_INIT_VARS" 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "$FIXTURE_DIR"
        End

        It "[Edge] T-RUN-INI-14: empty SCRIPT_ROOT takes the script directory"
          When call run_fixture "SCRIPT_ROOT=''" "$SOURCE_INIT_VARS" 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "$FIXTURE_DIR"
        End
      End
    End
  End

  Describe "Given: a script that makes PROJECT_ROOT readonly"
    Describe "When: init-vars.lib.sh is sourced"
      Describe "Then: [T-01-06] - PROJECT_ROOT is kept without an assignment"
        It "[Edge] T-RUN-INI-15: re-source with a readonly PROJECT_ROOT"
          When call run_fixture "$SOURCE_INIT_VARS" 'readonly PROJECT_ROOT' "$SOURCE_INIT_VARS" 'echo "$?"'
          The status should be success
          The output should eq "0"
          The error should eq ""
        End

        It "[Edge] T-RUN-INI-16: first source with a preset readonly PROJECT_ROOT"
          When call run_fixture 'readonly PROJECT_ROOT=/proj' "$SOURCE_INIT_VARS" 'echo "$?:$PROJECT_ROOT"'
          The status should be success
          The output should eq "0:/proj"
          The error should eq ""
        End
      End
    End
  End

  Describe "Given: a script that already sourced init-vars.lib.sh"
    Describe "When: it is sourced again"
      Describe "Then: [T-01-07] - nothing is initialized again"
        It "[Normal] T-RUN-INI-17: second source leaves _PATH_ENVIRON and SCRIPT_ROOT untouched"
          When call run_fixture "$SOURCE_INIT_VARS --no-finalize" "SCRIPT_ROOT=''" '_PATH_ENVIRON[Marker]=/m' \
            "$SOURCE_INIT_VARS --no-finalize" 'echo "[$SCRIPT_ROOT] ${_PATH_ENVIRON[Marker]-gone}"'
          The status should be success
          The output should eq "[] /m"
        End

        It "[Normal] T-RUN-INI-18: plain second source after --no-finalize does not lock"
          When call run_fixture "$SOURCE_INIT_VARS --no-finalize" "$SOURCE_INIT_VARS" "$PRINT_ATTRIBUTE"
          The status should be success
          The output should eq "writable"
        End

        It "[Normal] T-RUN-INI-19: a library sourced after the script does not initialize"
          When call run_fixture "$SOURCE_INIT_VARS --no-finalize" '_PATH_ENVIRON[Marker]=/m' \
            "$SOURCE_TEMPFILE" 'echo "${_PATH_ENVIRON[Marker]-gone}"'
          The status should be success
          The output should eq "/m"
        End
      End
    End
  End

  Describe "Given: a load that cannot complete"
    Describe "When: init-vars.lib.sh is sourced or init_vars is called"
      Describe "Then: [T-01-08] - the failure is reported"
        It "[Error] T-RUN-INI-20: a missing path.lib.sh fails the source and a later source retries"
          mkdir "${FIXTURE_DIR}/libs"
          cp "${LIBS}/init-vars.lib.sh" "${FIXTURE_DIR}/libs/"
          When call run_fixture 'LIB="${0%/*}/libs/init-vars.lib.sh"' \
            '. "$LIB" || echo "failed ${_LIB_INIT_VARS_LOADED-unset}"' \
            'cp "$LIBS/path.lib.sh" "${0%/*}/libs/"' '. "$LIB"' 'echo "$?"'
          The status should be success
          The line 1 of output should eq "failed unset"
          The line 2 of output should eq "0"
          The error should include "path.lib.sh"
        End

        It "[Error] T-RUN-INI-21: init_vars fails when cd fails"
          When call run_fixture "$SOURCE_INIT_VARS --no-finalize" 'unset SCRIPT_ROOT' \
            'init_vars /nonexistent/x.sh' 'echo "$?:${SCRIPT_ROOT:-empty}"'
          The status should be success
          The output should eq "1:empty"
          The error should include "/nonexistent"
        End

        It "[Error] T-RUN-INI-22: a failed cd at source time fails the source"
          When call run_relative_fixture 'cd /' "$SOURCE_INIT_VARS || echo failed" \
            'echo "[${SCRIPT_ROOT-}] ${_LIB_INIT_VARS_LOADED-unset}"' "$PRINT_ATTRIBUTE"
          The status should be success
          The line 1 of output should eq "failed"
          The line 2 of output should eq "[] unset"
          The line 3 of output should eq "writable"
          The error should not eq ""
        End
      End
    End
  End

  Describe "Given: a script run by a relative path"
    Describe "When: it sources init-vars.lib.sh after a library and cd"
      Describe "Then: [T-01-09] - relative paths are resolved from the right directory"
        It "[Normal] T-RUN-INI-23: SCRIPT_ROOT is the script directory after cd"
          mkdir "${FIXTURE_DIR}/other"
          When call run_relative_fixture "$SOURCE_TEMPFILE" 'cd other' "$SOURCE_INIT_VARS" 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "${FIXTURE_DIR}/s"
        End

        It "[Edge] T-RUN-INI-24: a same-named directory at the cd target is not taken"
          mkdir -p "${FIXTURE_DIR}/other/s"
          When call run_relative_fixture "$SOURCE_TEMPFILE" 'cd other' "$SOURCE_INIT_VARS" 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "${FIXTURE_DIR}/s"
        End

        It "[Edge] T-RUN-INI-25: init_vars keeps a relative argument relative to the current directory"
          mkdir -p "${FIXTURE_DIR}/other/s"
          When call run_relative_fixture "$SOURCE_INIT_VARS --no-finalize" 'cd other' 'unset SCRIPT_ROOT' \
            'init_vars s/x.sh' 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "${FIXTURE_DIR}/other/s"
        End

        It "[Edge] T-RUN-INI-26: a relative sourced caller stays relative to the current directory"
          mkdir -p "${FIXTURE_DIR}/other/s"
          echo '. "$LIBS/init-vars.lib.sh"' > "${FIXTURE_DIR}/other/s/inc.sh"
          When call run_relative_fixture "$SOURCE_TEMPFILE" 'cd other' '. s/inc.sh' 'echo "$SCRIPT_ROOT"'
          The status should be success
          The output should eq "${FIXTURE_DIR}/other/s"
        End
      End
    End
  End

  Describe "Given: a git project reached through a symlinked directory"
    # The scripts preset SCRIPT_ROOT, as the fixture directory would otherwise be allowed as a whole
    BeforeEach 'setup_linked_project'

    Describe "When: init-vars.lib.sh is sourced through the link without PROJECT_ROOT"
      Describe "Then: [T-01-10] - the project is known by the link name"
        It "[Normal] T-RUN-INI-27: PROJECT_ROOT keeps the link name"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call run_fixture 'unset TMP TEMP' 'SCRIPT_ROOT=/no-such-deckrd-dir' '. "${0%/*}/link/proj/runners/libs/init-vars.lib.sh"' \
            'echo "$PROJECT_ROOT"'
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/proj"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-INI-28: normalize_path puts a relative path under the link name"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call run_fixture 'unset TMP TEMP' 'SCRIPT_ROOT=/no-such-deckrd-dir' '. "${0%/*}/link/proj/runners/libs/init-vars.lib.sh"' \
            'normalize_path a.md'
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/proj/a.md"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-INI-29: normalize_path accepts a path written with the link name"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call run_fixture 'unset TMP TEMP' 'SCRIPT_ROOT=/no-such-deckrd-dir' '. "${0%/*}/link/proj/runners/libs/init-vars.lib.sh"' \
            'normalize_path "${0%/*}/link/proj/a.md"'
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/proj/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: an environment variable that is not usable"
    Describe "When: init_vars is called"
      Describe "Then: [T-01-11] - the failure is returned"
        It "[Error] T-RUN-INI-30: init_vars returns 1"
          When call run_fixture "$SOURCE_INIT_VARS" 'TEMP=rel' 'init_vars' 'echo "$?"'
          The status should be success
          The output should eq "1"
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End

    Describe "When: a script with set -euo pipefail sources init-vars.lib.sh"
      Describe "Then: [T-01-12] - the script stops"
        It "[Error] T-RUN-INI-31: runs no line after the source"
          When call run_fixture 'set -euo pipefail' 'TEMP=rel' "$SOURCE_INIT_VARS" 'echo reached'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End
  End

  Describe "Given: a script without set -e and an environment variable that is not usable"
    Describe "When: tempfile.lib.sh is sourced"
      Describe "Then: [T-01-13] - the load fails"
        It "[Error] T-RUN-INI-32: returns 1 and defines no temp function"
          When call run_fixture 'TEMP=rel' "$SOURCE_TEMPFILE" 'echo "$?"' "$PRINT_TEMP_FUNCTIONS"
          The status should be success
          The line 1 of output should eq "1"
          The line 2 of output should eq "defined:"
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End

    Describe "When: tempfile.lib.sh is sourced again after the failure"
      Describe "Then: [T-01-14] - the failed load is not taken as loaded"
        It "[Error] T-RUN-INI-33: fails again while the value is not usable"
          When call run_fixture 'TEMP=rel' "$SOURCE_TEMPFILE" "$SOURCE_TEMPFILE" 'echo "$?"' "$PRINT_TEMP_FUNCTIONS"
          The status should be success
          The line 1 of output should eq "1"
          The line 2 of output should eq "defined:"
          The stderr should include "Error: invalid environ: TEMP"
        End

        It "[Normal] T-RUN-INI-34: loads after the value is corrected"
          When call run_fixture 'TEMP=rel' "$SOURCE_TEMPFILE" 'TEMP=/tmp' "$SOURCE_TEMPFILE" 'echo "$?"' "$PRINT_TEMP_FUNCTIONS"
          The status should be success
          The line 1 of output should eq "0"
          The line 2 of output should eq "defined:_temp_dir _check_prefix temp_name make_temp "
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End
  End
End
