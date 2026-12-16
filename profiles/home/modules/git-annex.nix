{ pkgs, ... }:

let
  disabledAssistant = pkgs.writeTextDir "git-annex.desktop" ''
    [Desktop Entry]
    Type=Application
    Name=Git Annex Assistant
    Hidden=true
  '';
in
{
  home.packages = [ pkgs.git-annex ];
  xdg.autostart.entries = [ "${disabledAssistant}/git-annex.desktop" ];
}
