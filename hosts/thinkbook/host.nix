{
  system = "x86_64-linux";
  formFactor = "laptop";
  cpu.vendor = "amd";
  gpu.devices = [
    {
      vendor = "amd";
      kind = "integrated";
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
    home = [ ];
  };
}
