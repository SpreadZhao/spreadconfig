{
  appSource,
  config,
  host,
  lib,
  pkgs,
  projDir,
  repoLink,
  ...
}:
let
  swayPackage =
    if host.gpu.hasNvidia then
      pkgs.sway.override { extraOptions = [ "--unsupported-gpu" ]; }
    else
      pkgs.sway;
  swaySession = pkgs.writeShellApplication {
    name = "sway-session";
    runtimeInputs = [
      swayPackage
      pkgs.systemd
      pkgs.dbus
    ];
    runtimeEnv = {
      SWAY_SESSION_PROFILE = config.home.profileDirectory;
      SWAY_IMPORT_VARIABLES = lib.concatStringsSep " " [
        "WAYLAND_DISPLAY"
        "DISPLAY"
        "SWAYSOCK"
        "XDG_CURRENT_DESKTOP"
        "XDG_SESSION_TYPE"
        "XDG_SESSION_DESKTOP"
        "XCURSOR_THEME"
        "XCURSOR_SIZE"
        "XCURSOR_PATH"
        "XMODIFIERS"
        "SDL_IM_MODULE"
        "GLFW_IM_MODULE"
        "QT_QPA_PLATFORM"
        "QT_ENABLE_HIGHDPI_SCALING"
        "PATH"
      ];
      XDG_CURRENT_DESKTOP = "sway";
      XDG_SESSION_TYPE = "wayland";
      XDG_SESSION_DESKTOP = "sway";
    };
    text = builtins.readFile ./scripts/sway-session.sh;
  };
in
{
  imports = [
    ./services.nix
    ./swayidle.nix
    ./tray.nix
  ];

  home.packages = [
    swayPackage
    swaySession
    pkgs.i3status-rust
    pkgs.jq
  ];

  xdg.configFile = {
    "sway/config".source = repoLink (appSource "sway" "files/config");
    "sway/host.conf".source = repoLink (appSource "sway" "files/host.conf");
    "i3status-rust/config.toml".source = repoLink (appSource "sway" "files/i3status-rust.toml");
    "sworkstyle/config.toml".source = repoLink (appSource "sway" "files/sworkstyle.toml");
  };

  xdg.desktopEntries = {
    lock_policy = {
      name = "Screen Timeout";
      comment = "Choose when the unlocked desktop turns the displays off";
      exec = "${projDir}/${appSource "sway" "scripts/lock_policy.sh"}";
      type = "Application";
    };
    toggle_monitor = {
      name = "Toggle Monitor";
      comment = "Enable or disable a connected display";
      exec = "${projDir}/${appSource "sway" "scripts/toggle_output.sh"}";
      type = "Application";
    };
  };
}
