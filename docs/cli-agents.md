# CLI agents

The `llm-agents` input (`numtide/llm-agents.nix`) supplies the agent packages.
Its nixpkgs revision stays independent of the system revision so packages match
the Numtide binary cache configured in `modules/nixos/nix.nix`. Home Manager
installs these commands:

| Command | Account data |
| --- | --- |
| `codex-spreadzhao` | `~/.local/share/codex/profiles/spreadzhao` |
| `codex-supazodiac` | `~/.local/share/codex/profiles/supazodiac` |
| `agy-spreadzhao` | `~/.local/share/antigravity/profiles/spreadzhao` |
| `agy-supazodiac` | `~/.local/share/antigravity/profiles/supazodiac` |
| `claude` | `~/.claude` and `~/.claude.json` |

The Codex profile paths follow `XDG_DATA_HOME` when set.
`modules/home/codex/profiles.nix` builds both launchers and their bash, fish
and zsh completions around the shared Codex binary. Each profile isolates its
login, conversations, SQLite state, skills and plugins while keeping the
session's XDG paths for external tools.

`modules/home/codex/default.nix` seeds each profile's `$CODEX_HOME/config.toml`
from `modules/home/codex/files/config.toml`. `modules/home/claude-code.nix`
seeds `~/.claude/settings.json` from the SOPS-rendered
[`claude-settings.json`](sops.md#claude-code) template, which supplies the GLM
endpoint, `glm-api-key` credential and request flags.

`modules/home/antigravity/default.nix` launches each Antigravity account with
`--gemini_dir=<profile-root>`. The profile root follows Home Manager's
`xdg.dataHome` and contains personal customizations in `config/` and application
data in `antigravity-cli/`, including credentials, conversations, annotations
and settings. Launchers preserve the session's XDG paths for external tools.
Antigravity's `antigravity/credential-user-scope` file remains in the shared
XDG config directory. Each launcher sets `WSL_INTEROP=1` to store OAuth tokens
in the profile's `antigravity-cli/antigravity-oauth-token` rather than the
Secret Service keyring, and `AGY_CLI_OSC94=on` so OSC 9;4 progress state
renders in tmux window tabs via `pane_pb_state` and `pane_pb_progress`.
The module registers `antigravity-remote-control-<profile>` user services,
which run when the profile's OAuth token exists. Activation seeds
`<profile-root>/antigravity-cli/settings.json` from
`modules/home/antigravity/files/settings.json`.

Codex appends project trust and runtime settings to `config.toml`, Claude Code
updates model and permission settings in `~/.claude/settings.json`, and
Antigravity rewrites each profile's `settings.json` at runtime.
Activation installs each seeded file with mode `0600` only when the target is
missing or a symlink, preserving existing regular files. Delete the target file
and activate again to re-seed it.

`git-ai-commit` uses the selected client's model and effort settings unless
`GIT_AI_CODEX_MODEL`, `GIT_AI_CODEX_REASONING_EFFORT`, `GIT_AI_CLAUDE_MODEL` or
`GIT_AI_CLAUDE_EFFORT` is set.

Codex's colored status line shows the model and reasoning level, current
directory, context usage, weekly limit, token usage and project name, in that
order. Antigravity's built-in `usageIndicators` (`context`, `quota` and `reset`)
show context window percentage, remaining model quota and quota reset time, and
its `title` command sets the terminal title to the active conversation title.

## Notifications

Codex uses OSC 9 for desktop notifications regardless of terminal focus, with
tmux passthrough enabled across all windows and Foot notifications allowed
while focused. A completion alert previews the final response once Codex is
waiting for input. Approval requests, questions and plan prompts also trigger
alerts; progress messages do not. Foot's ordinary bell notifications are
disabled.

## Browser access

Home Manager installs `playwright-mcp` on the user's `PATH`. Chromium policy
installs the Playwright MCP Bridge extension. To use an existing browser tab,
configure your MCP client to run `playwright-mcp --extension`. Set
`PLAYWRIGHT_MCP_EXECUTABLE_PATH=chromium` and
`PLAYWRIGHT_MCP_USER_DATA_DIR=/home/spreadzhao/.config/chromium` in the
server environment. Select the tab when Chromium prompts you. See the
[Playwright extension instructions](https://github.com/microsoft/playwright/tree/main/packages/extension).
