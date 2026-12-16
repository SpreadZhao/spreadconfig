{
  config,
  lib,
  pkgs,
  appEntries,
  scriptsDir,
  ...
}:
{
  home.packages = [ pkgs.sqlite ];
  spreadconfig.scriptFiles = appEntries "notification-history" "scripts";

  systemd.user.services.notification-history = lib.mkIf config.services.fnott.enable {
    Unit = {
      Description = "Save desktop notifications to SQLite";
      After = [ "graphical-session-pre.target" ];
      PartOf = [ config.wayland.systemd.target ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${scriptsDir}/util/bin/notification-history listen";
      Environment = [
        "PATH=${
          lib.makeBinPath [
            pkgs.bash
            pkgs.coreutils
            pkgs.jq
            pkgs.sqlite
            pkgs.systemd
            pkgs.util-linux
          ]
        }"
        "XDG_DATA_HOME=${config.xdg.dataHome}"
        "NOTIFICATION_HISTORY_MAX_ENTRIES=100"
      ];
      Restart = "on-failure";
      RestartSec = 2;
      UMask = "0077";
      StandardOutput = "journal";
      StandardError = "journal";
    };
    Install.WantedBy = [ config.wayland.systemd.target ];
  };
}
