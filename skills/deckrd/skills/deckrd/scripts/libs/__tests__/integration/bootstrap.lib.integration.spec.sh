#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/integration/bootstrap.lib.integration.spec.sh
# @(#) : ShellSpec integration tests for bootstrap.lib.sh
#        git execution dependency, current-directory fallback, idempotency.
#        Tests rely on real git repository state and external process behavior.
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1091

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"

# ---- T-LIB-BPRFI test data (internal helpers) ----

# Working directory outside git. SHELLSPEC_TMPBASE is passed in GIT_CEILING_DIRECTORIES,
# so git fails whether the temp area is inside or outside the repository
_BPRFI_NOGIT_DIR="${SHELLSPEC_TMPBASE}/bprfi-nogit"

# Working directory outside git, with a space in the path (checks the value is not split)
_BPRFI_SPACE_DIR="${SHELLSPEC_TMPBASE}/bprfi no git"

# Where to put only a link to dirname when dirname is also gone from the PATH without git
_BPRFI_SHIM_DIR="${SHELLSPEC_TMPBASE}/bprfi-shim"

# _bprfi_setup - Create the working directories used by T-LIB-BPRFI
_bprfi_setup() {
  mkdir -p "${_BPRFI_NOGIT_DIR}" "${_BPRFI_SPACE_DIR}"
}

# _bprfi_path_remove - Print a PATH string with one directory removed
#
# @arg $1 PATH string
# @arg $2 directory to remove (exact match)
_bprfi_path_remove() {
  local _path
  _path="$(printf '%s\n' "$1" | tr ':' '\n' | grep -vxF -- "$2" | tr '\n' ':')"
  printf '%s' "${_path%:}"
}

