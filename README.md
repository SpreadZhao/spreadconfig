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

Run from the checkout. Select the host explicitly if its name differs from the
current hostname. `path:` includes new files before Git tracks them.

```sh
cd ~/workspaces/spreadconfig
target_host=$(hostname -s)
test -f "hosts/$target_host/host.nix"
sudo nixos-rebuild build --flake "path:$PWD#$target_host"
```

Before the first activation, install the [CLI agents](docs/cli-agents.md)
as your regular user.

```sh
./modules/home/nix-tools/scripts/nix/agent sync
```

After reviewing the build, run activation manually:

```sh
sudo nixos-rebuild switch --flake "path:$PWD#$target_host"
```

To update inputs and prepare the next boot:

```sh
~/scripts/nix/nix_update boot
```

`sns` and `sns_until` default to `switch`. `nix_update` defaults to `boot`.
Pass `build` to run them without activation.
Agents must never execute `switch`, including through wrapper defaults. The user
performs every switch.

Run `~/scripts/nix/nix_clean` to keep only the selected generation of each
standard Nix profile and preserve direnv roots. The script refreshes the
systemd-boot menu from the system profile selected for the next boot, then
collects unreachable Nix store paths. If you're still running an older
generation, run the script again after reboot to reclaim paths that generation
was using. Use `agent clean` to prune the separate CLI agent profile.

## Configuration layout

| Path | Purpose |
| --- | --- |
| `flake.nix`, `flake.lock` | Inputs, host discovery and development shell |
| `lib/host-context.nix` | Hardware facts and shared policy defaults |
| `lib/mutable-files.nix` | Checked links to editable configuration files |
| `hosts/<host>/host.nix` | Hardware declaration, profiles and module lists |
| `hosts/<host>/{home,nixos}/` | Host-specific application settings and system services |
| `modules/home/` | Shared user packages, application configuration and scripts |
| `modules/nixos/` | Shared system configuration |
| `scripts/sops-key`, `secrets/` | Identity bootstrap and encrypted credentials |

[Application layout](docs/application-layout.md) describes file overrides,
script ownership, host setup and validation. Edit shared colors and font defaults
in `modules/home/vars.nix`; host profiles can scale or override font sizes.
Native themes may also define application-specific colors.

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
[Nixvim](modules/home/nixvim/README.md) uses that environment for Go, Rust, C/C++
and Python.

## Credentials and integrations

- [SOPS](docs/sops.md): shared age identity, GitHub authentication and Claude Code's GLM settings.
- [Password Store](docs/password-store.md): GPG recovery, Secret Service and shared browser bookmarks.
- [Independent applications](docs/independent-apps.md): system tray watcher and spreadless.
- [CLI agents](docs/cli-agents.md): Codex account profiles, Antigravity CLI and Playwright browser access.

Fcitx5 preferences, proxy subscriptions and application logins are configured
through their applications after the first boot.
