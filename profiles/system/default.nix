{ lib, ... }:

let
  entries = builtins.readDir ./modules;
in
{
  imports = map (name: ./modules + "/${name}") (
    lib.filter (name: lib.hasSuffix ".nix" name && entries.${name} == "regular") (
      builtins.attrNames entries
    )
  );
}
