{
  lib,
  pkgs,
  ...
}:

let
  uriSchemes = [
    "x-scheme-handler/steam"
    "x-scheme-handler/steamlink"
  ];
  launcher = lib.getExe (
    pkgs.writeShellApplication {
      name = "steam-x11";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.procps
      ];
      text = ''
        # Forward relaunches and steam:// URIs to an existing client instead of
        # starting a redundant private xwayland-satellite.
        if pgrep -u "$(id -u)" -x steam >/dev/null; then
          exec steam "$@"
        fi
        exec dwl-x11 spawn --visible steam "$@"
      '';
    }
  );
  steamAction = name: uri: {
    inherit name;
    exec = "${launcher} ${uri}";
  };
in
{
  xdg.desktopEntries.steam = {
    name = "Steam";
    comment = "Application for managing and playing games on Steam";
    exec = "${launcher} %U";
    icon = "steam";
    categories = [
      "Network"
      "FileTransfer"
      "Game"
    ];
    mimeType = uriSchemes;
    prefersNonDefaultGPU = true;
    settings.X-KDE-RunOnDiscreteGpu = "true";
    actions = {
      Store = steamAction "Store" "steam://store";
      Community = steamAction "Community" "steam://url/CommunityHome/";
      Library = steamAction "Library" "steam://open/games";
      Servers = steamAction "Servers" "steam://open/servers";
      Screenshots = steamAction "Screenshots" "steam://open/screenshots";
      News = steamAction "News" "steam://openurl/https://store.steampowered.com/news";
      Settings = steamAction "Settings" "steam://open/settings";
      BigPicture = steamAction "Big Picture" "steam://open/bigpicture";
      Friends = steamAction "Friends" "steam://open/friends";
    };
  };

  xdg.mimeApps.defaultApplications = lib.genAttrs uriSchemes (_: "steam.desktop");
}
