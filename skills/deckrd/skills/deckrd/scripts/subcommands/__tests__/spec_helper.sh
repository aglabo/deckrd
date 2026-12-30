#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/spec_helper.sh
# @(#) : ShellSpec helper for deckrd scripts/subcommands
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# ============================================================================
# Delegate to the canonical spec_helper in scripts/__tests__/
# ============================================================================

_HELPER_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/__tests__" && pwd)"
# shellcheck disable=SC1091
. "${_HELPER_DIR}/spec_helper.sh"
unset _HELPER_DIR

SUBCOMMANDS_DIR="${DECKRD_SCRIPTS_DIR}/subcommands"
export SUBCOMMANDS_DIR

# ============================================================================
# Fake AI CLI
# ============================================================================

# _AI_CLI_NAMES - names of the AI CLIs run_ai may start. Guarded so that sourcing again does not fail
if [[ -z ${_AI_CLI_NAMES+x} ]]; then
  readonly _AI_CLI_NAMES=('claude' 'codex' 'gemini' 'copilot' 'opencode')
fi

# _install_ai_cli_stubs - create the fake AI CLIs under DECKRD_TMPDIR and return their directory
#
# Put the returned directory at the head of PATH. The real run_ai then runs and starts the fake,
# so no real AI CLI can start. Prepend rather than replace PATH, so jq/jaq stay visible.
# Callers must stop on failure: an empty or partial directory would let the real CLI be found.
#
# The fake is controlled by these environment variables:
#   AI_STUB_ARGS    file that receives the arguments, one per line (default: discarded)
#   AI_STUB_INPUT   file that receives stdin (default: discarded). stdin is always drained,
#                   otherwise the writer dies with EPIPE and pipefail reports it as a failure
#   AI_STUB_OUTPUT  response (default: "STUB AI RESPONSE"; an empty value is honoured)
#   AI_STUB_STATUS  exit status (default: 0)
#
# The real run_ai turns an empty response into status 4. A spec that needs a successful run with
# an empty result has to override run_ai itself, still with the fake CLIs in PATH.
#
# Precondition: setup_deckrd_tmpdir has run.
#
# @stdout absolute path of the directory holding the fake CLIs
# @return 0 on success, 1 if a fake could not be created
_install_ai_cli_stubs() {
  local _dir="${DECKRD_TMPDIR:?}/stub-bin"
  mkdir -p "$_dir" || return 1

  local _cli
  for _cli in "${_AI_CLI_NAMES[@]}"; do
    cat > "${_dir}/${_cli}" << 'STUB_EOF' || return 1
#!/usr/bin/env bash
# fake AI CLI: see _install_ai_cli_stubs in spec_helper.sh
printf '%s\n' "$@" >"${AI_STUB_ARGS:-/dev/null}"
cat >"${AI_STUB_INPUT:-/dev/null}"
printf '%s\n' "${AI_STUB_OUTPUT-STUB AI RESPONSE}"
exit "${AI_STUB_STATUS:-0}"
STUB_EOF
    chmod +x "${_dir}/${_cli}" || return 1
  done

  printf '%s' "$_dir"
}
