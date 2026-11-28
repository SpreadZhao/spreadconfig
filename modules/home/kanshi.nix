{
  host,
  lib,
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
      systemdTarget = "dwl-session.target";
    };

    xdg.configFile."kanshi/config".source = repoLink profileFile;
  };
}
