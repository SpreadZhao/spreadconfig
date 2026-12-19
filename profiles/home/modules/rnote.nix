{ pkgs, ... }:

{
  home.packages = [ pkgs.rnote ];

  xdg.mimeApps.defaultApplications."application/rnote" = "com.github.flxzt.rnote.desktop";
}
