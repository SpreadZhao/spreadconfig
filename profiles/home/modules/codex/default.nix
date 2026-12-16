{
  appSource,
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
  sharedSettings = pkgs.writeText "codex-config.toml" (
    lib.fileContents (repoRoot + "/${appSource "codex" "files/config.toml"}")
  );
in
{
  home.packages = map (import ./profiles.nix { inherit agentsProfile pkgs; }) profileNames;

  programs.zsh.initContent = ''
    autoload -Uz "${agentsProfile}/codex/share/zsh/site-functions/_codex"
    compdef _codex ${lib.concatMapStringsSep " " (name: "codex-${name}") profileNames}
  '';

  xdg.dataFile = lib.mergeAttrsList (
    map (name: {
      "bash-completion/completions/codex-${name}".text = ''
        source "${agentsProfile}/codex/share/bash-completion/completions/codex.bash"
        complete -o nosort -o bashdefault -o default -F _codex codex-${name}
      '';
      "fish/vendor_completions.d/codex-${name}.fish".text = ''
        source "${agentsProfile}/codex/share/fish/vendor_completions.d/codex.fish"
        complete -c codex-${name} -w codex
      '';
    }) profileNames
  );

  # Codex appends project trust and other runtime settings to config.toml, so
  # activation seeds the file only when it is missing or a symlink, and never
  # overwrites an existing regular file. Delete a profile's config.toml and
  # activate again to re-seed it.
  home.activation.seedCodexConfigs = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    data_home="''${XDG_DATA_HOME:-$HOME/.local/share}"
    ${lib.concatMapStringsSep "\n" (profile: ''
      dest="$data_home/codex/profiles/${profile}/config.toml"
      if [ -f "$dest" ] && [ ! -L "$dest" ]; then
        :
      else
        run ${pkgs.coreutils}/bin/mkdir -p -- "$data_home/codex/profiles/${profile}"
        run ${pkgs.coreutils}/bin/rm -f -- "$dest"
        run ${pkgs.coreutils}/bin/install -m 600 -- ${sharedSettings} "$dest"
      fi
    '') profileNames}
  '';
}
