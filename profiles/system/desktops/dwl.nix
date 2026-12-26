{ pkgs, ... }:

{
  services.displayManager.sessionPackages = [
    (pkgs.writeTextFile {
      name = "dwl-wayland-session";
      destination = "/share/wayland-sessions/dwl.desktop";
      text = ''
        [Desktop Entry]
        Name=dwl
        Comment=Dynamic window manager for Wayland
        Exec=dwl-session
        Type=Application
        DesktopNames=dwl
      '';
      passthru.providedSessions = [ "dwl" ];
    })
  ];
}
