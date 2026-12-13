{
  config,
  lib,
  pkgs,
  ...
}:

let
  source = config.spreadconfig.bookmarks.source;
  home = config.home-manager.users.spreadzhao;
in
{
  options.spreadconfig.bookmarks.source = lib.mkOption {
    type = lib.types.nullOr (lib.types.strMatching "/.+");
    default = "${home.home.homeDirectory}/.password-store/bookmarks/bookmarks.json";
    description = "Absolute path to the initial bookmarks JSON file. Set to null to disable seeding.";
  };

  config = {
    home-manager.users.spreadzhao =
      { lib, ... }:
      {
        home.activation.seedBookmarks = lib.mkIf (source != null) (
          lib.hm.dag.entryAfter [ "linkGeneration" ] ''
            run ${pkgs.python3}/bin/python3 ${./bookmarks/seed.py} \
              ${lib.escapeShellArg source} \
              ${lib.escapeShellArg "${home.xdg.dataHome}/nyxt/bookmarks.lisp"} \
              ${lib.escapeShellArg "${home.xdg.configHome}/chromium"}
          ''
        );
      };

    system.activationScripts.removeManagedBookmarks = {
      deps = [ "etc" ];
      text = ''
        rm -f /etc/chromium/policies/managed/qutebrowser-bookmarks.json
      '';
    };
  };
}
