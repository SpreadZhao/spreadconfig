# Configuration layout

The root flake imports two module sets for each host. NixOS and Home Manager
share nixpkgs, the root lock file and the system generation. `sns boot` prepares
both for the next boot. The separate [agents flake](../profiles/agents/flake.nix)
supplies CLI packages and has its own lock file.

- `profiles/system/default.nix` imports the top-level `.nix` files in
  `profiles/system/modules/`.
- `profiles/home/default.nix` imports the top-level `.nix` files in
  `profiles/home/modules/` and direct child directories with a `default.nix`.
  Use a single file for a package and a directory for an application with
  native files or scripts. Choose one form per application.

## Ownership

Each application module owns its configuration, session variables, script
PATH entries, MIME associations, desktop entries and user services. Portal
implementations own their backend registrations. System services belong in
NixOS; for example, `psst.nix` supplies the user Polkit agent while
`profiles/system/modules/polkit.nix` enables authorization.

The Linux portal stack selects wlr for screenshots and screen sharing,
termfilechooser with lf for file selection, darkman for a fixed dark appearance,
and pass-secret-portal for application master keys. Other backend interfaces are
disabled by default, including portal-based URI opening, access dialogs,
notifications and printing. Native MIME handlers and fnott remain available to
applications that use them directly. Application fonts and GTK themes are
configured separately from portal backends.

`home-core.nix` holds user identity and session defaults. `xdg.nix` holds XDG
infrastructure, directory conventions and desktop-wide MIME fallback order.
`vars.nix` provides shared colors, fonts, paths and file helpers. Keep shell
aliases in the shell module.

Preserve ordering where it affects behavior. Script PATH groups use priorities
200 for shared tools and 300 for Nix tools, followed by the default `.local/bin`
entry.

## Host configuration

`hosts/<name>/host.nix` declares the system, form factor, CPU, GPUs, capabilities,
profiles and module lists. `lib/host-context.nix` validates these before module
evaluation and passes the same `host` value to NixOS and Home Manager. The
constructor is exported as `lib.mkHost` in the flake outputs.

Shared modules read `host.profile.nixos`, `host.profile.home` and predicates
such as `host.gpu.hasNvidia`. CPU and GPU vendors are independent; hybrid systems
can have several GPU predicates. Unknown capabilities are `null`.

Put application defaults in their own modules and overrides in host application
modules, using standard NixOS or Home Manager options. Profiles hold host-wide
policy such as font scaling and device paths. Omit profile imports when the
shared defaults suffice. Host leaf modules hold drivers, PCI addresses, fan curves
and hardware-specific services.

Put native defaults in `profiles/home/modules/<app>/files/` and host overrides
in `hosts/<host>/home/<app>/files/`. For application scripts, use `scripts/`
in place of `files/` in both directories. A host file takes precedence.
Directory mappings keep other shared files and include host-only additions.
Missing required shared files and conflicting file/directory paths are errors.

Current examples:

- The dwl Home Manager module in `spreadless` renders a complete `config.h` from
  `wayland.windowManager.dwl` options. Each host uses kanshi to configure
  output scale, mode and position. Zephyrus sets
  `wayland.windowManager.dwl.tabletRules` in `home/gaomon-tablet.nix`.
- Psst uses `services.gpg-agent.pinentry.package`. Zephyrus sets
  `ZED_DEVICE_ID=46a6` on the gpg-agent and Psst Polkit services to select Intel.
  Directly running the Psst binaries does not force a GPU.

