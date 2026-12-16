# SOPS credentials

All hosts use one age identity to decrypt `secrets/secrets.yaml`. Its encrypted
backup, `secrets/shared-age-key.age`, is safe to track in Git. The local plaintext
identity belongs at `/var/lib/sops-nix/key.txt`, owned by root with mode `0600`.
Keep it outside the repository and Nix store; persist `/var/lib/sops-nix` if the
root filesystem is temporary.

SOPS handles system credentials. Password Store uses a separate
[GPG identity](password-store.md). For the installation sequence, see
[install](install.md).

## Initialize a machine

Sync `.sops.yaml`, `secrets/secrets.yaml` and `secrets/shared-age-key.age`, then
run from the checkout:

```sh
nix shell nixpkgs#age nixpkgs#sops -c bash ./scripts/sops-key init
```

For a fresh installation mounted at `/mnt`, append `--root /mnt`. Enter the
shared backup passphrase when prompted. The script verifies decryption before
installing the key. Reruns verify the existing key; a mismatched key is never
overwritten. This does not generate a new identity or rotate any credentials.

The backup passphrase protects only the encrypted copy. Each initialized host
holds the same plaintext key, so a leaked key exposes all shared secrets.

## Edit credentials

Verify decryption without printing secrets:

```sh
sudo env SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt \
  sops decrypt secrets/secrets.yaml > /dev/null
```

Edit with the same identity:

```sh
sudo env SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt sops edit secrets/secrets.yaml
```

Commit and sync the ciphertext, then build and manually activate each host.
Plaintext credentials are rendered at activation, never during evaluation.

## GitHub authentication

Nix and GitHub CLI share `github-token`. `profiles/system/modules/secrets.nix` renders
files owned by `spreadzhao:users`, mode `0400`:

| Template | Consumer |
| --- | --- |
| `nix-github-access-tokens.conf` | Nix reads it through `!include` in `nix.conf`; token changes restart `nix-daemon` |
| `gh-hosts.yml` | Home Manager links it to `~/.config/gh/hosts.yml`; `gh` also supplies HTTPS Git credentials |

The optional include lets the first build succeed before the runtime file
exists. Activate the initial configuration before updating private inputs.
SSH remotes still use SSH keys.

GitHub CLI reads the managed login through the normal XDG configuration path
(`~/.config/gh` in this configuration). Codex preserves the session's XDG
directories, so it uses the same login.

Check the managed login with `gh auth status`. Remove persistent `GH_TOKEN`,
`GITHUB_TOKEN` or `GH_CONFIG_DIR` overrides if they select another login. Home
Manager owns the linked credential file. Do not use `gh auth login`, `logout`,
`switch` or `refresh` on the read-only file.

To replace the token, edit `github-token` in SOPS and deploy it to every host.
If browser authorization is needed, use a temporary GitHub CLI configuration:

```sh
gh_setup_dir=$(mktemp -d)
env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$gh_setup_dir" \
  gh auth login --hostname github.com --git-protocol https --web --insecure-storage
env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$gh_setup_dir" \
  gh auth token --hostname github.com
```

Copy the locally displayed token into SOPS, then remove the temporary directory
with `rm -rf -- "$gh_setup_dir"` and `unset gh_setup_dir`. Keep the shared token
nonempty and valid. Revoke the old token after deploying its replacement.

## Claude Code

`profiles/system/modules/secrets.nix` renders `claude-settings.json` (`spreadzhao:users`,
mode `0400`) with the GLM endpoint, `glm-api-key` credential and request flags.
`profiles/home/modules/claude-code.nix` copies it to `~/.claude/settings.json` with mode
`0600` when the target is missing or a symlink. Claude Code updates model,
permission and other runtime settings in that regular file, and activation
preserves it.

After rotating `glm-api-key` or editing the template, build the configuration,
delete `~/.claude/settings.json`, manually activate and restart Claude Code.
Onboarding and other mutable state remain in `~/.claude.json`.
