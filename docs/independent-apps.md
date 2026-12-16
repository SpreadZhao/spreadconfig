# Independent applications

[SpreadZhao/nix-packages](https://github.com/SpreadZhao/nix-packages) maintains
custom packaging for third-party applications. The applications listed below
have their own repositories. Spreadconfig consumes their locked packages and
modules and supplies desktop integration.

| Input | Upstream | Local integration |
| --- | --- | --- |
| `sni-watcher` | [Repository](https://github.com/SpreadZhao/sni-watcher) | dwl session daemon, fuzzel tray menu script and shortcut |
| `spreadless` | [Repository](https://github.com/SpreadZhao/spreadless) | dwl settings and session launcher; slstatus components, colors and refresh interval |

These inputs follow the root `nixpkgs`; `spreadless` also follows `naw`. Update
the corresponding input to adopt a release. Test local work with
`--override-input NAME path:/path/to/NAME --no-write-lock-file`.

## System tray

`profiles/home/modules/dwl/tray.nix` imports `sni-watcher` and starts
`sni-watcher.service` with `dwl-session.target`. The daemon claims
`org.kde.StatusNotifierWatcher` and `org.freedesktop.StatusNotifierWatcher` on
the user bus and reports `IsStatusNotifierHostRegistered = true`, keeping
tray-aware applications running in the background when their windows close.

Press `Super+T` or run `~/scripts/dwl/tray.sh` to open the system tray menu in
fuzzel. Selecting an application queries its `StatusNotifierItem` properties and
flattens its `com.canonical.dbusmenu` layout into a second fuzzel menu, with an
`Activate window` entry when `ItemIsMenu` is false.

```sh
systemctl --user status sni-watcher.service
journalctl --user -u sni-watcher.service
```