Nyxt opens web links and HTML files by default. Home Manager links
`~/.config/nyxt/config.lisp` to `profiles/home/modules/nyxt/files/config.lisp`.
Nyxt and the Home Manager modules share `profiles/home/modules/palette.json`.
Chromium runs the Playwright MCP Bridge. Home Manager can initialize
[bookmarks for both browsers](password-store.md#initial-browser-bookmarks)
from the private store.

## dwl session

`profiles/system/modules/dwl.nix` sets `XDG_CURRENT_DESKTOP`, `XDG_SESSION_TYPE` and
`XDG_SESSION_DESKTOP` in greetd's environment before dwl starts.
The `dwl-session` launcher is built from
`profiles/home/modules/dwl/scripts/dwl/dwl-session.sh`. It loads Home Manager's session
variables and feeds `slstatus -s` into dwl. Its startup hook imports the session
environment, including `PATH` and `SCRIPT_HOME`, into systemd and D-Bus. It then
starts `dwl-session.target` and turns on display power with `wlopm`. Systemd
orders `dwl-session.target` before `graphical-session.target` and
`xdg-desktop-autostart.target`. A missing connector does not prevent the session
from starting. Exiting dwl stops slstatus and the graphical session targets.

Kanshi runs with `dwl-session.target` and applies the host's output profile at
login and when displays connect or disconnect. Edit
`hosts/<host>/home/kanshi/files/config` and run `kanshictl reload` on that host.

**Switch Kanshi Profile** lists layouts for the connected screens. On Desktop1
and Zephyrus, you can turn on any combination that leaves at least one screen
on. Each name lists the screens it turns on and puts any it turns off in
parentheses. For example, `HDMI only (DP off)` keeps HDMI on and turns off the
connected DP display.

Desktop1 turns on all connected screens by default. On Zephyrus, connecting
an external display turns off the laptop screen by default.
With all three screens connected, `kanshictl switch "All three on"` places the
laptop screen to the right of DP. Thinkbook's `Laptop screen only` profile
uses its built-in display at scale 2.

The manual screen-off shortcut and swayidle restore display power with `wlopm`
after blanking or suspend. Output profiles configure the display layout
separately from power management.

`profiles/home/modules/slstatus/default.nix` imports the slstatus Home Manager module from
`spreadless` and sets `programs.slstatus.interval` to 9000 milliseconds. The
components show CPU and memory usage, CPU temperature, default audio output and
input volume, battery charge when the host declares a battery, and `HH:MM` time,
in that order. Values precede Nerd Font icons, without percent signs or separators
between components. Audio icons identify the device type and mute state. Battery
icons indicate charge level and distinguish charging, discharging, full and not
charging.

The native `cpu_temp` and `battery_icon` components read CPU temperature and
battery state. `run_command` calls the `slstatus-query` helper, built from
`profiles/home/modules/slstatus/scripts/slstatus/slstatus-query.sh`, to query audio with
`wpctl` and `awk`. The first CPU sample is `-` until the next interval. The bar
shows the same status text on every output.

The status formats use barcolors markup and the shared palette in
`profiles/home/modules/palette.json`. CPU is bright yellow, memory uses
`theme_purple`, audio is blue, and temperature and time are green. Temperature
turns yellow at 60°C and red at 80°C. The bar uses Noto Sans at Fontconfig
`size=14`, with Chinese, Nerd Font symbols and emoji
fallbacks at the same size. Tags, layout and title text have 2 logical pixels of
padding on each side; the status has 2 at its right edge.

`wayland.windowManager.dwl` renders `config.h` at evaluation time from options
for `modkey`, `rootcolor`, `colors`, `fonts`, `barHpad`, `statusRpad`, `rules`,
`touchpad`, `tabletRules`, `binds` and `buttons`. The module's read-only
`finalPackage` is the configured package.

`start_floating_foot.sh` belongs to Foot and is installed under `~/scripts/util`.
It accepts one shell-command string and opens a `lick-foot` window. The zsh
`ff` alias uses it. `fzf-popup` lives under `~/scripts/util/bin`
(`profiles/home/modules/fzf/scripts/util/bin/fzf-popup`), runs `fzf` over stdin in a
`lick-foot` window, and returns the selected rows and exit status. Clipboard
history, tmux session attach and notification history use it. Both scripts share
the `lick-foot` floating window rule.

The shared `screenshot.sh` and `image_action_menu.sh` scripts live in
`profiles/home/modules/script-tools/scripts/util`. Grim, slurp, lswt and Tesseract are
installed by their own application modules. `Super+Shift+A` freezes the screen
for region selection. `Super+Ctrl+Shift+A` uses slurp to select an output with a
click. `~/scripts/util/screenshot.sh -w` selects a window from a list for capture.
All modes open the shared image action menu for clipboard copy, saving,
Satty editing, a floating image viewer, or Chinese/English OCR. The menu saves
images in `screenshot/` under the XDG Pictures directory. Satty is configured
through `programs.satty` and saves in the `satty/` subdirectory.

`Super+Shift+V` opens clipboard history in `fzf-popup` with file previews. Text
entries are copied unchanged; image entries open the shared image action menu.
Home Manager starts text and image clipboard watchers with the graphical
session. `Super+Ctrl+Shift+N` runs `notification-history browse`
(`~/scripts/util/bin/notification-history`), backed by
`notification-history.service` when fnott is enabled. Enter opens the selected
notification in read-only Nixvim, and the listener keeps the newest 100 entries
by default in
`${XDG_DATA_HOME:-$HOME/.local/share}/notification-history/history.sqlite3`.
`Super+T` runs `~/scripts/dwl/tray.sh` to select registered
`StatusNotifierItem` applications and their menus in fuzzel, backed by
`sni-watcher.service` in `profiles/home/modules/dwl/tray.nix`. `Super+Z` launches shmooz
for screen zoom, spotlight and annotation.

`profiles/home/modules/i18n.nix` disables Fcitx preedit by default. `Ctrl+Alt+P`
toggles preedit during the session.

`dwl-session.target` starts `swayidle.service`. Use **Screen Timeout** to
choose what happens when the unlocked desktop is idle. By default, the displays
turn off after 600 seconds and the session locks after 605 seconds of continuous
inactivity. Choosing **Keep displays on while unlocked** skips both steps.

In either mode, the service locks before suspend and turns the displays on
after system resume. While `swaylock` is running, 30 seconds of inactivity
turns the displays off. Keyboard or pointer input wakes them and restarts
the timer.

`Super+Shift+L` runs `swaylock`. To lock and blank the displays together, press
`Super+Ctrl+Shift+L`. Its script, `dwl_lock.sh`, starts `swayidle.service` and
waits for `swaylock -f` to establish the lock. It allows 0.5 seconds for key
release, then sends `SIGUSR1` to blank the displays even when an application
inhibits idle.

Tablet rules match the exact input device name and select an output connector.
The full tablet area maps to that output. With no rule, or while the named output
is absent from the layout, the tablet maps to the whole layout. The compositor
forwards pen pressure and tilt through tablet-v2 and emulates a pointer for
clients without tablet support. GAOMON pad shortcuts remain in input-remapper.

## Zsh initialization

`profiles/home/modules/zsh/init.nix` defines the custom initialization order at priority
2000, after Home Manager's generated initialization. Shell behavior, completion
preferences and command colors load first, followed by Starship and custom
widgets. Starship runs after the cursor-mode ZLE hooks so its prompt tracks vi
mode. Plugins load in this order: fzf-tab, autosuggestions, syntax highlighting.

`zsh/scripts/config/config_zsh_nix.sh` configures cursor hooks, editing widgets,
fzf, completion preferences, terminal integration and tdl completion.
`zsh/scripts/config/widgets.zsh` defines `lfcd` and the Wayland clipboard widget.
Both files are sourced into the interactive shell.

## Package configuration

Use application settings, desktop entries and service environments before
adding package wrappers. QQ and scrcpy supply desktop entries with the upstream
IDs.

Application-specific session variables belong in the owning module. Set user
systemd variables when services also need them. Log out and back in after
changing session variables.

Home Manager modules use `agentsProfile` from `profiles/home/modules/vars.nix`
to resolve CLI agent executables and completions at runtime. Keep account
names, launchers, settings and account services in the owning application
module. The agents profile packages the standalone `agent-notify` user
service alongside its executable. `sns agents` installs both.
See [CLI agents](cli-agents.md) for profile management, account paths,
notifications and browser setup.

Keep generic graphics variables local to the application or service. Btop uses
the package's `cudaSupport` option on NVIDIA hosts.

## Editable files and scripts

`lib/mutable-files.nix` provides these helpers:

| Helper | Result |
| --- | --- |
| `repoLink path` | A checked link to a regular file in the editable checkout |
| `repoEntries directory` | A target/source map for a repository directory |
| `repoTree name entries` | A store directory of links with validated target paths |
| `appSource app path` | The selected host or shared repository-relative file path |
| `appEntries app directory` | Merged shared and host directory mappings |

Validation uses `repoRoot`; runtime links use `projDir`. Existing file edits
appear on application reload. Adding or removing files, or changing generated
settings, needs a build and activation. Rolling back a generation does not undo
edits in the checkout.

Applications register `appEntries "<app>" "scripts"` with
`spreadconfig.scriptFiles`. Home Manager assembles the maps into `~/scripts`;
conflicting contributions from separate applications are errors. Keep installed
names, executable modes and PATH order stable.

Keep maintenance commands in `scripts/nix/`. The Home Manager module
`profiles/home/modules/nix-tools.nix` links them into `~/scripts/nix/`.
Run them from the checkout before Home Manager installs the links.

Source `scripts/config/host_context.sh` to read host and checkout settings.
It resolves the checkout from its own path, sets
`SPREADCONFIG_SOURCE_ROOT` and loads
`${XDG_CONFIG_HOME:-$HOME/.config}/spreadconfig/host.sh`. Set
`SPREADCONFIG_REPO` or `SPREADCONFIG_HOST` to override the configured checkout
or system host. The agents flake is independent of the host declaration.

## Add a host

The flake discovers directories containing `host.nix`. Create
`hosts/my-laptop/{home,nixos}` and use this Intel integrated-GPU example as a
starting point for `host.nix`:

```nix
{
  system = "x86_64-linux";
  formFactor = "laptop";
  cpu.vendor = "intel";
  gpu.devices = [
    { vendor = "intel"; kind = "integrated"; }
  ];
  capabilities = {
    battery = true;
    backlight = true;
    bluetooth = null;
  };
  profile = {
    nixos = import ./nixos/profile.nix;
  };
  modules = {
    nixos = [ ./configuration.nix ];
    home = [ ./home.nix ];
  };
}
```

Create `configuration.nix`:

```nix
{ host, ... }:
{
  imports = [ ./hardware-configuration.nix ];
  networking.hostName = host.name;
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
}
```

Start `home.nix` with `{ ... }: { }`, then explicitly import any host application
modules. For host-specific Home Manager policy, add `home/profile.nix` and set
`profile.home = import ./home/profile.nix;` in `host.nix`.
Start `nixos/profile.nix` with `{ proxy.enable = false; }` if no proxy is ready.
Add `home/kanshi/files/config` to enable kanshi with the host's output profiles.
Keep tablet mappings in the host's tablet module.

Generate `hardware-configuration.nix` on the target machine as described in
[installation](install.md#clone-and-select-the-host). Hardware declarations do
not configure every driver: add NVIDIA options and PRIME addresses only when
they match the actual devices.

## Validate changes

Use path flakes while files are untracked. Compare against the working tree
before the change, including existing edits, and check ordered packages, MIME
precedence, service dependencies and generated file contents when refactoring.

```sh
nixfmt path/to/changed-file.nix
git diff --check
nix eval --raw --no-write-lock-file \
  "path:$PWD#nixosConfigurations.desktop1.config.home-manager.users.spreadzhao.home.activationPackage.drvPath"
nix eval --raw --no-write-lock-file \
  "path:$PWD#nixosConfigurations.desktop1.config.system.build.toplevel.drvPath"
```

Repeat for affected hosts. For shared changes, check all three. Build affected
asset trees without activating them and inspect paths and modes. Check changed
shell scripts with their parser and ShellCheck. Run switches manually after
reviewing results.
