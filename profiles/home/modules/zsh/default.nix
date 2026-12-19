{
  config,
  lib,
  projDir,
  scriptsDir,
  ...
}:

{
  imports = [
    ./scripts.nix
    ./init.nix
  ];

  programs.zsh = {
    enable = true;
    enableCompletion = false;
    defaultKeymap = "viins";
    dotDir = "${config.xdg.configHome}/zsh";
    history = {
      append = true;
      extended = true;
      findNoDups = true;
      size = 50000;
    };
    shellAliases = {
      cat = "bat";
      df = "duf";
      du = "dust";
      cd = "z";
      rm = "rm -Iv";
      ls = "eza --icons";
      ll = "eza -l --git --icons";
      la = "eza -la --git --icons";
      l = "eza -lah --git --icons";
      n = "nvim .";
      nh = "env -u TMUX nh";
      lg = "lazygit";
      c = "clear";
      wk = "cd ${config.xdg.userDirs.extraConfig.WORKSPACE}";
      shuffle = "mpv --shuffle --force-window --autofit-smaller=800x500 .";
      q = "exit";
      ca = "${scriptsDir}/util/camera.sh";
      se = "SUDO_EDITOR=${lib.getExe config.programs.nixvim.build.package} sudoedit";
      sf = "cd ${projDir}";
      mv = "mv -iv";
      cp = "cp -iv";
      mkdir = "mkdir -v";
      onefetch = "onefetch -T programming markup prose data";
      lf = "lfcd";
      ff = "${scriptsDir}/util/start_floating_foot.sh";
      ts = "gio trash";
      rsync = "rsync --progress";
    };
    shellGlobalAliases = {
      "--help" = "--help 2>&1 | bat --language=help --style=plain";
    };
  };
}
