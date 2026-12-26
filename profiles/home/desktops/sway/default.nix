{
  config,
  host,
  lib,
  pkgs,
  projDir,
  repoLink,
  repoRoot,
  ...
}:
let
  hostConfig = "hosts/${host.name}/home/sway/files/host.conf";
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
    "sway/config".source = repoLink "profiles/home/desktops/sway/files/config";
    "sway/host.conf".source = repoLink (
      if builtins.pathExists (repoRoot + "/${hostConfig}") then
        hostConfig
      else
        "profiles/home/desktops/sway/files/host.conf"
    );
    "i3status-rust/config.toml".source =
      repoLink "profiles/home/desktops/sway/files/i3status-rust.toml";
  };

  xdg.desktopEntries = {
    lock_policy = {
      name = "Screen Timeout";
      comment = "Choose when the unlocked desktop turns the displays off";
      exec = "${projDir}/profiles/home/desktops/sway/scripts/lock_policy.sh";
      type = "Application";
    };
    toggle_monitor = {
      name = "Toggle Monitor";
      comment = "Enable or disable a connected display";
      exec = "${projDir}/profiles/home/desktops/sway/scripts/toggle_output.sh";
      type = "Application";
    };
  };
}
