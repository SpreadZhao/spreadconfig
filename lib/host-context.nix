{ lib }:

# Keep host facts independent of config and pkgs: imports need them before
# module evaluation.
{ name, declaration }:
let
  devices = declaration.gpu.devices;
  hasGpu = vendor: lib.any (device: device.vendor == vendor) devices;
  capabilities = {
    battery = null;
    backlight = null;
    bluetooth = null;
  }
  // (declaration.capabilities or { });
  profile = lib.recursiveUpdate {
    nixos = {
      rocmSupport = false;
      proxy.enable = true;
      bluetooth.enable = true;
      textbridge.bluetooth.enable = true;
    };
    home = {
      devices = {
        camera = "/dev/video0";
        battery = "BAT0";
      };
    };
  } (declaration.profile or { });
  require = condition: message: lib.asserts.assertMsg condition "host ${name}: ${message}";
in
assert require (builtins.isString name && name != "") "name must be nonempty";
assert require (builtins.elem declaration.formFactor [
  "laptop"
  "desktop"
]) "invalid formFactor";
assert require (builtins.elem declaration.cpu.vendor [
  "intel"
  "amd"
  "arm"
  "other"
]) "invalid CPU vendor";
assert require (lib.all (
  device:
  builtins.elem device.vendor [
    "intel"
    "amd"
    "nvidia"
    "other"
  ]
  && builtins.elem device.kind [
    "integrated"
    "discrete"
  ]
) devices) "invalid GPU vendor or kind";
assert require (lib.all (value: value == null || builtins.isBool value) (
  lib.attrValues capabilities
)) "capabilities must be booleans or null (unknown)";
assert require (
  !profile.nixos.rocmSupport || hasGpu "amd"
) "global ROCm support requires an AMD GPU";
assert require (
  builtins.isAttrs declaration.modules
  && lib.all builtins.isPath (declaration.modules.nixos ++ declaration.modules.home)
) "module lists must contain paths";
{
  inherit name capabilities profile;
  inherit (declaration) system formFactor modules;
  isLaptop = declaration.formFactor == "laptop";
  cpu = declaration.cpu // {
    isIntel = declaration.cpu.vendor == "intel";
    isAmd = declaration.cpu.vendor == "amd";
  };
  gpu = {
    inherit devices;
    hasIntel = hasGpu "intel";
    hasAmd = hasGpu "amd";
    hasNvidia = hasGpu "nvidia";
  };
}
