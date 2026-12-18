{
  config,
  lib,
  pkgs,
  ...
}:
{
  systemd.user.services.agent-notify = {
    Unit.Description = "Codex and Antigravity notifications in tmux";
    Service = {
      ExecStart = lib.getExe (
        pkgs.writers.writePython3Bin "agent-notify"
          {
            flakeIgnore = [ "E501" ];
          }
          (
            lib.replaceStrings [ "@tmux@" ] [ (lib.getExe config.programs.tmux.package) ] (
              builtins.readFile ./agent-notify.py
            )
          )
      );
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
