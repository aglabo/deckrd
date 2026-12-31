#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/ai-runner.lib.sh
# @(#) : Run AI model with prompt and return response
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: dot-source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/ai-runner.lib.sh"

if [[ -n ${_AI_RUNNER_LOADED:-} ]]; then
  return 0
fi
readonly _AI_RUNNER_LOADED=1

# _ai_name_kind - Name the kind of a bare model name (the only place for the bare model patterns)
#
# @arg $1  string  Bare model name, without a provider prefix
# @stdout  string  "anthropic" (claude name), "anthropic-alias", "openai" or "google"
# @exitcode 0  Known name
# @exitcode 1  Unknown name
_ai_name_kind() {
  case "${1:-}" in
    claude-*) echo "anthropic" ;;
    default | sonnet | opus | haiku | sonnet-1m | opusplan) echo "anthropic-alias" ;;
    gpt-* | o1-* | o3-*) echo "openai" ;;
    gemini-*) echo "google" ;;
    *) return 1 ;;
  esac
}

# _ai_prefix_provider - Name the provider of a prefixed model (the only place for the provider prefixes)
#
# @arg $1  string  AI model identifier: "<provider>/<model>". The model part may be empty
# @stdout  string  "anthropic", "openai", "google", "copilot" or "opencode"
# @exitcode 0  Known prefix
# @exitcode 1  No prefix, or an unknown one
_ai_prefix_provider() {
  case "${1:-}" in
    anthropic/*) echo "anthropic" ;;
    openai/*) echo "openai" ;;
    googleai/* | google/*) echo "google" ;;
    github/* | github-copilot/* | copilot/*) echo "copilot" ;;
    opencode/*) echo "opencode" ;;
    *) return 1 ;;
  esac
}

# _ai_is_copilot_model - Check a model against the copilot set (the only place for that set)
#
# @arg $1  string  Model name, without the copilot prefix
# @exitcode 0  The copilot CLI takes the model
# @exitcode 1  It does not
_ai_is_copilot_model() {
  case "${1:-}" in
    claude-* | gpt-* | gemini-* | grok-*) return 0 ;;
    *) return 1 ;;
  esac
}

# resolve_ai_cli - Resolve AI model name to CLI command name
#
# @arg $1  string  AI model identifier: "<org>/<model>" or "<model>"
# @stdout  string  CLI command name (e.g. "claude", "codex", "gemini")
# @exitcode 0  Success
# @exitcode 1  Unknown model / empty argument
resolve_ai_cli() {
  local model="${1:-}"

  if [[ -z $model ]]; then
    return 1
  fi

  local kind
  kind=$(_ai_prefix_provider "$model") || kind=$(_ai_name_kind "$model") || return 1

  case "$kind" in
    anthropic | anthropic-alias) echo "claude" ;;
    openai) echo "codex" ;;
    google) echo "gemini" ;;
    copilot | opencode) echo "$kind" ;;
    *) return 1 ;;
  esac

  return 0
}

# validate_ai_model - Validate AI model identifier
#
# @arg $1  string  AI model identifier: "<org>/<model>" or "<model>"
# @stdout  string  The identifier as given (when valid)
# @stderr  string  Error message (when invalid)
# @exitcode 0  Valid model identifier
# @exitcode 1  Invalid model identifier or empty argument
validate_ai_model() {
  local model="${1:-}"

  if [[ -z $model ]]; then
    echo "Error: AI model is required" >&2
    return 1
  fi

  # <provider>/ with an empty model is invalid
  if [[ $model == */ ]]; then
    echo "Error: unknown AI model: ${model}" >&2
    return 1
  fi

  if resolve_ai_cli "$model" > /dev/null 2>&1; then
    echo "$model"
    return 0
  fi

  echo "Error: unknown AI model: ${model}" >&2
  return 1
}

