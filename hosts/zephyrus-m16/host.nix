{
  system = "x86_64-linux";
  formFactor = "laptop";
  cpu.vendor = "intel";
  gpu.devices = [
    {
      vendor = "intel";
      kind = "integrated";
    }
    {
      vendor = "nvidia";
      kind = "discrete";
    }
  ];
  capabilities = {
    battery = true;
    backlight = true;
    bluetooth = null;
  };
  profile = { };
  modules = {
    nixos = [
      ./hardware-configuration.nix
      ./nixos
    ];
    home = [ ./home.nix ];
  };
}
