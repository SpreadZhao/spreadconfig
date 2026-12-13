{
  inputs,
  lib,
  pkgs,
  repoLink,
  appSource,
  ...
}:

{
  home.packages = [ inputs.personal-packages.packages.${pkgs.stdenv.hostPlatform.system}.nyxt ];

  xdg.mimeApps.defaultApplications = lib.genAttrs [
    "application/xhtml+xml"
    "text/html"
    "x-scheme-handler/about"
    "x-scheme-handler/http"
    "x-scheme-handler/https"
    "x-scheme-handler/unknown"
  ] (_: "nyxt.desktop");

  xdg.configFile."nyxt/config.lisp".source = repoLink (appSource "nyxt" "files/config.lisp");
}