# _resolve_prefixed_model - Check a provider-prefixed model and strip the prefix
#
# Providers without a known format (opencode) return the model part as is.
#
# @arg $1  string  AI model identifier: "<provider>/<model>" with a non-empty model
# @stdout  string  Model name without the first prefix (when valid)
# @stderr  string  Error message (when the model does not match the provider)
# @exitcode 0  Valid
# @exitcode 1  The model does not match the provider, or unknown prefix
_resolve_prefixed_model() {
  local model="$1"
  local provider
  provider=$(_ai_prefix_provider "$model") || return 1
  local raw_model="${model#*/}"

  case "$provider" in
    opencode) ;;
    copilot) _ai_is_copilot_model "$raw_model" ;;
    *) [[ "$(_ai_name_kind "$raw_model")" == "$provider" ]] ;;
  esac || {
    echo "Error: invalid model for ${provider}: ${raw_model}" >&2
    return 1
  }

  echo "$raw_model"
}

# resolve_ai_model - Validate and normalize AI model identifier per provider rules
#
# Validates the model name per provider and strips the provider prefix.
# Providers without a known format (opencode) return the model part as is.
#
# @arg $1  string  AI model identifier: "<provider>/<model>" or "<model>"
# @stdout  string  Normalized model name (when valid)
# @stderr  string  Error message (when invalid)
# @exitcode 0  Valid
# @exitcode 1  Invalid or empty argument
resolve_ai_model() {
  local model="${1:-}"

  if [[ -z $model ]]; then
    echo "Error: AI model is required" >&2
    return 1
  fi

  # <provider>/ with an empty model is invalid
  if [[ $model == */ ]]; then
    local provider="${model%/}"
    echo "Error: model name is required after provider: ${provider}" >&2
    return 1
  fi

  if _ai_prefix_provider "$model" > /dev/null; then
    _resolve_prefixed_model "$model"
  elif _ai_name_kind "$model" > /dev/null; then
    echo "$model"
  else
    echo "Error: unknown AI model: ${model}" >&2
    return 1
  fi
}

# _build_ai_command - Build CLI command array for given CLI and model
#
# Prompt is passed via stdin (pipe). Do NOT include prompt in the array.
#
# The argv must not depend on the caller's cwd: run_ai does not cd, so a CLI with
# cwd restrictions gets the flags that lift them here.
#
# claude model aliases: only `--model <value>` carries the model. The CLI has no
# --context-window, and --thinking takes a mode argument, so neither is passed.
# - sonnet-1m -> --model 'sonnet[1m]' (1M-context variant)
# - opusplan  -> --model opusplan (passed as is)
# - default   -> no --model
#
# codex flags (never conditional):
# - --skip-git-repo-check: codex exec refuses to start outside a trusted directory,
#   and codex-cli 0.157 does so with exit 0 and empty stdout.
# - --ignore-user-config: keeps the MCP servers of ~/.codex/config.toml from starting
#   and writing into the cwd; -c 'mcp_servers={}' does not stop them (tables merge).
#   Auth stays (CODEX_HOME); ~/.codex/AGENTS.md is still read. Every config.toml
#   setting is dropped, including those that permit command execution, so never use
#   this flag where codex must run commands (deckrd-review / code-reviewer).
#   See docs/specs/mcp-servers.md, "Isolating Codex from the user's MCP servers".
# - -s read-only: the CLI needs no write access; only the caller of run_ai writes files.
# - --color never: stdout holds the response only, without ANSI codes.
#
# @arg $1  string   CLI name (e.g. "claude", "codex")
# @arg $2  string   AI model identifier
# @arg $3  nameref  Array variable to store the command (passed by name)
# @exitcode 0  Success
# @exitcode 1  Unknown CLI
_build_ai_command() {
  local cli="$1"
  local model="$2"
  local -n _cmd_ref="$3"
  local _ai_options=()

  case "$cli" in
    claude)
      # Claude aliases (opusplan etc.) are passed as-is; only sonnet-1m is rewritten.
      case "$model" in
        default)
          _ai_options=()
          ;;
        sonnet-1m)
          _ai_options=("--model" 'sonnet[1m]')
          ;;
        *)
          _ai_options=("--model" "$model")
          ;;
      esac
      _ai_options+=("--strict-mcp-config" "--mcp-config" '{"mcpServers":{}}')
      _cmd_ref=("claude" "${_ai_options[@]}" "-p")
      ;;
    codex)
      # See the header for these flags
      _cmd_ref=("codex" "exec" "--model" "$model" "--skip-git-repo-check" "--ignore-user-config" "-s" "read-only" "--color" "never")
      ;;
    gemini)
      _cmd_ref=("gemini" "--model" "$model")
      ;;
    copilot)
      # Extract model name after prefix (github/<model>, github-copilot/<model>, copilot/<model>)
      local copilot_model="${model#*/}"
      _ai_is_copilot_model "$copilot_model" || return 1
      _cmd_ref=("copilot" "--model" "$copilot_model")
      ;;
    opencode)
      _cmd_ref=("opencode" "run" "--model" "$model")
      ;;
    *)
      return 1
      ;;
  esac
}

