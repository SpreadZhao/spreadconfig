{
  appSource,
  pkgs,
  projDir,
  ...
}:

{
  xdg.desktopEntries.change_audio = {
    name = "Change Audio Device";
    type = "Application";
    exec = "${pkgs.python3}/bin/python3 ${projDir}/${appSource "script-tools" "scripts/change_audio.py"}";
    categories = [
      "AudioVideo"
      "Utility"
    ];
  };
}
