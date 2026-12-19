{ host, ... }:

{
  hardware.amdgpu = {
    opencl.enable = true;
    initrd.enable = true;
  };
  assertions = [
    {
      assertion = host.cpu.isAmd && host.gpu.hasAmd && host.isLaptop;
      message = "thinkbook hardware policy requires its declared AMD laptop hardware.";
    }
  ];
}
