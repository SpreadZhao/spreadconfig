{ pkgs, ... }:

{
  services.displayManager.sessionPackages = [
    (pkgs.writeTextFile {
      name = "sway-wayland-session";
      destination = "/share/wayland-sessions/sway.desktop";
      text = ''
        [Desktop Entry]
        Name=sway
        Comment=Tiling Wayland compositor
        Exec=sway-session
        Type=Application
        DesktopNames=sway
      '';
      passthru.providedSessions = [ "sway" ];
    })
  ];
}
