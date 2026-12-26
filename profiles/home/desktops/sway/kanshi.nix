{
  host,
  lib,
  pkgs,
  projDir,
  repoLink,
  repoRoot,
  ...
}:
let
  profileFile = "hosts/${host.name}/home/kanshi/files/config";
in
{
  config = lib.mkIf (builtins.pathExists (repoRoot + "/${profileFile}")) {
    services.kanshi = {
      enable = true;
      systemdTarget = "sway-session.target";
    };

    xdg.configFile."kanshi/config".source = repoLink profileFile;

    xdg.desktopEntries.kanshi-profile = {
      name = "Switch Kanshi Profile";
      exec = "${pkgs.python3}/bin/python3 ${projDir}/profiles/home/desktops/sway/scripts/kanshi_profile.py";
      icon = "video-display";
      categories = [ "Settings" ];
      terminal = false;
    };
  };
}
