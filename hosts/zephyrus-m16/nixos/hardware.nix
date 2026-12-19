{
  host,
  inputs,
  ...
}:

{
  imports = [
    inputs.nixos-hardware.nixosModules.asus-zephyrus-gu603h
  ];

  hardware.nvidia = {
    dynamicBoost.enable = true;

    powerManagement = {
      enable = true;
      finegrained = true;
    };
  };
  assertions = [
    {
      assertion = host.isLaptop && host.gpu.hasIntel && host.gpu.hasNvidia;
      message = "Zephyrus PRIME policy requires the declared Intel/NVIDIA hybrid laptop.";
    }
  ];
}
