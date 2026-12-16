{ lib, repoEntries, ... }:

{
  nix.gc.automatic = false;
  services.home-manager.autoExpire.enable = false;

  spreadconfig.scriptFiles = lib.mapAttrs' (name: lib.nameValuePair "nix/${name}") (
    repoEntries "scripts/nix"
  );
  home.sessionPath = lib.mkOrder 300 [ "$SCRIPT_HOME/nix" ];
}
