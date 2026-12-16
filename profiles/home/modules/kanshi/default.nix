{
  appEntries,
  host,
  lib,
  pkgs,
  repoLink,
  repoRoot,
  scriptsDir,
  ...
}:
let
  profileFile = "hosts/${host.name}/home/kanshi/files/config";
in
{
  config = lib.mkIf (builtins.pathExists (repoRoot + "/${profileFile}")) {
    services.kanshi = {
      enable = true;
      systemdTarget = "dwl-session.target";
    };

    xdg.configFile."kanshi/config".source = repoLink profileFile;

    home.packages = [ pkgs.wlr-randr ];
    spreadconfig.scriptFiles = appEntries "kanshi" "scripts";
    xdg.desktopEntries.kanshi-profile = {
      name = "Switch Kanshi Profile";
      exec = "${pkgs.python3}/bin/python3 ${scriptsDir}/kanshi/select_profile.py";
      icon = "video-display";
      categories = [ "Settings" ];
      terminal = false;
    };
  };
}
