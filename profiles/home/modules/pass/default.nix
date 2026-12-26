{
  appSource,
  config,
  pkgs,
  repoLink,
  ...
}:

{
  home = {
    packages = [ pkgs.pass ];
    file.".local/bin/pmenu".source = repoLink (appSource "pass" "scripts/pmenu");
    sessionVariables.PASSWORD_STORE_DIR = "${config.home.homeDirectory}/.password-store";
  };

  xdg.desktopEntries.pmenu = {
    name = "pmenu";
    exec = "${config.home.homeDirectory}/.local/bin/pmenu";
    type = "Application";
  };
}
