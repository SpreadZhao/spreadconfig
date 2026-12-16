{ agentsProfile, pkgs }:
profile:
pkgs.writeShellApplication {
  name = "codex-${profile}";
  runtimeInputs = [ pkgs.coreutils ];
  text = ''
    data_home="''${XDG_DATA_HOME:-$HOME/.local/share}"
    umask 077
    export CODEX_HOME="$data_home/codex/profiles/${profile}"
    export CODEX_CLI_PATH="${agentsProfile}/codex/bin/codex"
    unset CODEX_SQLITE_HOME
    mkdir -p -- "$CODEX_HOME"
    exec "$CODEX_CLI_PATH" "$@"
  '';
}
