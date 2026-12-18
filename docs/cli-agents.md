# CLI agents

Run `sns agents` as your regular user to install Codex, Claude Code,
Antigravity CLI and [agent-notify](../profiles/agents/agent-notify).
The [agents flake](../profiles/agents/flake.nix) uses the nixpkgs
revision pinned by `numtide/llm-agents.nix` to match the Numtide cache in
`profiles/system/modules/nix.nix`. Home Manager sets the profile path to
`${XDG_STATE_HOME:-$HOME/.local/state}/spreadconfig/profiles/agents`.

Run `nix_update agents` to update and install the packages, or
`nix_update agents build` to update and build them without installing.
If the build or installation fails, `profiles/agents/flake.lock` stays
unchanged. Neither command affects the system profile or root lock file.
To share versions across machines, commit `profiles/agents/flake.lock`,
pull the changes on the other host and run `sns agents` there.

After installation, `sns` uses `nix store diff-closures` to show package and
dependency changes. On the first install or when the diff is empty, it lists
the installed CLI versions. If the `agy` executable changes, `sns` restarts
active Antigravity remote-control services. Start a new shell to reload
cached Codex completions.

## Accounts

The profile contains one symlink per package. Home Manager adds only the
profile's `claude/bin` directory to `PATH`. Use the account commands below
for Codex and Antigravity. Their launchers run `codex/bin/codex` and
`agy/bin/agy` with the selected account settings.

| Command | Account data |
| --- | --- |
| `codex-spreadzhao` | `~/.local/share/codex/profiles/spreadzhao` |
| `codex-supazodiac` | `~/.local/share/codex/profiles/supazodiac` |
| `agy-spreadzhao` | `~/.local/share/antigravity/profiles/spreadzhao` |
| `agy-supazodiac` | `~/.local/share/antigravity/profiles/supazodiac` |
| `claude` | `~/.claude` and `~/.claude.json` |

The Codex profile paths follow `XDG_DATA_HOME` when set.
`profiles/home/modules/codex/profiles.nix` builds both launchers. The Codex module
registers the package's Bash, Fish and Zsh completions for each account.
Each profile isolates its login, conversations, SQLite state, skills and
plugins while keeping the session's XDG paths for external tools.

`profiles/home/modules/codex/default.nix` seeds each profile's `$CODEX_HOME/config.toml`
from `profiles/home/modules/codex/files/config.toml`. `profiles/home/modules/claude-code.nix`
seeds `~/.claude/settings.json` from the SOPS-rendered
[`claude-settings.json`](sops.md#claude-code) template, which supplies the GLM
endpoint, `glm-api-key` credential and request flags.

`profiles/home/modules/antigravity/default.nix` launches each Antigravity account with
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
which require the `agy` executable and the account's OAuth token. Activation seeds
`<profile-root>/antigravity-cli/settings.json` from
`profiles/home/modules/antigravity/files/settings.json`.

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

### tmux status bar

`sns agents` links `agent-notify.service` into
`${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user` and reloads the systemd
user manager. Start and stop the service manually from any terminal.
It stays off at login. When the script or unit changes, `sns agents`
restarts the service only if it is running.

```sh
systemctl --user start agent-notify
systemctl --user status agent-notify
systemctl --user stop agent-notify
```

Every five seconds, the service checks all Codex (`[C]`) and Antigravity
(`[A]`) profiles for questions and unread replies. It shows up to four
previews above the window list in every session on the default tmux server.
Questions come first and extra messages rotate into view. The service waits
when tmux is closed and restores the original status bars when you stop it
or clear all notifications.

Codex questions skipped in the terminal can remain visible until the turn
ends. Antigravity replies marked unread appear even if they predate the
service. For other Antigravity replies, the service tracks new messages
since startup and uses the active pane title and view time to infer when
you read them.

### Desktop notifications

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
