# Password Store

Restore Password Store after installing NixOS and logging in as `spreadzhao`.
Its GPG key is separate from the [SOPS age identity](sops.md). Run the commands
below in the user's graphical session, without `sudo`.

## Restore the GPG identity

Check GitHub authentication, then clone the private store. If the destination
already exists, inspect it before proceeding; keep its contents and `.gpg-id`.

```sh
gh auth status
git clone https://github.com/SpreadZhao/password-store.git ~/.password-store
mkdir -p ~/.gnupg
chmod 700 ~/.gnupg
cat ~/.password-store/.gpg-id
gpg --show-keys --with-fingerprint ~/.password-store/backup/gpg_pub_backup.pgp
gpg --show-keys --with-fingerprint ~/.password-store/backup/gpg_bakcup.pgp
```

Match the full primary-key fingerprints against `.gpg-id` and a trusted record
from the original machine. Matching email addresses alone are insufficient.
`gpg_bakcup.pgp` is the backup's existing filename.

```sh
gpg --import ~/.password-store/backup/gpg_pub_backup.pgp
gpg --import ~/.password-store/backup/gpg_bakcup.pgp
gpg --list-secret-keys --keyid-format long
printf '%s:6:\n' '<verified-primary-key-fingerprint>' | gpg --import-ownertrust
pass ls
pass show '<existing-entry-without-.gpg>' > /dev/null
```

Grant ultimate trust only to the verified identity you own. Psst prompts for the
private-key passphrase locally. If the backup lacks a usable secret key, recover
it from the original device; a new key or `pass init` cannot decrypt old entries.

Pass works as soon as the key is restored. Activation does not import keys,
clone or sync the store, or re-encrypt entries. Use the store's own Git workflow
to sync it. Private keys, passwords and bookmark contents stay outside the Nix store.

## Start Secret Service

`PASSWORD_STORE_DIR` and the service's `storePath` point to `~/.password-store`.
The service skips startup while `.gpg-id` is missing. After restoring the store:

```sh
systemctl --user restart pass-secret-service.service
systemctl --user is-active pass-secret-service.service
busctl --user status org.freedesktop.secrets
```

`pass-secret-portal` provides the Secret portal for applications that use
`org.freedesktop.portal.Secret`. It stores each application's master key through
pass-secret-service in the existing password store. Back up the encrypted entries
and their `.properties` metadata together. Set up the password store and GPG
identity before using the portal. D-Bus starts it on demand during a graphical
session. Requests fail if the Secret Service cannot read or save the key.

GPG agent starts on demand through its sockets and can be inactive between requests.
Use `~/scripts/util/bin/pmenu` to copy a password or another field from a pass entry.

If Git ignores `secret_service/`, cloning will not restore application
credentials stored there. Restore that directory's encrypted backup and its
`.properties` metadata separately.

## Initial browser bookmarks

Restore `~/.password-store/bookmarks/bookmarks.json` before opening either browser.
Keep this plaintext file private. After cloning, set the directory mode to `700`
and the file mode to `600`.

```json
{
  "version": 1,
  "bookmarks": [
    {
      "title": "Nix manual",
      "url": "https://nix.dev/manual/nix/",
      "tags": ["nix", "reference"],
      "path": "Development/Manuals",
      "description": "Nix command reference",
      "createdAt": "2026-01-01T00:00:00Z"
    }
  ]
}
```

Each entry requires a title and URL. Nyxt uses tags and descriptions. Chromium
splits `path` on slashes to create folders under the bookmarks bar. An empty or
omitted path puts the link on the bar. Both browsers use `createdAt` if present.
Include a time zone in this timestamp. The importer ignores optional `id` fields.

Set `spreadconfig.bookmarks.source` in the host configuration to an absolute
path string to use a different file, or to `null` to disable initialization.
Nix builds never read the file.

[Activate the configuration](../README.md#build-and-apply) after restoring the
file. Home Manager creates `~/.local/share/nyxt/bookmarks.lisp` if missing and
`~/.config/chromium/Default/Bookmarks` for a fresh Chromium profile. A missing
source skips initialization. Each browser manages its own copy, and subsequent
activations leave existing files alone.
