{
  host,
  lib,
  ...
}:

{
  services.logind.settings.Login.HandlePowerKey = lib.mkIf host.isLaptop "lock";
}
