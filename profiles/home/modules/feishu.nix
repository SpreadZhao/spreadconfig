{ pkgs, lib, ... }:

let
  uriSchemes = [
    "x-scheme-handler/feishu"
    "x-scheme-handler/feishu-open"
    "x-scheme-handler/lark"
    "x-scheme-handler/x-feishu"
  ];
  feishuLauncher = pkgs.writeShellApplication {
    name = "feishu-x11";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.procps
    ];
    text = ''
      # Forward relaunches and URI opens to an existing instance instead of
      # starting a redundant private xwayland-satellite.
      if pgrep -u "$(id -u)" -x .feishu-wrapped >/dev/null; then
        exec "${pkgs.feishu}/bin/bytedance-feishu" "$@"
      fi
      # Route X11 input through fcitx5 over D-Bus because fcitx5's XIM server
      # only listens on the desktop display (:0).
      exec env GTK_IM_MODULE=fcitx dwl-x11 spawn --visible "${pkgs.feishu}/bin/bytedance-feishu" "$@"
    '';
  };
in
{
  home.packages = [ pkgs.feishu ];

  xdg.desktopEntries.bytedance-feishu = {
    name = "Feishu";
    exec = "${lib.getExe feishuLauncher} %U";
    icon = "bytedance-feishu";
    categories = [ "Office" ];
    mimeType = [ "message/rfc822" ] ++ uriSchemes;
    startupNotify = true;
    settings = {
      "Name[zh_CN]" = "飞书";
      X-KDE-DBUS-Restricted-Interfaces = "org.kde.kwin.Screenshot,org.kde.KWin.ScreenShot2";
    };
  };

  xdg.mimeApps.defaultApplications = lib.genAttrs uriSchemes (_: "bytedance-feishu.desktop");
}
