{
  config,
  lib,
  pkgs,
  ...
}:

let
  whenDesktopIdleEnabled =
    command:
    "if [ ! -e ${lib.escapeShellArg "${config.xdg.configHome}/swayidle/desktop-idle-disabled"} ]; then ${command}; fi";
  turnOffDisplays = "${pkgs.sway-unwrapped}/bin/swaymsg \"output * power off\"";
  restoreDisplays = "${pkgs.sway-unwrapped}/bin/swaymsg \"output * power on\"";
  # Nix's swaylock wrapper changes the process name but preserves argv[0].
  isLocked = "${pkgs.procps}/bin/pgrep -u \"$(${pkgs.coreutils}/bin/id -u)\" -f '^([^ ]*/)?swaylock( |$)' > /dev/null";
  lock = "${isLocked} || ${pkgs.swaylock}/bin/swaylock";
in

{
  services.swayidle = {
    enable = true;
    systemdTargets = [ "sway-session.target" ];
    extraArgs = [
      "-C"
      "/dev/null"
      "-w"
    ];
    timeouts = [
      {
        timeout = 30;
        command = "if ${isLocked}; then ${turnOffDisplays}; fi";
        resumeCommand = "if ${isLocked}; then ${restoreDisplays}; fi";
      }
      {
        timeout = 600;
        command = whenDesktopIdleEnabled turnOffDisplays;
        resumeCommand = whenDesktopIdleEnabled restoreDisplays;
      }
      {
        timeout = 605;
        command = whenDesktopIdleEnabled lock;
      }
    ];
    events = {
      # Enter idle via SIGUSR1 after input settles so activity wakes displays.
      lock = "{ ${lock}; } && ${pkgs.coreutils}/bin/sleep 0.5 && if ${isLocked}; then ${pkgs.systemd}/bin/systemctl --user kill --kill-whom=main --signal=SIGUSR1 swayidle.service; fi";
      "before-sleep" = lock;
      "after-resume" = restoreDisplays;
    };
  };

  systemd.user.services.swayidle.Service.ExecStopPost = "-${restoreDisplays}";
}
