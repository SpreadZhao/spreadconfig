{ pkgs, ... }:

{
  systemd.user.targets.sway-session = {
    Unit = {
      Description = "sway compositor session";
      BindsTo = [ "graphical-session.target" ];
      Wants = [
        "graphical-session-pre.target"
        "xdg-desktop-autostart.target"
      ];
      Before = [
        "graphical-session.target"
        "xdg-desktop-autostart.target"
      ];
      After = [ "graphical-session-pre.target" ];
    };
  };

  systemd.user.packages = [ pkgs.xwayland-satellite ];
  xdg.configFile."systemd/user/graphical-session.target.wants/xwayland-satellite.service".source =
    "${pkgs.xwayland-satellite}/share/systemd/user/xwayland-satellite.service";

  systemd.user.services.sworkstyle = {
    Unit = {
      Description = "Sway workspace icon renamer";
      ConditionEnvironment = "SWAYSOCK";
      PartOf = [ "sway-session.target" ];
      After = [ "sway-session.target" ];
    };
    Install.WantedBy = [ "sway-session.target" ];
    Service = {
      ExecStart = "${pkgs.swayest-workstyle}/bin/sworkstyle --deduplicate";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };
}
