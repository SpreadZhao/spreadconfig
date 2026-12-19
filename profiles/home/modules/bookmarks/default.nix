{
  config,
  lib,
  pkgs,
  ...
}:

let
  source = config.spreadconfig.bookmarks.source;
in
{
  options.spreadconfig.bookmarks.source = lib.mkOption {
    type = lib.types.nullOr (lib.types.strMatching "/.+");
    default = "${config.home.homeDirectory}/.password-store/bookmarks/bookmarks.json";
    description = "Absolute path to the initial bookmarks JSON file. Set to null to disable seeding.";
  };

  config.home.activation.seedBookmarks = lib.mkIf (source != null) (
    lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      run ${pkgs.python3}/bin/python3 ${./seed.py} \
        ${lib.escapeShellArg source} \
        ${lib.escapeShellArg "${config.xdg.dataHome}/nyxt/bookmarks.lisp"} \
        ${lib.escapeShellArg "${config.xdg.configHome}/chromium"}
    ''
  );
}