# resolve_ai_timeout - Resolve the timeout (in seconds) used to run an AI CLI
#
# Priority: positional arg > DECKRD_AI_TIMEOUT > default (300).
# The only place that defines the default.
#
# @arg $1  int     Timeout in seconds. Empty or omitted falls back to DECKRD_AI_TIMEOUT
# @stdout  int     Resolved timeout in seconds (no trailing newline)
# @exitcode 0  Always succeeds; the value itself is validated by timeout(1)
resolve_ai_timeout() {
  printf '%s' "${1:-${DECKRD_AI_TIMEOUT:-300}}"
}

# _ai_stdin_is_tty - Check whether stdin is a terminal (a function so ShellSpec can replace it)
#
# @exitcode 0  stdin is a terminal
# @exitcode 1  stdin is not a terminal (pipe, redirect, closed)
_ai_stdin_is_tty() {
  [[ -t 0 ]]
}

# _prepare_ai_command - Check the model and the CLI for it, and build the argv
#
# @arg $1  string   AI model identifier, as given to run_ai
# @arg $2  nameref  Array variable to store the argv (passed by name). Element 0 is the CLI name
# @stderr  string   Error reason on failure
# @exitcode 0  Success
# @exitcode 1  Unknown model / empty argument / prefix and model do not match / unsupported model
# @exitcode 2  CLI command not found
_prepare_ai_command() {
  local model="${1:-}"

  if [[ -z $model ]]; then
    echo "Error: model is required" >&2
    return 1
  fi

  local cli
  cli=$(resolve_ai_cli "$model") || {
    echo "Error: unknown model: $model" >&2
    return 1
  }

  if ! command -v "$cli" > /dev/null 2>&1; then
    echo "Error: CLI not found: $cli" >&2
    return 2
  fi

  # These providers' CLIs take the bare model name. opencode/ is part of the
  # name opencode expects, and _build_ai_command strips the copilot prefixes
  local cli_model="$model"
  case "$(_ai_prefix_provider "$model")" in
    anthropic | openai | google)
      cli_model=$(resolve_ai_model "$model") || return 1
      ;;
  esac

  _build_ai_command "$cli" "$cli_model" "$2" || {
    echo "Error: unsupported model for $cli: $model" >&2
    return 1
  }
}

# _read_ai_prompt - Read the prompt of run_ai from stdin
#
# A terminal would block cat, and an empty stdin would hide the cause in a CLI error.
# The read is under timeout too, as a stalled producer would block forever.
#
# @arg $1  string  AI model identifier (for the messages)
# @arg $2  int     Timeout in seconds
# @stdin   string  Prompt text
# @stdout  string  The prompt without trailing newlines
# @stderr  string  Error reason on failure
# @exitcode 0    Success
# @exitcode 3    stdin is a terminal, is empty, or cannot be read
# @exitcode 124  Timeout exceeded
_read_ai_prompt() {
  local model="$1"
  local timeout_sec="$2"

  if _ai_stdin_is_tty; then
    echo "Error: prompt must be piped via stdin (model: $model)" >&2
    return 3
  fi

  # Assign apart from local (keeps the status of cat), inside an if condition
  # (keeps the caller's errexit from exiting before the diagnostics)
  local prompt read_status
  if prompt=$(timeout "$timeout_sec" cat); then
    read_status=0
  else
    read_status=$?
  fi

  if [[ $read_status -eq 124 ]]; then
    echo "Error: timeout after ${timeout_sec}s while reading the prompt from stdin (model: $model)" >&2
    return 124
  fi

  if [[ $read_status -ne 0 ]]; then
    echo "Error: failed to read prompt from stdin (model: $model)" >&2
    return 3
  fi

  if [[ -z $prompt ]]; then
    echo "Error: empty prompt on stdin (model: $model)" >&2
    return 3
  fi

  # printf, as echo would take a prompt such as "-n" as its option
  printf '%s' "$prompt"
}

