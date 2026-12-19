{
  appEntries,
  repoTree,
  pkgs,
  ...
}:

{
  imports = [ ./scripts.nix ];

  home.packages = [ pkgs.lf ];

  xdg.configFile."lf".source = repoTree "lf" (appEntries "lf" "files");

  xdg.mimeApps.defaultApplications."inode/directory" = "lf.desktop";
}
