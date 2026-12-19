{
  # NVIDIA drives this desktop's display directly.
  hardware.nvidia.open = true;

  services.xserver.videoDrivers = [ "nvidia" ];
}
