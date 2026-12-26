{
  appSource,
  pkgs,
  projDir,
  ...
}:

{
  home.packages = [ pkgs.wechat ];

  xdg.desktopEntries.wechat = {
    name = "wechat";
    exec = "${projDir}/${appSource "wechat" "scripts/start_wechat.sh"}";
    terminal = false;
    icon = "wechat";
    type = "Application";
    categories = [
      "Utility"
    ];
  };
}
