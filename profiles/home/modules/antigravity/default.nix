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

  settings = pkgs.writeText "antigravity-settings.json" (
    lib.fileContents (repoRoot + "/${appSource "antigravity" "files/settings.json"}")
  );
in
{
  # auth.NewCLITokenStorage hardcodes useFile = false and queries
  # org.freedesktop.secrets at startup, triggering pass-secret-service GPG prompts.
  # WSL_INTEROP=1 makes shouldBypassKeyring() select file-based token storage, and
  # --gemini_dir isolates application data and personal customizations.
  home.packages = map (
    profile:
    pkgs.writeShellApplication {
      name = "agy-${profile}";
      text = ''
        export WSL_INTEROP=1
        umask 077
        export ANTIGRAVITY_GEMINI_DIR="${config.xdg.dataHome}/antigravity/profiles/${profile}"
        mkdir -p -- "$ANTIGRAVITY_GEMINI_DIR"
        exec "${agentsProfile}/agy/bin/agy" --gemini_dir="$ANTIGRAVITY_GEMINI_DIR" "$@"
      '';
      meta = {
        description = "Antigravity CLI with the ${profile} account profile";
        mainProgram = "agy-${profile}";
      };
    }
  ) profileNames;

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
