#!/usr/bin/env bash

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    echo "git-ai.sh is a shared library and should be sourced." >&2
    exit 1
fi

GIT_AI_LIB_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
GIT_AI_LIB_DIR="$(cd -- "$(dirname -- "$GIT_AI_LIB_PATH")" && pwd -P)"
# shellcheck source=profiles/home/modules/git/scripts/util/config/git-ai.sh
source "$GIT_AI_LIB_DIR/../config/git-ai.sh"

git_ai_format_details() {
    local model="$1"
    local effort="$2"

    if [[ -n "$model" && -n "$effort" ]]; then
        printf ' (%s, %s)' "$model" "$effort"
    elif [[ -n "$model" ]]; then
        printf ' (%s)' "$model"
    elif [[ -n "$effort" ]]; then
        printf ' (%s)' "$effort"
    fi
}

git_ai_backend_description() {
    case "$GIT_AI_AGENT" in
    codex-spreadzhao | codex-supazodiac)
        printf 'Codex %s%s' "${GIT_AI_AGENT#codex-}" "$(git_ai_format_details "$GIT_AI_CODEX_MODEL" "$GIT_AI_CODEX_REASONING_EFFORT")"
        ;;
    claude)
        printf 'Claude Code%s' "$(git_ai_format_details "$GIT_AI_CLAUDE_MODEL" "$GIT_AI_CLAUDE_EFFORT")"
        ;;
    *)
        printf '%s' "$GIT_AI_AGENT"
        ;;
    esac
}

git_ai_run() {
    local prompt="$1"
    local context_file="$2"
    local output_file="$3"
    local log_file="$4"

    case "$GIT_AI_AGENT" in
    codex-spreadzhao | codex-supazodiac)
        local -a args=(
            exec
            --sandbox "$GIT_AI_CODEX_SANDBOX"
        )

        if [[ -n "$GIT_AI_CODEX_MODEL" ]]; then
            args+=(--model "$GIT_AI_CODEX_MODEL")
        fi

        if [[ -n "$GIT_AI_CODEX_REASONING_EFFORT" ]]; then
            args+=(--config "model_reasoning_effort=\"$GIT_AI_CODEX_REASONING_EFFORT\"")
        fi

        if [[ "$GIT_AI_CODEX_EPHEMERAL" == "1" || "$GIT_AI_CODEX_EPHEMERAL" == "true" ]]; then
            args+=(--ephemeral)
        fi

        args+=(
            --output-last-message "$output_file"
            "$prompt"
        )

        "$GIT_AI_AGENT" "${args[@]}" <"$context_file" >"$log_file" 2>&1
        ;;
    claude)
        local -a args=(
            -p
            --output-format text
        )

        if [[ -n "$GIT_AI_CLAUDE_MODEL" ]]; then
            args+=(--model "$GIT_AI_CLAUDE_MODEL")
        fi

        if [[ -n "$GIT_AI_CLAUDE_EFFORT" ]]; then
            args+=(--effort "$GIT_AI_CLAUDE_EFFORT")
        fi

        args+=("$prompt")

        claude "${args[@]}" <"$context_file" >"$output_file" 2>"$log_file"
        ;;
    *)
        echo "Unsupported git AI agent: $GIT_AI_AGENT" >&2
        echo "Currently supported agents: codex-spreadzhao, codex-supazodiac, claude" >&2
        return 2
        ;;
    esac
}
