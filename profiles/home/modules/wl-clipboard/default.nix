{
  appSource,
  pkgs,
  repoLink,
  ...
}:

{
  home.packages = [ pkgs.wl-clipboard ];

  home.file.".local/bin/copy-file".source = repoLink (appSource "wl-clipboard" "scripts/copy-file");
}
