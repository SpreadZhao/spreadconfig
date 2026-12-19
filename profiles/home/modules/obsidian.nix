{ pkgs, ... }:

{
  home.packages = [ pkgs.obsidian ];

  xdg.mimeApps.defaultApplications."x-scheme-handler/obsidian" = "md.obsidian.Obsidian.desktop";
}
