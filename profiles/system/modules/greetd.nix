{
  config,
  host,
  lib,
  pkgs,
  ...
}:

let
  tuigreetConfig = (pkgs.formats.toml { }).generate "tuigreet.toml" {
    display = {
      show_time = true;
      battery = host.capabilities.battery == true;
    };
    remember = {
      username = true;
      user_session = true;
    };
    secret.mode = "characters";
    session = {
      sessions_dirs = [
        "${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
      ];
      xsessions_dirs = [
        "${config.services.displayManager.sessionData.desktops}/share/xsessions"
      ];
    };
  };
in
{
  services.greetd = {
    enable = true;
    useTextGreeter = true;
    settings.default_session.command = "${lib.getExe pkgs.tuigreet} --config ${tuigreetConfig}";
  };
}
