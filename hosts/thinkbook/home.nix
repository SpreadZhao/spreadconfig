{ ... }:

{
  disabledModules = [ ../../profiles/home/modules/hmcl.nix ];

  imports = [ ./home/dwl.nix ];
}
