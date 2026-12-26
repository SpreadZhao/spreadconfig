{ pkgs, ... }:

{
  home.packages = [ pkgs.mpv ];

  xdg.mimeApps.defaultApplications."video/matroska" = "mpv.desktop";
}
