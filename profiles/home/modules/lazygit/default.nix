{
  theme_bright_background,
  theme_bright_dark,
  theme_bright_red,
  theme_bright_yellow,
  theme_cyan,
  theme_purple,
  theme_white,
  theme_yellow,
  ...
}:

{
  programs.lazygit = {
    enable = true;
    settings = {
      git = {
        autoFetch = false;
        diffRenderers = [ { command = "diff-so-fancy"; } ];
      };
      gui = {
        nerdFontsVersion = "3";
        theme = {
          activeBorderColor = [
            "#${theme_bright_yellow}"
            "bold"
          ];
          inactiveBorderColor = [ "#${theme_bright_dark}" ];
          defaultFgColor = [ "#${theme_white}" ];
          selectedLineBgColor = [ "#${theme_bright_background}" ];
          optionsTextColor = [ "#${theme_purple}" ];
          searchingActiveBorderColor = [ "#${theme_yellow}" ];
          unstagedChangesColor = [ "#${theme_bright_red}" ];
          cherryPickedCommitBgColor = [ "#${theme_bright_background}" ];
          cherryPickedCommitFgColor = [ "#${theme_cyan}" ];
          authorColors."*" = "#${theme_purple}";
        };
      };
      os.editPreset = "nvim-remote";
      customCommands = [
        {
          key = "X";
          description = "Custom commands";
          commandMenu = [
            {
              key = "c";
              context = "files";
              description = "Generate commit message with AI";
              command = "git-ai-commit";
              output = "terminal";
            }
          ];
        }
      ];
    };
  };
}
