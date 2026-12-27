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
}
