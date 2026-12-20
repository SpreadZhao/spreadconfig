{
  appEntries,
  lib,
  repoTree,
  pkgs,
  ...
}:

let
  lfDesktopLaunch = pkgs.writeShellApplication {
    name = "lf-desktop-launch";
    runtimeInputs = [ pkgs.foot ];
    text = ''
      if (($# == 0)); then
        exec footclient -N -a lf -T lf -- lf
      fi

      for arg in "$@"; do
        path="$arg"
        if [[ "$path" == file://* ]]; then
          path="''${path#file://localhost}"
          if [[ -n "''${HOSTNAME:-}" ]]; then
            path="''${path#"file://''${HOSTNAME}"}"
          fi
          path="''${path#file://}"
          path="''${path%%[?#]*}"
          path="''${path//\\/\\\\}"
          printf -v path '%b' "''${path//%/\\x}"
        fi

        if [[ -n "$path" ]]; then
          footclient -N -a lf -T lf -- lf -- "$path"
        else
          footclient -N -a lf -T lf -- lf
        fi
      done
    '';
  };
in
{
  imports = [ ./scripts.nix ];

  home.packages = [ pkgs.lf ];

  xdg = {
    configFile."lf".source = repoTree "lf" (appEntries "lf" "files");

    desktopEntries.lf = {
      name = "lf";
      comment = "Launches the lf file manager";
      exec = "${lib.getExe lfDesktopLaunch} %U";
      icon = "utilities-terminal";
      terminal = false;
      type = "Application";
      categories = [
        "System"
        "FileTools"
        "FileManager"
      ];
      mimeType = [ "inode/directory" ];
      startupNotify = false;
      settings.TryExec = "lf";
    };

    mimeApps.defaultApplications."inode/directory" = "lf.desktop";
  };
}
