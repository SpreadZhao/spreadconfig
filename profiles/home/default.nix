{ host, lib, ... }:

let
  entries = builtins.readDir ./modules;
  fileNames = lib.filter (name: lib.hasSuffix ".nix" name && entries.${name} == "regular") (
    builtins.attrNames entries
  );
  directoryNames = lib.filter (
    name: entries.${name} == "directory" && builtins.pathExists (./modules + "/${name}/default.nix")
  ) (builtins.attrNames entries);
  duplicates = lib.filter (name: builtins.elem "${name}.nix" fileNames) directoryNames;
in
assert lib.assertMsg (
  duplicates == [ ]
) "Duplicate Home Manager file/directory modules: ${lib.concatStringsSep ", " duplicates}";
{
  # Sort file and directory modules together to preserve import order.
  imports = [
    (./desktops + "/${host.profile.desktop}")
  ]
  ++ builtins.attrValues (
    builtins.listToAttrs (
      map (name: lib.nameValuePair name (./modules + "/${name}")) fileNames
      ++ map (name: lib.nameValuePair "${name}.nix" (./modules + "/${name}")) directoryNames
    )
  );
}
