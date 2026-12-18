# spreadconfig

Personal NixOS and Home Manager configuration for desktop1, thinkbook and
zephyrus-m16. Keep the checkout at `~/workspaces/spreadconfig` so links to
editable files and scripts resolve correctly.

Follow the [installation guide](docs/install.md) to set up a host,
[restore Password Store](docs/install.md#restore-password-store) or
[rotate credentials](docs/install.md#maintain-sops-credentials).

## Maintenance

Run these commands as your regular user. Home Manager adds
[`scripts/nix/`](scripts/nix/) to your PATH through `~/scripts/nix`.

| Target | Build only | Apply locked versions | Update and apply |
| --- | --- | --- | --- |
| NixOS and Home Manager | `sns build` | `sns` now or `sns boot` on reboot | `nix_update` on reboot |
| [CLI agents](profiles/agents/flake.nix) | `sns agents build` | `sns agents` now | `nix_update agents` now |

`sns_until` retries `sns` with the same arguments. To update a lock file and
build without activation, run `nix_update build` or `nix_update agents build`.

`nix_clean` deletes unselected generations, including those in the CLI agents
profile, refreshes the boot menu and runs garbage collection.
