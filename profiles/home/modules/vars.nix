{
  config,
  host,
  lib,
  pkgs,
  repoRoot,
  ...
}:

let
  hostHomeProfile = host.profile.home;
  projDir = "${config.xdg.userDirs.extraConfig.WORKSPACE}/spreadconfig";
  mutableFiles = import ../../../lib/mutable-files.nix {
    hostName = host.name;
    inherit
      lib
      pkgs
      repoRoot
      projDir
      ;
    inherit (config.lib.file) mkOutOfStoreSymlink;
  };
  fontFamilies = {
    sans = "Noto Sans";
    mono = "Noto Sans Mono";
    serif = "Noto Serif";
    emoji = "Noto Color Emoji";
    nerdMono = "Symbols Nerd Font Mono";
  };

  baseFontSizes = {
    gtk = 12;
    qt = 12;
    foot = 12;
    fuzzel = 14;
    swaylock = 26;
    fnott = {
      title = 16;
      summary = 15;
      body = 14;
    };
  };
  fontScalePercent = hostHomeProfile.fontScalePercent or 100;
  scaleFontSize = size: builtins.div (size * fontScalePercent + 50) 100;
  scaleFontSizes =
    value:
    if builtins.isAttrs value then builtins.mapAttrs (_: scaleFontSizes) value else scaleFontSize value;
in
{
  _module.args =
    mutableFiles
    // lib.importJSON ./palette.json
    // {
      agentsProfile = "${config.xdg.stateHome}/spreadconfig/profiles/agents";
      scriptsDir = "${config.home.homeDirectory}/scripts";

      fontFallbacks = {
        emoji = [ fontFamilies.emoji ];
        monospace = [
          fontFamilies.mono
          "Noto Sans Mono CJK SC"
          "Noto Sans Mono CJK HK"
          "Noto Sans Mono CJK TC"
          "Noto Sans Mono CJK JP"
          "Noto Sans Mono CJK KR"
          fontFamilies.nerdMono
          fontFamilies.emoji
        ];
        sansSerif = [
          fontFamilies.sans
          "Noto Sans CJK SC"
          "Noto Sans CJK HK"
          "Noto Sans CJK TC"
          "Noto Sans CJK JP"
          "Noto Sans CJK KR"
          fontFamilies.emoji
        ];
        serif = [
          fontFamilies.serif
          "Noto Serif CJK SC"
          "Noto Serif CJK HK"
          "Noto Serif CJK TC"
          "Noto Serif CJK JP"
          "Noto Serif CJK KR"
          fontFamilies.emoji
        ];
      };
      fontSizes = lib.recursiveUpdate (scaleFontSizes baseFontSizes) (hostHomeProfile.fontSizes or { });
      theme_transparent = "00000000";
      theme_radius = "0";
      inherit
        projDir
        fontFamilies
        ;
    };
}
