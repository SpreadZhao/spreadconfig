{
  buildEnv,
  lib,
  tmux,
  writers,
  writeTextDir,
}:
let
  executable = writers.writePython3Bin "agent-notify" {
    flakeIgnore = [ "E501" ];
  } (lib.replaceStrings [ "@tmux@" ] [ (lib.getExe tmux) ] (builtins.readFile ./agent-notify.py));
in
buildEnv {
  name = "agent-notify";
  paths = [
    executable
    (writeTextDir "share/systemd/user/agent-notify.service" ''
      [Unit]
      Description=Codex and Antigravity notifications in tmux

      [Service]
      ExecStart=${lib.getExe executable}
      Restart=on-failure
      RestartSec=5
    '')
  ];
}