# _invoke_ai_cli - Run the AI CLI with the prompt on its stdin and write the response
#
# @arg $1  string  AI model identifier (for the messages)
# @arg $2  int     Timeout in seconds
# @arg $3  string  Prompt text
# @arg $@  string  From the 4th: argv of the CLI. The first element names the CLI
# @stdout  string  CLI response. The 4 / 124 error branches write nothing
# @stderr  string  Error reason on failure
# @exitcode 0    Success
# @exitcode 4    The CLI exited 0 with an empty response
# @exitcode 124  Timeout exceeded
# @exitcode *    Any other status of the CLI
_invoke_ai_cli() {
  local model="$1"
  local timeout_sec="$2"
  local prompt="$3"
  shift 3

  # In a condition for the same errexit reason as the read of _read_ai_prompt
  local output exit_code
  if output=$(timeout "$timeout_sec" "$@" <<< "$prompt"); then
    exit_code=0
  else
    exit_code=$?
  fi

  if [[ $exit_code -eq 124 ]]; then
    echo "Error: timeout after ${timeout_sec}s (model: $model)" >&2
    return 124
  fi

  # Exit 0 with no response is a failure (codex-cli 0.157 refuses to start that way).
  # Nothing on stdout; stderr alone gives the reason
  if [[ $exit_code -eq 0 && -z $output ]]; then
    echo "Error: $1 exited 0 without a response (model: $model); see its stderr above" >&2
    return 4
  fi

  echo "$output"
  return $exit_code
}

# run_ai - Run AI model with prompt via stdin pipe and return response
#
# @arg $1  string  AI model identifier: "<org>/<model>" or "<model>". The anthropic/,
#                  openai/, googleai/ and google/ prefixes are checked against the
#                  model and removed (resolve_ai_model)
# @arg $2  int     Timeout in seconds. Empty or omitted falls back to DECKRD_AI_TIMEOUT,
#                  then to 300. See resolve_ai_timeout. It bounds the stdin read and the
#                  CLI run separately, so the worst-case total wait is 2 x this value
# @stdin   string  Prompt text. Required: it MUST be piped in. A terminal stdin or an
#                  empty pipe is an error, never a request with an empty prompt
# @stdout  string  AI response only. The 1 / 2 / 3 / 4 / 124 error branches write nothing
# @stderr  string  Error reason on failure
# @exitcode 0    Success
# @exitcode 1    Unknown model / empty argument / prefix and model do not match
# @exitcode 2    CLI command not found
# @exitcode 3    stdin is a terminal, is empty, or cannot be read
# @exitcode 4    The CLI exited 0 with an empty response
# @exitcode 124  Timeout exceeded (while reading stdin or running the CLI)
#
# The timeout bounds only the wait of run_ai. A producer that never sends EOF
# (e.g. `{ printf p; sleep infinity; } | run_ai sonnet 1`) makes run_ai return 124,
# but the pipeline waits for the producer. Bounding it is the job of the pipeline owner.
#
# Usage:
#   # source and call must be separate commands
#   . "<path>/ai-runner.lib.sh"
#   echo "prompt" | run_ai "sonnet"
#   echo "prompt" | run_ai "openai/gpt-4o" 30
#
#   # NG: `.` takes echo as an argument, and stdin is empty
#   #   . "<path>/ai-runner.lib.sh" echo "prompt" | run_ai "sonnet"
run_ai() {
  local model="${1:-}"
  local timeout_sec
  timeout_sec="$(resolve_ai_timeout "${2:-}")"

  local _AI_CMD=()
  _prepare_ai_command "$model" _AI_CMD || return $?

  local prompt
  prompt=$(_read_ai_prompt "$model" "$timeout_sec") || return $?

  _invoke_ai_cli "$model" "$timeout_sec" "$prompt" "${_AI_CMD[@]}"
}
