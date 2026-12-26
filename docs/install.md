# Install NixOS

If NixOS is already installed, [adopt the existing installation](#adopt-an-existing-installation).
Before you start, make sure you can access these items outside Password Store.

- The `spreadzhao` login password and the passphrase for `secrets/shared-age-key.age`
- Your Password Store GPG backup, its passphrase and a trusted copy of the
  primary key fingerprint

If you use the shared bookmarks, [restore them](#import-browser-bookmarks)
before opening Nyxt or Chromium. For a fork, replace the user, paths and
credentials throughout the configuration before installing.

## Prepare installation media

Download a supported `x86_64-linux` ISO from [NixOS](https://nixos.org/download/)
or the [Tsinghua mirror](https://mirrors.tuna.tsinghua.edu.cn/nixos-images/).
Verify the SHA256 checksum against the release. Use Ventoy, Rufus or `dd`.
For `dd`, replace the ISO name and `/dev/sdX`. Writing erases the entire
device. Verify that it is the unmounted USB drive before running `dd`.

```sh
sha256sum nixos-xxx-x86_64-linux.iso
lsblk -o NAME,SIZE,TYPE,MOUNTPOINTS,MODEL
sudo dd if=nixos-xxx-x86_64-linux.iso of=/dev/sdX bs=4M conv=fsync status=progress
```

Boot the USB in UEFI mode. Use a root shell until you reboot.

```sh
sudo -i
test -d /sys/firmware/efi && echo 'UEFI boot confirmed'
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS,MODEL
```

If the UEFI check prints nothing, reboot the installation media in UEFI mode.

## Connect to the network

Use Ethernet, the graphical network settings or `nmtui`. For a minimal ISO,
see the [wireless instructions](https://nixos.org/manual/nixos/stable/#sec-installation-manual).
Check the address with `ip -brief address` and the default route with `ip route`.

### Optional proxy

If downloads need a proxy, substitute a reachable HTTP or mixed proxy.
Allow LAN clients on the proxy host. Use `127.0.0.1` only for a local proxy.

```sh
export http_proxy='http://192.168.1.10:7897'
export https_proxy="$http_proxy"
export HTTP_PROXY="$http_proxy"
export HTTPS_PROXY="$https_proxy"
export no_proxy='localhost,127.0.0.1,::1,mirrors.ustc.edu.cn,mirrors.tuna.tsinghua.edu.cn'
export NO_PROXY="$no_proxy"
curl -I --connect-timeout 10 https://github.com
```

Give the Nix daemon the same settings for the live session. Repeat this
step if the address changes. The override disappears at reboot.

```sh
mkdir -p /run/systemd/system/nix-daemon.service.d
cat > /run/systemd/system/nix-daemon.service.d/90-install-proxy.conf <<PROXY
[Service]
Environment="http_proxy=$http_proxy"
Environment="https_proxy=$https_proxy"
Environment="HTTP_PROXY=$HTTP_PROXY"
Environment="HTTPS_PROXY=$HTTPS_PROXY"
Environment="no_proxy=$no_proxy"
Environment="NO_PROXY=$NO_PROXY"
PROXY
systemctl daemon-reload
systemctl restart nix-daemon.service
```

### Enable flakes and choose mirrors

For downloads in mainland China, enable flakes and select the mirrors
in the installation shell.

```sh
export NIX_CONFIG='extra-experimental-features = nix-command flakes
substituters = https://mirrors.ustc.edu.cn/nix-channels/store https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store https://cache.nixos.org/
connect-timeout = 15'
nix config show substituters
curl -I --connect-timeout 10 https://mirrors.ustc.edu.cn/nix-channels/store/nix-cache-info
```

If you skip the mirrors, still enable flakes with
`export NIX_CONFIG='extra-experimental-features = nix-command flakes'`.
Source downloads may still need a proxy. Keep signature verification and
the installation media's trusted keys enabled. See the
[USTC mirror documentation](https://mirrors.ustc.edu.cn/help/nix-channels.html).

## Partition and mount

The following example erases a disk and creates a UEFI/ext4 installation.
Replace every device path with one verified by `lsblk`. For an existing layout,
dual boot, LUKS or Btrfs, mount the intended filesystems without formatting them.

```sh
cfdisk /dev/nvme0n1
```

For a blank disk, select GPT. Create a 1 GiB partition with type `EFI System`
and a second partition using the remaining space with type `Linux filesystem`.
Review the layout before choosing `Write`, entering `yes` and quitting.

Format only the new partitions. This example uses `p1` for the EFI system
partition and `p2` for the root filesystem.

```sh
mkfs.fat -F 32 -n boot /dev/nvme0n1p1
mkfs.ext4 -L nixos /dev/nvme0n1p2
mount /dev/nvme0n1p2 /mnt
mkdir -p /mnt/boot
mount -o umask=077 /dev/nvme0n1p1 /mnt/boot
findmnt -R /mnt
```

Mount any separate home filesystem at `/mnt/home` before cloning. If using a
swap partition, create and enable it with `mkswap` and `swapon` before generating
the hardware configuration. This example does not configure swap or hibernation.

## Clone and select the host

Keep the network settings in your shell. Clone the repository into the
installed user's workspace using the bootstrap tools.

```sh
nix shell nixpkgs#git nixpkgs#age nixpkgs#sops -c bash
mkdir -p /mnt/home/spreadzhao/workspaces
git clone --branch nixos https://github.com/SpreadZhao/spreadconfig.git \
  /mnt/home/spreadzhao/workspaces/spreadconfig
cd /mnt/home/spreadzhao/workspaces/spreadconfig
```

For a private remote, use existing credentials or copy a complete checkout from
a trusted device. Do not put a token in the URL. Include `flake.lock`,
`.sops.yaml`, `secrets/secrets.yaml` and `secrets/shared-age-key.age`.

Set `target_host` to the machine's name, for example `target_host='zephyrus-m16'`.
On a reinstall of `desktop1`, `thinkbook` or `zephyrus-m16`, skip to
[hardware configuration](#generate-the-hardware-configuration).

### Add a host

For a new machine, choose a unique name. Start with the ThinkBook declaration.

```sh
mkdir "hosts/$target_host" &&
  mkdir "hosts/$target_host/nixos" &&
  cp hosts/thinkbook/host.nix "hosts/$target_host/host.nix"
```

In `hosts/<host>/host.nix`, adjust the form factor, CPU, GPU list and
capabilities. Use `null` for unknown capabilities. Create `nixos/default.nix`
containing `{ }`, and add `nixos/profile.nix`, `home/profile.nix` or `home.nix`
with matching entries in `host.nix` only when the host needs overrides.
`profiles/system/modules/networking.nix` sets `networking.hostName` from
`host.name`, and `profiles/system/modules/steam.nix` enables `hardware.graphics`
with 32-bit support.

Add drivers and any PRIME addresses to `nixos/` for the actual hardware. To
enable kanshi, create `home/kanshi/files/config` with the machine's output
profiles.

### Generate the hardware configuration

```sh
test -f "hosts/$target_host/host.nix" &&
  nixos-generate-config --root /mnt &&
  cp /mnt/etc/nixos/hardware-configuration.nix "hosts/$target_host/hardware-configuration.nix"
```

Keep the host's own `nixos/` modules. Check root, EFI, swap and encrypted
device UUIDs against the mounted filesystems. Review drivers and display
profiles even when reinstalling.

### Plan networking for the first boot

By default, Home Manager starts Clash Verge at graphical login. It needs a
subscription and a listener at `127.0.0.1:7897`. Disable its automatic updates
(`auto_check_update: false`) so Nix manages the package.

For direct access, set `proxy.enable = false;` in `profile.nixos` (in `host.nix`
or an imported `nixos/profile.nix`). This also disables Clash Verge. For a LAN
proxy, keep the default profile, save this module as `nixos/install-proxy.nix`
and import it from `nixos/default.nix`.

```nix
{ lib, ... }:
{
  networking.proxy.default = lib.mkForce "http://192.168.1.10:7897";
}
```

Replace the address. Once Clash works locally, remove the temporary module and
its import, then rebuild and activate manually to restore the default address.

## Initialize SOPS and install

Initialize the shared age identity on the mounted system before installing.

```sh
bash ./scripts/sops-key init --root /mnt
stat -c '%U:%G %a %n' /mnt/var/lib/sops-nix/key.txt
```

Enter the backup passphrase. Expect `root:root 600`. The script checks that
the key decrypts the secrets and refuses to overwrite a mismatched key.
Persist `/var/lib/sops-nix` if the root filesystem is temporary.

Evaluate with a path flake so new, untracked host files are included. Keep the
existing lock file for this installation.

```sh
nix eval --raw --no-write-lock-file \
  "path:$PWD#nixosConfigurations.${target_host}.config.system.build.toplevel.drvPath"
nixos-install --root /mnt --flake "path:$PWD#$target_host"
```

If downloads fail, fix connectivity or remove the failing mirror from
`NIX_CONFIG` and retry without repartitioning or regenerating keys.
Set root's password when prompted. SOPS supplies `spreadzhao-password-hash`.
Once the install succeeds, transfer ownership of the checkout and reboot.

```sh
nixos-enter --root /mnt -c '
  cd /home/spreadzhao &&
  chown spreadzhao:users . workspaces &&
  chown -R spreadzhao:users workspaces/spreadconfig
' && reboot
```

Remove the USB drive. Keep the checkout at the installed path so application
links resolve correctly.

## Finish after login

In the graphical session, verify decryption and GitHub access as `spreadzhao`.

```sh
cd ~/workspaces/spreadconfig
sudo env SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt \
  sops decrypt secrets/secrets.yaml > /dev/null
gh auth status
```

Resolve any SOPS or network errors before continuing. Run
`./scripts/nix/sns agents` as your regular user to install the
[CLI agents](../profiles/agents/flake.nix) from `profiles/agents/flake.lock`.

If X11 applications fail to open, check `systemctl --user status xwayland-satellite`.
Display `:0` must be free when the graphical session starts.

### Restore Password Store

Run without `sudo`. Keep any existing store and its `.gpg-id`.

```sh
if [ ! -e ~/.password-store ]; then
  git clone https://github.com/SpreadZhao/password-store.git ~/.password-store
fi
mkdir -p ~/.gnupg
chmod 700 ~/.gnupg
cat ~/.password-store/.gpg-id
gpg --show-keys --with-fingerprint ~/.password-store/backup/gpg_pub_backup.pgp
gpg --show-keys --with-fingerprint ~/.password-store/backup/gpg_bakcup.pgp
```

`gpg_bakcup.pgp` is the private backup's actual filename. Verify both primary
fingerprints against `.gpg-id` and your trusted record. Grant ultimate trust
only to your own verified key. Replace both placeholders below.

```sh
gpg --import ~/.password-store/backup/gpg_pub_backup.pgp
gpg --import ~/.password-store/backup/gpg_bakcup.pgp
gpg --list-secret-keys --keyid-format long
printf '%s:6:\n' '<verified-primary-key-fingerprint>' | gpg --import-ownertrust
pass ls
pass show '<existing-entry-without-.gpg>' > /dev/null
```

If the backup lacks a usable private key, recover it from the original device.
Running `pass init` with a new key cannot recover existing entries.

### Start Secret Service

If Git excludes `secret_service/`, restore its encrypted entries and
`.properties` metadata from backup. The service skips startup when `.gpg-id`
is missing, so restart it after restoring the store.

```sh
systemctl --user restart pass-secret-service.service
systemctl --user is-active pass-secret-service.service
busctl --user status org.freedesktop.secrets
```

### Import browser bookmarks

Skip this step if you do not use shared bookmarks. Restore the private,
plaintext `~/.password-store/bookmarks/bookmarks.json` before launching either
browser. Set its permissions, build and manually apply the configuration.

```sh
chmod 700 ~/.password-store/bookmarks
chmod 600 ~/.password-store/bookmarks/bookmarks.json
sns build
sns
```

Home Manager skips missing sources, existing Nyxt bookmarks and Chromium
profiles that have already started. Each browser manages its own copy.

### Finish setup

Configure Fcitx5, proxy subscriptions and application logins as needed.
Commit the host and disk configuration for recovery. Keep plaintext keys
outside the checkout.

## Adopt an existing installation

As `spreadzhao`, clone the `nixos` branch into `~/workspaces/spreadconfig`
or use an existing checkout there. Enter the directory and set `target_host`
explicitly, for example `target_host='zephyrus-m16'`. The running hostname
may differ. [Add a host](#add-a-host) if necessary. Review the
[network settings](#plan-networking-for-the-first-boot) and back up files that
conflict with Home Manager links.

```sh
test -f "hosts/$target_host/host.nix" &&
  hardware=$(sudo nixos-generate-config --show-hardware-config) &&
  printf '%s\n' "$hardware" > "hosts/$target_host/hardware-configuration.nix"
nix --extra-experimental-features 'nix-command flakes' shell \
  nixpkgs#age nixpkgs#sops -c bash ./scripts/sops-key init
sudo nixos-rebuild build --flake "path:$PWD#$target_host"
```

Review the generated hardware configuration and build result. Run
`sudo nixos-rebuild boot --flake "path:$PWD#$target_host"` manually,
reboot and [finish after login](#finish-after-login).

## Maintain SOPS credentials

All hosts share one age identity. The backup passphrase protects the
encrypted copy only. Keep `/var/lib/sops-nix/key.txt` out of Git and the Nix
store. To restore it, run `bash ./scripts/sops-key init` from the checkout
with `age` and `sops` available.

Read the steps for the credential below before editing. From the repository
root, edit the encrypted file and verify decryption.

```sh
sudo env SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt sops edit secrets/secrets.yaml
sudo env SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt \
  sops decrypt secrets/secrets.yaml > /dev/null
```

Commit only the ciphertext for credential changes. Sync it to each host,
build and [apply the configuration manually](../README.md#maintenance).

### GitHub token

Nix and GitHub CLI share `github-token`. Home Manager links
`~/.config/gh/hosts.yml` to a read-only file. For browser authorization,
use a temporary configuration in a private terminal. The last command
displays the token.

```sh
(
  set -e
  unset GH_TOKEN GITHUB_TOKEN
  GH_CONFIG_DIR=$(mktemp -d)
  export GH_CONFIG_DIR
  trap 'rm -rf -- "$GH_CONFIG_DIR"' EXIT
  gh auth login --hostname github.com --git-protocol https --web --insecure-storage
  gh auth token --hostname github.com
)
```

Set `github-token` in SOPS. After activation, run `gh auth status` on each
host without `GH_TOKEN`, `GITHUB_TOKEN` or `GH_CONFIG_DIR` overrides.
Revoke the old token once the replacement works everywhere.

### Claude Code

Home Manager preserves existing regular files at `~/.claude/settings.json`.
After changing `glm-api-key` or its template, close Claude Code and build
the new configuration. Save any local preferences you need, remove
`~/.claude/settings.json` and manually activate to recreate it. Restart
Claude Code and restore your preferences without copying the old token.
