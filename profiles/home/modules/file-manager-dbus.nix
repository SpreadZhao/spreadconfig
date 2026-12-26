{
  appSource,
  pkgs,
  projDir,
  ...
}:

{
  home.packages = [ pkgs.org-freedesktop-filemanager1-common ];

  xdg.configFile."org.freedesktop.FileManager1.common/config".text = ''
    cmd="${projDir}/${appSource "lf" "scripts/lf-wrapper-dbus.sh"}"
  '';
}
