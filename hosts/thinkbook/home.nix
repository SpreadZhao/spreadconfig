{ ... }:

{
  disabledModules = [ ../../modules/home/hmcl.nix ];

  imports = [ ./home/dwl.nix ];
}
