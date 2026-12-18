{ pkgs, ... }:
let
  # xwayland-satellite 0.8.3 spawns Xwayland before calling
  # Connection::connect_to_env(), so leaving WAYLAND_SOCKET in the child
  # environment causes Xwayland to consume a private socket (e.g. dwlctl spawn)
  # instead of connecting to xwayland-satellite's internal xwls socket.
  # Remove once upstream clears WAYLAND_SOCKET before spawning Xwayland.
  xwaylandSatellite = pkgs.xwayland-satellite.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/lib.rs \
        --replace-fail \
          '.env("WAYLAND_DISPLAY", socket.socket_name().unwrap())' \
          '.env("WAYLAND_DISPLAY", socket.socket_name().unwrap())
          .env_remove("WAYLAND_SOCKET")'
    '';
  });
in
{
  systemd.user.targets.dwl-session = {
    Unit = {
      Description = "dwl compositor session";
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

  home.packages = [ xwaylandSatellite ];
  systemd.user.packages = [ xwaylandSatellite ];
  xdg.configFile."systemd/user/graphical-session.target.wants/xwayland-satellite.service".source =
    "${xwaylandSatellite}/share/systemd/user/xwayland-satellite.service";
}
