{ appEntries, ... }:
{
  services.cliphist = {
    enable = true;
    extraOptions = [
      "-max-items"
      "1000"
    ];
  };
  spreadconfig.scriptFiles = appEntries "clipboard-history" "scripts";
}
