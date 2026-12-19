{ pkgs, ... }:

{
  home.packages = [ pkgs.wemeet ];

  xdg.mimeApps.defaultApplications."x-scheme-handler/wemeet" = "wemeetapp.desktop";
}
