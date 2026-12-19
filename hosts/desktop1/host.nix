{
  system = "x86_64-linux";
  formFactor = "desktop";
  cpu.vendor = "intel";
  # The i5-10400F has no integrated GPU.
  gpu.devices = [
    {
      vendor = "nvidia";
      kind = "discrete";
    }
  ];
  capabilities = {
    battery = false;
    backlight = false;
    bluetooth = false;
  };
  profile = {
    nixos = import ./nixos/profile.nix;
    home = import ./home/profile.nix;
  };
  modules = {
    nixos = [
      ./hardware-configuration.nix
      ./nixos
    ];
    home = [ ];
  };
}