# _bprfi_path_without_git - Print the current PATH with every git directory removed
#
# Removes directories until `command -v git` fails, so a merged /usr (git in both
# /usr/bin and /bin) is handled. When dirname disappears with them, a shim
# directory holding a link to the original dirname is prepended, because
# bootstrap.lib.sh needs dirname to resolve SKILL_ROOT.
_bprfi_path_without_git() {
  local _path="${PATH}" _next _git _dirname
  _dirname="$(command -v dirname)"
  while _git="$(PATH="${_path}" && command -v git)" && [[ "${_git}" == */* ]]; do
    _next="$(_bprfi_path_remove "${_path}" "${_git%/*}")"
    [[ "${_next}" != "${_path}" ]] || break
    _path="${_next}"
  done
  if ! (PATH="${_path}" && command -v dirname >/dev/null); then
    mkdir -p "${_BPRFI_SHIM_DIR}"
    ln -sf "${_dirname}" "${_BPRFI_SHIM_DIR}/dirname"
    _path="${_BPRFI_SHIM_DIR}:${_path}"
  fi
  printf '%s' "${_path}"
}

# _bprfi_git_reachable - Succeed when git is still found after removing it from PATH
_bprfi_git_reachable() {
  (PATH="$(_bprfi_path_without_git)" && command -v git >/dev/null)
}

Describe "bootstrap.lib.sh"

  # ------------------------------------------------------------------ #
  #  PROJECT_ROOT: git auto-detection                                  #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BPRGI: PROJECT_ROOT: git auto-detection"

    It "[Normal] T-LIB-BPRGI-01: unset -> matches git rev-parse --show-toplevel"
      expected="$(git rev-parse --show-toplevel 2>/dev/null)"
      When run bash -c "unset PROJECT_ROOT; . \"$SCRIPT\" && echo \"\$PROJECT_ROOT\""
      The status should equal 0
      The output should equal "$expected"
    End

    It "[Normal] T-LIB-BPRGI-02: unset -> PROJECT_ROOT is not empty"
      When run bash -c "unset PROJECT_ROOT; . \"$SCRIPT\" && echo \"\$PROJECT_ROOT\""
      The status should equal 0
      The output should not equal ""
    End

    It "[Normal] T-LIB-BPRGI-03: unset -> PROJECT_ROOT is a real directory"
      When run bash -c "unset PROJECT_ROOT; . \"$SCRIPT\" && [[ -d \"\$PROJECT_ROOT\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Edge] T-LIB-BPRGI-04: empty string -> overwritten by auto-detection"
      When run bash -c "export PROJECT_ROOT=''; . \"$SCRIPT\" && echo \"\$PROJECT_ROOT\""
      The status should equal 0
      The output should not equal ""
    End

    It "[Edge] T-LIB-BPRGI-05: empty string -> a real directory after overwrite"
      When run bash -c "export PROJECT_ROOT=''; . \"$SCRIPT\" && [[ -d \"\$PROJECT_ROOT\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  PROJECT_ROOT: current directory fallback (git unavailable)        #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BPRFI: PROJECT_ROOT: current directory fallback"

    BeforeAll '_bprfi_setup'

    It "[Normal] T-LIB-BPRFI-01: outside git -> PROJECT_ROOT is the current directory"
      When run bash -c "
        cd \"${_BPRFI_NOGIT_DIR}\" || exit 1
        export GIT_CEILING_DIRECTORIES=\"${SHELLSPEC_TMPBASE}\"
        unset PROJECT_ROOT
        . \"$SCRIPT\" && [[ \"\$PROJECT_ROOT\" == \"\$(pwd)\" ]] && echo ok
      "
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BPRFI-02: git not in PATH -> PROJECT_ROOT is the current directory"
      Skip if "git cannot be removed from PATH" _bprfi_git_reachable
      nogit_path="$(_bprfi_path_without_git)"
      When run bash -c "
        export PATH=\"${nogit_path}\"
        cd \"${SHELLSPEC_PROJECT_ROOT}/skills/deckrd\" || exit 1
        unset PROJECT_ROOT
        . \"$SCRIPT\" && [[ \"\$PROJECT_ROOT\" == \"\$(pwd)\" ]] && echo ok
      "
      The status should equal 0
      The output should equal "ok"
    End

    It "[Error] T-LIB-BPRFI-03: outside git -> no git error, status 0"
      When run bash -c "
        cd \"${_BPRFI_NOGIT_DIR}\" || exit 1
        export GIT_CEILING_DIRECTORIES=\"${SHELLSPEC_TMPBASE}\"
        unset PROJECT_ROOT
        . \"$SCRIPT\"
      "
      The status should equal 0
      The stderr should equal ""
    End

    It "[Edge] T-LIB-BPRFI-04: directory with spaces outside git -> PROJECT_ROOT is that path"
      When run bash -c "
        cd \"${_BPRFI_SPACE_DIR}\" || exit 1
        export GIT_CEILING_DIRECTORIES=\"${SHELLSPEC_TMPBASE}\"
        unset PROJECT_ROOT
        . \"$SCRIPT\" && [[ \"\$PROJECT_ROOT\" == \"\$(pwd)\" ]] && echo ok
      "
      The status should equal 0
      The output should equal "ok"
    End

    It "[Edge] T-LIB-BPRFI-05: outside git with empty PROJECT_ROOT -> overwritten with the current directory"
      When run bash -c "
        cd \"${_BPRFI_NOGIT_DIR}\" || exit 1
        export GIT_CEILING_DIRECTORIES=\"${SHELLSPEC_TMPBASE}\"
        export PROJECT_ROOT=''
        . \"$SCRIPT\" && [[ \"\$PROJECT_ROOT\" == \"\$(pwd)\" ]] && echo ok
      "
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  Idempotency: source twice                                         #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BIDM2I: Idempotency: source twice"

    It "[Normal] T-LIB-BIDM2I-01: source twice -> PROJECT_ROOT does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$PROJECT_ROOT\" && . \"$SCRIPT\" && [[ \"\$PROJECT_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDM2I-02: source twice -> DECKRD_ROOT does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$DECKRD_ROOT\" && . \"$SCRIPT\" && [[ \"\$DECKRD_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDM2I-03: source twice -> DECKRD_SCRIPTS_DIR does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$DECKRD_SCRIPTS_DIR\" && . \"$SCRIPT\" && [[ \"\$DECKRD_SCRIPTS_DIR\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDM2I-04: source twice -> DECKRD_LIB_DIR does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$DECKRD_LIB_DIR\" && . \"$SCRIPT\" && [[ \"\$DECKRD_LIB_DIR\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDM2I-05: source twice -> DECKRD_DATA_DIR does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$DECKRD_DATA_DIR\" && . \"$SCRIPT\" && [[ \"\$DECKRD_DATA_DIR\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDM2I-06: source twice -> DECKRD_LOCAL_DATA does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$DECKRD_LOCAL_DATA\" && . \"$SCRIPT\" && [[ \"\$DECKRD_LOCAL_DATA\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDM2I-07: source twice -> DECKRD_DOCS_DIR does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$DECKRD_DOCS_DIR\" && . \"$SCRIPT\" && [[ \"\$DECKRD_DOCS_DIR\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDM2I-08: source twice -> SYMBOL does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$SYMBOL\" && . \"$SCRIPT\" && [[ \"\$SYMBOL\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Normal] T-LIB-BIDM2I-09: source twice -> _BOOTSTRAP_LOADED does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$_BOOTSTRAP_LOADED\" && . \"$SCRIPT\" && [[ \"\$_BOOTSTRAP_LOADED\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

  # ------------------------------------------------------------------ #
  #  Idempotency: source three times                                   #
  # ------------------------------------------------------------------ #
  Describe "T-LIB-BIDM3I: Idempotency: source three times"

    It "[Edge] T-LIB-BIDM3I-01: source three times -> DECKRD_ROOT does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$DECKRD_ROOT\" && . \"$SCRIPT\" && . \"$SCRIPT\" && [[ \"\$DECKRD_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Edge] T-LIB-BIDM3I-02: source three times -> PROJECT_ROOT does not change"
      When run bash -c ". \"$SCRIPT\" && FIRST=\"\$PROJECT_ROOT\" && . \"$SCRIPT\" && . \"$SCRIPT\" && [[ \"\$PROJECT_ROOT\" == \"\$FIRST\" ]] && echo ok"
      The status should equal 0
      The output should equal "ok"
    End

    It "[Edge] T-LIB-BIDM3I-03: source three times -> exits with status 0"
      When run bash -c ". \"$SCRIPT\" && . \"$SCRIPT\" && . \"$SCRIPT\" && echo ok"
      The status should equal 0
      The output should equal "ok"
    End
  End

End
