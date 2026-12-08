{
  host,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  clashVerge = inputs.personal-packages.packages.${pkgs.stdenv.hostPlatform.system}.clash-verge-rev;
in
lib.mkIf host.profile.nixos.proxy.enable {
  home.packages = [
    clashVerge
  ];

  xdg.autostart.entries = [
    "${clashVerge}/share/applications/clash-verge.desktop"
  ];

  xdg.mimeApps.defaultApplications."x-scheme-handler/clash" = "clash-verge.desktop";
}
