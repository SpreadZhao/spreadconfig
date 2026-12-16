# spreadconfig

Personal NixOS and Home Manager configuration for three machines. The desktop
uses dwl with its built-in status bar, Foot, fuzzel and fnott, with shared dark
colors and Noto fonts. The `spreadless` input supplies dwl and slstatus.

## Install

Follow the [installation guide](docs/install.md) for USB preparation, networking,
disk setup and the first boot. Initialize SOPS before installing NixOS, then
restore Password Store and its GPG identity after login.

Keep this checkout at `~/workspaces/spreadconfig`: application configuration and
scripts link to its editable files. Password Store lives at `~/.password-store`.
Packages and skills are fetched through flake inputs; they need no local clones.

| Host | Hardware and host-specific configuration |
| --- | --- |
| `desktop1` | Intel i5-10400F, GTX 1650 |
| `thinkbook` | AMD CPU and integrated GPU; LACT and TLP |
| `zephyrus-m16` | ASUS GU603H, Intel/NVIDIA hybrid graphics; PRIME offload, asusd, supergfxd and TLP |

A different machine needs its own [host declaration](docs/application-layout.md#add-a-host)
and generated disk configuration.

## Build and apply

The root flake builds NixOS and Home Manager together from `flake.lock`.
Both take effect in the same system generation.
[CLI agents](docs/cli-agents.md) have their own flake, lock and user profile.

| Target | Apply locked versions | Update inputs and apply |
| --- | --- | --- |
| System and Home Manager | `sns` (now) or `sns boot` (next boot) | `nix_update` (next boot) |
| CLI agents | `sns agents` (now) | `nix_update agents` (now) |

Use `sns boot` to defer service changes until you reboot. Applications can
still read edits to files linked directly from the checkout. Only `system`
supports `boot`.

`sns_until` retries `sns` with the same arguments. Both commands default to
`system` and `switch`.

Run `sns build` or `sns agents build` to build the locked versions without
activation. `nix_update build` and `nix_update agents build` also update the
selected lock file. Agents must leave all switches to the user, including
commands that switch by default.

Home Manager installs the commands under `~/scripts/nix`. You can also run
them directly from the checkout. For an existing NixOS installation, select
the host explicitly if it differs from the current hostname. A `path:` flake
includes files that Git does not yet track.

```sh
cd ~/workspaces/spreadconfig
target_host=$(hostname -s)
test -f "hosts/$target_host/host.nix"
sudo nixos-rebuild build --flake "path:$PWD#$target_host"
```

After reviewing the build, run these commands manually as your regular user.
Reboot to apply the system and Home Manager configuration.

```sh
./scripts/nix/sns agents
sudo nixos-rebuild boot --flake "path:$PWD#$target_host"
```

Run `~/scripts/nix/nix_clean` to keep only the selected generation of each
standard Nix profile and preserve direnv roots. The script refreshes the
systemd-boot menu from the system profile selected for the next boot, then
collects unreachable Nix store paths. If you're still running an older
generation, run the script again after reboot to reclaim paths that generation
was using.

## Configuration layout

| Path | Purpose |
| --- | --- |
| `flake.nix`, `flake.lock` | Inputs, host discovery and development shell |
| `lib/host-context.nix` | Hardware facts and shared policy defaults |
| `lib/mutable-files.nix` | Checked links to editable configuration files |
| `hosts/<host>/host.nix` | Hardware declaration, profiles and module lists |
| `hosts/<host>/{home,nixos}/` | Host-specific application settings and system services |
| `profiles/system/` | NixOS modules and their loader |
| `profiles/home/` | Home Manager modules, user services, scripts and application settings |
| `profiles/agents/` | CLI agent packages and their independent lock file |
| `scripts/nix/` | Maintenance commands for both deployment targets |
| `scripts/sops-key`, `secrets/` | Identity bootstrap and encrypted credentials |

[Application layout](docs/application-layout.md) describes file overrides,
script ownership, host setup and validation. In `profiles/home/modules/`,
edit shared colors in `palette.json` and font defaults in `vars.nix`. Host
profiles can scale or override font sizes. Native themes may also define
application-specific colors.

## Development tools

`nix develop` loads the maintenance shell with nixfmt, Statix, deadnix, ShellCheck,
shfmt, Git, jq and ripgrep. The root `.envrc` loads it through nix-direnv.

NAW links `.agents/skills/spreadconfig-nix` and `.claude/skills/spreadconfig-nix`
to the same skill. After publishing changes to
[personal-skills](https://github.com/SpreadZhao/personal-skills/tree/main/skills/spreadconfig-nix),
run `nix flake update personal-skills` here. Edit the shared text for
`AGENTS.md`, `CLAUDE.md` and `GEMINI.md` in `flake.nix`. Reload the shell
to refresh the links.

Each software project supplies its own language toolchain through a devShell.
[Nixvim](profiles/home/modules/nixvim/README.md) uses that environment for Go, Rust, C/C++
and Python.

## Credentials and integrations

- [SOPS](docs/sops.md): shared age identity, GitHub authentication and Claude Code's GLM settings.
- [Password Store](docs/password-store.md): GPG recovery, Secret Service and shared browser bookmarks.
- [Independent applications](docs/independent-apps.md): system tray watcher and spreadless.
- [CLI agents](docs/cli-agents.md): Codex account profiles, Antigravity CLI and Playwright browser access.

Fcitx5 preferences, proxy subscriptions and application logins are configured
through their applications after the first boot.
