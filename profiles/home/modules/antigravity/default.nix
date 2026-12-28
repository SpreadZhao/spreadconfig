{
  appSource,
  config,
  agentsProfile,
  lib,
  pkgs,
  repoRoot,
  ...
}:

let
  profileNames = [
    "spreadzhao"
    "supazodiac"
  ];
  serviceName = profile: "antigravity-remote-control-${profile}";

  # auth.NewCLITokenStorage hardcodes useFile = false and queries
  # org.freedesktop.secrets at startup, triggering pass-secret-service GPG prompts.
  # WSL_INTEROP=1 makes shouldBypassKeyring() select file-based token storage, and
  # --gemini_dir isolates application data and personal customizations.
  profiles = lib.genAttrs profileNames (
    profile:
    pkgs.writeShellApplication {
      name = "agy-${profile}";
      text = ''
        export WSL_INTEROP=1
        umask 077
        export ANTIGRAVITY_GEMINI_DIR="${config.xdg.dataHome}/antigravity/profiles/${profile}"
        mkdir -p -- "$ANTIGRAVITY_GEMINI_DIR"
        agy=("${agentsProfile}/agy/bin/agy" --gemini_dir="$ANTIGRAVITY_GEMINI_DIR")

        needs_server() {
          local session=false
          while (( $# )); do
            case "$1" in
              -h|--help|--version|--no-server|--server|--remote-agent) return 1 ;;
              --add-dir|--agent|--conversation|--effort|--hub-port|--input-format|--json-schema|--log-file|--mode|--model|--output-format|--print-timeout|--print|--project|--prompt|--prompt-interactive|--resume|--settings|-i|-p|-r)
                (( $# > 1 )) || return 1
                shift ;;
              --) break ;;
              agentview|acp) session=true ;;
              -*) ;;
              *) [[ $session == true ]] || return 1 ;;
            esac
            shift
          done
        }

        if [[ -f "$ANTIGRAVITY_GEMINI_DIR/antigravity-cli/antigravity-oauth-token" ]] && needs_server "$@"; then
          service=${serviceName profile}.service
          ${pkgs.systemd}/bin/systemctl --user start "$service"
          for ((attempt = 0; attempt < 60; attempt++)); do
            status=$("''${agy[@]}" server status 2>/dev/null || true)
            if [[ $status == *"Status: running"* && $status == *"Mode: remote-control"* ]]; then
              exec "''${agy[@]}" --server "$@"
            fi
            ${pkgs.coreutils}/bin/sleep 0.25
          done
          echo "Remote Control did not start. Check systemctl --user status $service" >&2
          exit 1
        fi
        exec "''${agy[@]}" "$@"
      '';
      meta = {
        description = "Antigravity CLI with the ${profile} account profile";
        mainProgram = "agy-${profile}";
      };
    }
  );

  settings = pkgs.writeText "antigravity-settings.json" (
    lib.fileContents (repoRoot + "/${appSource "antigravity" "files/settings.json"}")
  );
in
{
  home.packages = builtins.attrValues profiles;

  systemd.user.services = lib.listToAttrs (
    map (profile: {
      name = serviceName profile;
      value = {
        Unit = {
          Description = "Antigravity remote-control daemon (${profile})";
          After = [ "network.target" ];
          ConditionFileIsExecutable = "${agentsProfile}/agy/bin/agy";
          ConditionPathExists = "${config.xdg.dataHome}/antigravity/profiles/${profile}/antigravity-cli/antigravity-oauth-token";
          StartLimitIntervalSec = 0;
        };
        Service = {
          Type = "simple";
          ExecStart = "${lib.getExe profiles.${profile}} remote-control serve";
          Restart = "on-failure";
          RestartSec = 10;
          RestartPreventExitStatus = [ 3 ];
          TimeoutStopSec = 30;
        };
      };
    }) profileNames
  );

  # Antigravity rewrites settings.json at runtime, so activation seeds each
  # profile only when the file is missing or a symlink, and never overwrites an
  # existing regular file. Delete a profile's settings.json and activate again
  # to re-seed it.
  home.activation.seedAntigravitySettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    ${lib.concatMapStringsSep "\n" (profile: ''
      dest="${config.xdg.dataHome}/antigravity/profiles/${profile}/antigravity-cli/settings.json"
      if [ -f "$dest" ] && [ ! -L "$dest" ]; then
        :
      else
        run ${pkgs.coreutils}/bin/mkdir -p -- "${config.xdg.dataHome}/antigravity/profiles/${profile}/antigravity-cli"
        run ${pkgs.coreutils}/bin/rm -f -- "$dest"
        run ${pkgs.coreutils}/bin/install -m 600 -- ${settings} "$dest"
      fi
    '') profileNames}
  '';
}
